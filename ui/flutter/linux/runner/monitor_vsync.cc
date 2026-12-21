#include <flutter_linux/flutter_linux.h>

#include <cstring>

#include "embedder.h"

namespace {

// Only the verified GTK embedder builds in CMakeLists.txt use this adapter.
// Mirror the layout for size/offset checks, never alias the private object.
struct EngineLayout {
  GObject parent;
  GThread* thread;
  FlDartProject* project;
  gpointer display_monitor;
  FlutterRendererType renderer;
  gpointer opengl, messenger, settings, platform, accessibility;
  gpointer keyboard, text_input, keyboard_handler, cursor, textures, tasks;
  FlutterEngineAOTData aot;
  FlutterEngine engine;
  FlutterEngineProcTable api;
  FlutterViewId next_view;
  GHashTable* renderables;
  GMutex mutex;
  gpointer handler, handler_data;
  GDestroyNotify destroy;
};

constexpr size_t kApi = offsetof(EngineLayout, api);
constexpr size_t kInitialize =
    kApi + offsetof(FlutterEngineProcTable, Initialize);
constexpr char kClock[] = "modavd-monitor-clock";

struct Clock {
  GWeakRef view;
  GThread* platform;
  FlutterEngineInitializeFnPtr initialize;
  FlutterEngineOnVsyncFnPtr on_vsync;
  FlutterEngineGetCurrentTimeFnPtr now;
  FlutterEngine engine = nullptr;
  uint64_t last = 0;
};

Clock* GetClock(void* data) {
  return static_cast<Clock*>(g_object_get_data(G_OBJECT(data), kClock));
}

constexpr uint64_t IntervalNs(int millihertz) {
  const int rate =
      millihertz >= 20000 && millihertz <= 1000000 ? millihertz : 60000;
  return (1000000000000ULL + rate / 2) / rate;
}

// Ignore stale feedback, and skip missed ticks rather than requesting a burst.
constexpr uint64_t NextTick(uint64_t now, uint64_t last, uint64_t interval,
                            uint64_t predicted) {
  if (predicted > now && predicted <= now + interval &&
      predicted > last + interval / 2) {
    return predicted;
  }
  if (!last) return now + interval;
  if (last >= now) return last + interval;
  return now + interval - (now - last) % interval;
}

static_assert(IntervalNs(0) == IntervalNs(60000), "missing refresh rate");
static_assert(IntervalNs(144000) == 6944444, "144 Hz");
static_assert(IntervalNs(59940) == 16683350, "fractional refresh rate");
static_assert(NextTick(125, 100, 10, 120) == 130, "late frame");
static_assert(NextTick(125, 100, 10, 128) == 128, "presentation feedback");

void ScheduleFrame(void* data, intptr_t baton) {
  auto* clock = GetClock(data);
  g_autoptr(GtkWidget) view = GTK_WIDGET(g_weak_ref_get(&clock->view));
  GdkWindow* window = view ? gtk_widget_get_window(view) : nullptr;
  GdkMonitor* monitor = window ? gdk_display_get_monitor_at_window(
                                     gdk_window_get_display(window), window)
                               : nullptr;
  int mhz = monitor ? gdk_monitor_get_refresh_rate(monitor) : 0;
  const uint64_t interval = IntervalNs(mhz);

  // GDK and the Linux engine use CLOCK_MONOTONIC. Presentation feedback
  // may be unavailable before the first paint or under a compositor.
  gint64 presentation = 0;
  GdkFrameClock* frame_clock =
      view ? gtk_widget_get_frame_clock(view) : nullptr;
  if (frame_clock) {
    gint64 refresh;
    gdk_frame_clock_get_refresh_info(frame_clock, g_get_monotonic_time(),
                                     &refresh, &presentation);
  }
  const uint64_t predicted = presentation > 0 ? presentation * 1000 : 0;
  const uint64_t next =
      NextTick(clock->now(), clock->last, interval, predicted);
  clock->last = next;
  // Flutter queues future timestamps itself. Return each baton immediately,
  // so no timer has to wake an idle window or survive engine shutdown.
  clock->on_vsync(clock->engine, baton, next, next + interval);
}

void RequestFrame(void* data, intptr_t baton) {
  // The merged UI runner normally calls us on the platform thread. The
  // embedder contract also permits a request from an engine worker.
  if (g_thread_self() == GetClock(data)->platform) {
    ScheduleFrame(data, baton);
    return;
  }
  struct Pending {
    gpointer engine;
    intptr_t baton;
  };
  g_idle_add_full(
      G_PRIORITY_DEFAULT,
      [](gpointer user_data) -> gboolean {
        auto* pending = static_cast<Pending*>(user_data);
        ScheduleFrame(pending->engine, pending->baton);
        return G_SOURCE_REMOVE;
      },
      new Pending{g_object_ref(data), baton},
      [](gpointer user_data) {
        auto* pending = static_cast<Pending*>(user_data);
        g_object_unref(pending->engine);
        delete pending;
      });
}

FlutterEngineResult Initialize(size_t version,
                               const FlutterRendererConfig* config,
                               const FlutterProjectArgs* args, void* data,
                               FlutterEngine* engine) {
  auto* clock = GetClock(data);
  // Restore the original entry before starting Flutter.
  auto* address = static_cast<unsigned char*>(data) + kInitialize;
  std::memcpy(address, &clock->initialize, sizeof(clock->initialize));
  const auto* runners =
      args->struct_size == sizeof(*args) ? args->custom_task_runners : nullptr;
  if (!runners || args->vsync_callback || !runners->platform_task_runner ||
      runners->ui_task_runner != runners->platform_task_runner) {
    return clock->initialize(version, config, args, data, engine);
  }
  FlutterProjectArgs custom = *args;
  custom.vsync_callback = RequestFrame;
  auto result = clock->initialize(version, config, &custom, data, engine);
  if (result == kSuccess) clock->engine = *engine;
  return result;
}

}  // namespace

void modavd_install_monitor_vsync(FlView* view) {
  if (g_strcmp0(g_getenv("MODAVD_FLUTTER_VSYNC"), "default") == 0) return;
  FlEngine* engine = fl_view_get_engine(view);
  GTypeQuery type{};
  g_type_query(fl_engine_get_type(), &type);
  if (!engine || type.instance_size != sizeof(EngineLayout) || GetClock(engine))
    return;
  auto* address = reinterpret_cast<unsigned char*>(engine);
  FlutterEngineProcTable api;
  std::memcpy(&api, address + kApi, sizeof(api));
  if (api.struct_size != sizeof(api) || !api.Initialize ||
      !api.GetCurrentTime || !api.OnVsync)
    return;

  auto* clock = new Clock{};
  clock->platform = g_thread_self();
  clock->initialize = api.Initialize;
  clock->now = api.GetCurrentTime;
  clock->on_vsync = api.OnVsync;
  g_weak_ref_init(&clock->view, view);
  g_object_set_data_full(G_OBJECT(engine), kClock, clock, [](gpointer data) {
    auto* clock = static_cast<Clock*>(data);
    g_weak_ref_clear(&clock->view);
    delete clock;
  });
  FlutterEngineInitializeFnPtr init = Initialize;
  std::memcpy(address + kInitialize, &init, sizeof(init));
}
