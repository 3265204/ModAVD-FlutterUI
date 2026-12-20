// Custom Flutter title bar over a genuine WS_OVERLAPPEDWINDOW. The outer
// resize frame, native caption drag, system menu and snap target stay Win32.
#include <windows.h>
#include <shellapi.h>
#include <tlhelp32.h>
#include <windowsx.h>
#include <commctrl.h>
#include <dwmapi.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <limits>
#include <memory>
#include <optional>
#include <string>
#include <vector>

#include <flutter_windows.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1
#define DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1 19
#endif
#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE
#define DWMWA_USE_IMMERSIVE_DARK_MODE 20
#endif
#ifndef DWMWA_WINDOW_CORNER_PREFERENCE
#define DWMWA_WINDOW_CORNER_PREFERENCE 33
#endif
#ifndef DWMWA_SYSTEMBACKDROP_TYPE
#define DWMWA_SYSTEMBACKDROP_TYPE 38
#endif
#ifndef DWMWA_MICA_EFFECT
#define DWMWA_MICA_EFFECT 1029
#endif

namespace {
using Value = flutter::EncodableValue;
using Channel = flutter::MethodChannel<Value>;

constexpr DWORD kDwmWcDefault = 0;
constexpr DWORD kDwmWcDoNotRound = 1;
constexpr DWORD kDwmWcRound = 2;
constexpr DWORD kDwmSbtNone = 1;
constexpr DWORD kDwmSbtMainWindow = 2;
constexpr DWORD kDwmSbtTransientWindow = 3;

struct LogicalRect {
  double left = 0.0;
  double top = 0.0;
  double right = 0.0;
  double bottom = 0.0;
};

struct SystemColorPalette {
  int64_t window = 0;
  int64_t window_text = 0;
  int64_t highlight = 0;
  int64_t highlight_text = 0;
  int64_t button_text = 0;
  int64_t gray_text = 0;
  int64_t hotlight = 0;

  bool operator==(const SystemColorPalette& other) const {
    return window == other.window && window_text == other.window_text &&
           highlight == other.highlight &&
           highlight_text == other.highlight_text &&
           button_text == other.button_text && gray_text == other.gray_text &&
           hotlight == other.hotlight;
  }
  bool operator!=(const SystemColorPalette& other) const {
    return !(*this == other);
  }
};

std::unique_ptr<Channel> channel;
std::unique_ptr<Channel> motion_channel;
std::optional<bool> last_motion_disabled;
std::string bootstrap;
DWORD manager_parent = 0;

bool hover = false;
bool tracking = false;
bool zoomed = false;
bool pressed = false;
bool active = true;
bool high_contrast = false;
bool backdrop_active = false;
bool appearance_configured = false;
bool dark_mode = false;
bool requested_high_contrast = false;
std::string backdrop_mode = "none";
SystemColorPalette system_colors{};

UINT current_dpi = 96;
bool has_title_bar_metrics = false;
bool has_modal_barrier = false;
double title_bar_height = 48.0;
std::vector<LogicalRect> drag_rects;
std::optional<LogicalRect> min_rect;
std::optional<LogicalRect> max_rect;
std::optional<LogicalRect> close_rect;

std::string RunningImagePath(DWORD pid) {
  if (!pid) return {};
  HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION | SYNCHRONIZE,
                               FALSE, pid);
  if (!process) return {};
  std::array<wchar_t, 32768> path{};
  DWORD count = static_cast<DWORD>(path.size());
  const bool ok = QueryFullProcessImageNameW(process, 0, path.data(), &count) &&
                  WaitForSingleObject(process, 0) == WAIT_TIMEOUT;
  CloseHandle(process);
  if (!ok || !count) return {};
  const int bytes = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS,
      path.data(), static_cast<int>(count), nullptr, 0, nullptr, nullptr);
  if (bytes <= 0) return {};
  std::string image(bytes, '\0');
  if (!WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, path.data(),
      static_cast<int>(count), image.data(), bytes, nullptr, nullptr)) return {};
  return image;
}

DWORD ParentProcessId() {
  HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if (snap == INVALID_HANDLE_VALUE) return 0;
  PROCESSENTRY32W current{};
  current.dwSize = sizeof(current);
  DWORD parent = 0;
  for (BOOL ok = Process32FirstW(snap, &current); ok;
       ok = Process32NextW(snap, &current)) {
    if (current.th32ProcessID == GetCurrentProcessId()) {
      parent = current.th32ParentProcessID;
      break;
    }
  }
  CloseHandle(snap);
  return parent;
}

using RtlGetVersionFn = LONG(WINAPI*)(OSVERSIONINFOEXW*);

DWORD WindowsBuildNumber() {
  static const DWORD build = []() -> DWORD {
    HMODULE ntdll = GetModuleHandleW(L"ntdll.dll");
    if (!ntdll) return 0;
    auto fn = reinterpret_cast<RtlGetVersionFn>(
        GetProcAddress(ntdll, "RtlGetVersion"));
    if (!fn) return 0;
    OSVERSIONINFOEXW info{};
    info.dwOSVersionInfoSize = sizeof(info);
    if (fn(&info) != 0) return 0;
    if (info.dwMajorVersion > 10) {
      return (std::numeric_limits<DWORD>::max)();
    }
    if (info.dwMajorVersion < 10) return 0;
    return info.dwBuildNumber;
  }();
  return build;
}

UINT WindowDpi(HWND window) {
  if (window) {
    const UINT dpi = GetDpiForWindow(window);
    if (dpi > 0) {
      current_dpi = dpi;
      return dpi;
    }
  }
  return current_dpi > 0 ? current_dpi : 96;
}

double DpiScale(HWND window) {
  return static_cast<double>(WindowDpi(window)) / 96.0;
}

int Scale(HWND window, int value) {
  return MulDiv(value, static_cast<int>(WindowDpi(window)), 96);
}

int64_t ColorRefToArgb(DWORD color) {
  const uint32_t r = GetRValue(color);
  const uint32_t g = GetGValue(color);
  const uint32_t b = GetBValue(color);
  return static_cast<int64_t>(0xFF000000u | (r << 16) | (g << 8) | b);
}

bool ReadOsHighContrast() {
  HIGHCONTRASTW hc{};
  hc.cbSize = sizeof(hc);
  if (!SystemParametersInfoW(SPI_GETHIGHCONTRAST, sizeof(hc), &hc, 0)) {
    return false;
  }
  return (hc.dwFlags & HCF_HIGHCONTRASTON) != 0;
}

SystemColorPalette ReadSystemColors() {
  return SystemColorPalette{
      ColorRefToArgb(GetSysColor(COLOR_WINDOW)),
      ColorRefToArgb(GetSysColor(COLOR_WINDOWTEXT)),
      ColorRefToArgb(GetSysColor(COLOR_HIGHLIGHT)),
      ColorRefToArgb(GetSysColor(COLOR_HIGHLIGHTTEXT)),
      ColorRefToArgb(GetSysColor(COLOR_BTNTEXT)),
      ColorRefToArgb(GetSysColor(COLOR_GRAYTEXT)),
      ColorRefToArgb(GetSysColor(COLOR_HOTLIGHT)),
  };
}

void RefreshSystemTelemetry() {
  high_contrast = ReadOsHighContrast();
  system_colors = ReadSystemColors();
}

Value BuildSystemColorsValue() {
  flutter::EncodableMap map;
  map[Value("window")] = Value(system_colors.window);
  map[Value("windowText")] = Value(system_colors.window_text);
  map[Value("highlight")] = Value(system_colors.highlight);
  map[Value("highlightText")] = Value(system_colors.highlight_text);
  map[Value("buttonText")] = Value(system_colors.button_text);
  map[Value("grayText")] = Value(system_colors.gray_text);
  map[Value("hotlight")] = Value(system_colors.hotlight);
  return Value(std::move(map));
}

std::optional<bool> ClientMotionDisabled() {
  BOOL enabled = TRUE;
  if (!SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &enabled, 0)) {
    return std::nullopt;
  }
  return enabled == FALSE;
}

void ReportClientMotion() {
  const auto disabled = ClientMotionDisabled();
  if (!motion_channel || !disabled.has_value() ||
      disabled == last_motion_disabled) return;
  last_motion_disabled = disabled;
  motion_channel->InvokeMethod("changed", std::make_unique<Value>(*disabled));
}

void Report(HWND window) {
  zoomed = IsZoomed(window) != FALSE;
  if (channel) {
    channel->InvokeMethod(
        "state",
        std::make_unique<Value>(flutter::EncodableList{
            Value(zoomed),
            Value(hover),
            Value(pressed),
            Value(active),
            Value(high_contrast),
            Value(backdrop_active),
            BuildSystemColorsValue(),
        }));
  }
}

void ApplyCornerPreference(HWND window) {
  if (!window || WindowsBuildNumber() < 22000) return;
  const DWORD pref = IsZoomed(window) ? kDwmWcDoNotRound : kDwmWcRound;
  DwmSetWindowAttribute(window, DWMWA_WINDOW_CORNER_PREFERENCE, &pref,
                        sizeof(pref));
}

void ShowSystemMenuAt(HWND hwnd, int screen_x, int screen_y) {
  if (has_modal_barrier) return;
  HMENU menu = GetSystemMenu(hwnd, FALSE);
  if (!menu) return;
  const bool is_zoomed = IsZoomed(hwnd) != FALSE;
  EnableMenuItem(menu, SC_RESTORE,
                 MF_BYCOMMAND | (is_zoomed ? MF_ENABLED : MF_GRAYED));
  EnableMenuItem(menu, SC_MOVE,
                 MF_BYCOMMAND | (is_zoomed ? MF_GRAYED : MF_ENABLED));
  EnableMenuItem(menu, SC_SIZE,
                 MF_BYCOMMAND | (is_zoomed ? MF_GRAYED : MF_ENABLED));
  EnableMenuItem(menu, SC_MINIMIZE, MF_BYCOMMAND | MF_ENABLED);
  EnableMenuItem(menu, SC_MAXIMIZE,
                 MF_BYCOMMAND | (is_zoomed ? MF_GRAYED : MF_ENABLED));
  EnableMenuItem(menu, SC_CLOSE, MF_BYCOMMAND | MF_ENABLED);
  SetMenuDefaultItem(menu, is_zoomed ? SC_RESTORE : SC_MAXIMIZE, FALSE);
  const int cmd = TrackPopupMenu(
      menu, TPM_RIGHTBUTTON | TPM_RETURNCMD,
      screen_x, screen_y, 0, hwnd, nullptr);
  PostMessage(hwnd, WM_NULL, 0, 0);
  if (cmd != 0) {
    PostMessage(hwnd, WM_SYSCOMMAND, static_cast<WPARAM>(cmd), 0);
  }
}

std::string WallpaperPath() {
  wchar_t buffer[MAX_PATH * 2] = {};
  if (!SystemParametersInfoW(SPI_GETDESKWALLPAPER,
                             static_cast<UINT>(_countof(buffer)), buffer, 0) ||
      buffer[0] == 0) {
    wchar_t appdata[MAX_PATH] = {};
    const DWORD length = GetEnvironmentVariableW(L"APPDATA", appdata, MAX_PATH);
    if (length == 0 || length >= MAX_PATH) return {};
    const std::wstring fallback =
        std::wstring(appdata) +
        L"\\Microsoft\\Windows\\Themes\\TranscodedWallpaper";
    if (GetFileAttributesW(fallback.c_str()) == INVALID_FILE_ATTRIBUTES) {
      return {};
    }
    wcsncpy_s(buffer, fallback.c_str(), _TRUNCATE);
  }
  const int bytes = WideCharToMultiByte(CP_UTF8, 0, buffer, -1, nullptr, 0,
                                        nullptr, nullptr);
  if (bytes <= 1) return {};
  std::string utf8(static_cast<size_t>(bytes - 1), '\0');
  WideCharToMultiByte(CP_UTF8, 0, buffer, -1, utf8.data(), bytes, nullptr,
                      nullptr);
  return utf8;
}

// Physical pixels: client origin, then the monitor the window is on. Flutter
// uses these to draw a wallpaper-based Mica backdrop at the right offset.
void ReportGeometry(HWND window) {
  if (!channel || !window || IsIconic(window)) return;
  POINT origin{0, 0};
  ClientToScreen(window, &origin);
  MONITORINFO monitor{};
  monitor.cbSize = sizeof(monitor);
  if (!GetMonitorInfo(MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST),
                      &monitor)) {
    return;
  }
  const RECT& area = monitor.rcMonitor;
  channel->InvokeMethod(
      "geometry",
      std::make_unique<Value>(flutter::EncodableList{
          Value(static_cast<int32_t>(origin.x)),
          Value(static_cast<int32_t>(origin.y)),
          Value(static_cast<int32_t>(area.left)),
          Value(static_cast<int32_t>(area.top)),
          Value(static_cast<int32_t>(area.right - area.left)),
          Value(static_cast<int32_t>(area.bottom - area.top)),
      }));
}

void ApplyAppearance(HWND window) {
  if (!window) {
    backdrop_active = false;
    return;
  }
  RefreshSystemTelemetry();
  ApplyCornerPreference(window);

  const BOOL use_dark = dark_mode ? TRUE : FALSE;
  if (FAILED(DwmSetWindowAttribute(window, DWMWA_USE_IMMERSIVE_DARK_MODE,
                                   &use_dark, sizeof(use_dark)))) {
    DwmSetWindowAttribute(window, DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1,
                          &use_dark, sizeof(use_dark));
  }

  BOOL dwm_enabled = FALSE;
  const bool composition_ok =
      SUCCEEDED(DwmIsCompositionEnabled(&dwm_enabled)) && dwm_enabled;
  const bool effective_hc = requested_high_contrast || high_contrast;
  const bool wants_mica = backdrop_mode == "mica";
  const bool wants_acrylic = backdrop_mode == "acrylic";
  // Native DWM Mica extends the frame over the whole window, which makes
  // Windows paint its own caption and buttons under the Flutter title bar.
  // Keep it off; the shell paints its own Mica-style backdrop in Flutter.
  constexpr bool kNativeBackdrop = false;
  const bool wants_backdrop =
      kNativeBackdrop && !effective_hc && (wants_mica || wants_acrylic);
  const DWORD build = WindowsBuildNumber();

  bool next_backdrop = false;
  if (composition_ok && build >= 22621) {
    DWORD type = kDwmSbtNone;
    if (wants_backdrop) {
      type = wants_acrylic ? kDwmSbtTransientWindow : kDwmSbtMainWindow;
    }
    const HRESULT hr = DwmSetWindowAttribute(window, DWMWA_SYSTEMBACKDROP_TYPE,
                                             &type, sizeof(type));
    next_backdrop = wants_backdrop && SUCCEEDED(hr);
  } else if (composition_ok && build >= 22000) {
    BOOL enable = (wants_backdrop && wants_mica) ? TRUE : FALSE;
    const HRESULT hr =
        DwmSetWindowAttribute(window, DWMWA_MICA_EFFECT, &enable, sizeof(enable));
    next_backdrop = (wants_backdrop && wants_mica) && SUCCEEDED(hr);
  } else {
    next_backdrop = false;
  }

  if (next_backdrop) {
    MARGINS extended{-1, -1, -1, -1};
    if (FAILED(DwmExtendFrameIntoClientArea(window, &extended))) {
      next_backdrop = false;
    }
  }
  if (!next_backdrop) {
    MARGINS minimal{0, 0, 1, 0};
    DwmExtendFrameIntoClientArea(window, &minimal);
  }

  backdrop_active = next_backdrop;
  SetWindowPos(window, nullptr, 0, 0, 0, 0,
               SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE |
                   SWP_FRAMECHANGED);
}

std::optional<double> AsDouble(const Value& value) {
  if (const auto* d = std::get_if<double>(&value)) return *d;
  if (const auto* i32 = std::get_if<int32_t>(&value)) return static_cast<double>(*i32);
  if (const auto* i64 = std::get_if<int64_t>(&value)) return static_cast<double>(*i64);
  return std::nullopt;
}

std::optional<LogicalRect> ParseRect(const Value& value) {
  if (value.IsNull()) return std::nullopt;
  const auto* list = std::get_if<flutter::EncodableList>(&value);
  if (!list || list->size() != 4) return std::nullopt;
  const auto l = AsDouble((*list)[0]);
  const auto t = AsDouble((*list)[1]);
  const auto r = AsDouble((*list)[2]);
  const auto b = AsDouble((*list)[3]);
  if (!l || !t || !r || !b) return std::nullopt;
  return LogicalRect{*l, *t, *r, *b};
}

const Value* FindMapValue(const flutter::EncodableMap& map, const char* key) {
  const auto it = map.find(Value(key));
  return it == map.end() ? nullptr : &it->second;
}

bool ContainsScaledRect(const LogicalRect& rect, double scale, LONG x, LONG y) {
  const LONG left = static_cast<LONG>(std::lround(rect.left * scale));
  const LONG top = static_cast<LONG>(std::lround(rect.top * scale));
  const LONG right = static_cast<LONG>(std::lround(rect.right * scale));
  const LONG bottom = static_cast<LONG>(std::lround(rect.bottom * scale));
  return right > left && bottom > top &&
         x >= left && x < right && y >= top && y < bottom;
}

LRESULT HitAt(HWND window, LPARAM point) {
  POINT pos{GET_X_LPARAM(point), GET_Y_LPARAM(point)};
  ScreenToClient(window, &pos);
  RECT r{};
  GetClientRect(window, &r);
  const auto x = pos.x, y = pos.y;
  const auto width = r.right, height = r.bottom;
  if (!IsZoomed(window)) {
    const int edge = Scale(window, 5);
    if (y < edge) {
      return x < edge ? HTTOPLEFT : x >= width - edge ? HTTOPRIGHT : HTTOP;
    }
    if (y >= height - edge) {
      return x < edge ? HTBOTTOMLEFT : x >= width - edge ? HTBOTTOMRIGHT : HTBOTTOM;
    }
    if (x < edge) return HTLEFT;
    if (x >= width - edge) return HTRIGHT;
  }
  if (has_modal_barrier) {
    return HTCLIENT;
  }
  if (!has_title_bar_metrics) {
    if (y >= 0 && y < Scale(window, 48)) {
      if (x >= width - Scale(window, 92) && x < width - Scale(window, 46)) {
        return HTMAXBUTTON;
      }
      // Neither the left navigation buttons nor the right search box is a drag zone.
      if (x >= Scale(window, 112) && x < width - Scale(window, 480)) {
        return HTCAPTION;
      }
    }
    return HTCLIENT;
  }
  const double scale = DpiScale(window);
  const LONG title_limit = static_cast<LONG>(std::lround(title_bar_height * scale));
  if (title_bar_height > 0.0 && (y < 0 || y >= title_limit)) {
    return HTCLIENT;
  }
  if (min_rect && ContainsScaledRect(*min_rect, scale, x, y)) {
    return HTCLIENT;
  }
  if (close_rect && ContainsScaledRect(*close_rect, scale, x, y)) {
    return HTCLIENT;
  }
  if (max_rect && ContainsScaledRect(*max_rect, scale, x, y)) {
    return HTMAXBUTTON;
  }
  for (const auto& drag_rect : drag_rects) {
    if (ContainsScaledRect(drag_rect, scale, x, y)) {
      return HTCAPTION;
    }
  }
  return HTCLIENT;
}

LRESULT CALLBACK ChildProc(HWND child, UINT msg, WPARAM wp, LPARAM lp,
                           UINT_PTR id, DWORD_PTR data) {
  HWND frame = reinterpret_cast<HWND>(data);
  if (msg == WM_NCHITTEST && HitAt(frame, lp) != HTCLIENT) {
    return HTTRANSPARENT;
  }
  if ((msg == WM_SYSKEYDOWN || msg == WM_SYSCHAR) && wp == VK_SPACE &&
      (lp & (1 << 29)) != 0) {
    if (msg == WM_SYSCHAR) {
      PostMessage(frame, WM_SYSCOMMAND, SC_KEYMENU, VK_SPACE);
    }
    return 0;
  }
  if (msg == WM_NCDESTROY) RemoveWindowSubclass(child, ChildProc, id);
  return DefSubclassProc(child, msg, wp, lp);
}

void Toggle(HWND handle) {
  PostMessage(handle, WM_SYSCOMMAND,
              IsZoomed(handle) ? SC_RESTORE : SC_MAXIMIZE, 0);
}
}  // namespace

void ReceiveManagerBootstrap() {
  // Only read the inherited anonymous pipe when started in managed mode.
  HANDLE in = GetStdHandle(STD_INPUT_HANDLE);
  if (!in || in == INVALID_HANDLE_VALUE || GetFileType(in) != FILE_TYPE_PIPE)
    return;
  const auto deadline = GetTickCount64() + 2500;
  std::array<char, 8192> buffer{};
  while (GetTickCount64() < deadline) {
    DWORD ready = 0;
    if (!PeekNamedPipe(in, nullptr, 0, nullptr, &ready, nullptr)) break;
    if (ready == 0) {
      Sleep(10);
      continue;
    }
    if (ready > buffer.size() - bootstrap.size()) break;
    DWORD read = 0;
    if (!ReadFile(in, buffer.data(), ready, &read, nullptr) || read == 0)
      break;
    bootstrap.append(buffer.data(), read);
    SecureZeroMemory(buffer.data(), read);
    if (!bootstrap.empty() && bootstrap.back() == '\n') {
      manager_parent = ParentProcessId();
      return;
    }
  }
  if (!bootstrap.empty()) SecureZeroMemory(bootstrap.data(), bootstrap.size());
  bootstrap.clear();
}

void ResetFrame() {
  motion_channel.reset();
  last_motion_disabled.reset();
  channel.reset();
  appearance_configured = false;
  backdrop_active = false;
}

void InstallFrame(HWND frame, HWND child, flutter::BinaryMessenger* messenger) {
  active = (GetForegroundWindow() == frame);
  current_dpi = WindowDpi(frame);
  RefreshSystemTelemetry();

  channel = std::make_unique<Channel>(messenger, "modavd/frame",
                                      &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler([frame](const auto& call, auto result) {
    const auto& name = call.method_name();

    if (name == "openOfficialInstall") {
      auto opened = ShellExecuteW(nullptr, L"open",
          L"https://github.com/ModAVD/ModAVD/releases", nullptr, nullptr, SW_SHOWNORMAL);
      result->Success(Value(reinterpret_cast<INT_PTR>(opened) > 32));
      return;
    }
    if (name == "takeManagerBootstrap") {
      if (bootstrap.empty() || manager_parent == 0) { result->Success(); return; }
      const auto parent = static_cast<int64_t>(manager_parent);
      // The image path comes from Windows, not the bootstrap JSON.
      auto image = RunningImagePath(manager_parent);
      manager_parent = 0;
      if (image.empty()) {
        result->Success();
      } else {
        result->Success(Value(flutter::EncodableList{
            Value(bootstrap), Value(parent), Value(image)}));
      }
      SecureZeroMemory(bootstrap.data(), bootstrap.size());
      bootstrap.clear();
      return;
    } else if (name == "setAppearance") {
      const auto* args =
          call.arguments()
              ? std::get_if<flutter::EncodableMap>(call.arguments())
              : nullptr;
      if (args) {
        if (const auto* dark_val = FindMapValue(*args, "dark")) {
          if (const auto* b = std::get_if<bool>(dark_val)) dark_mode = *b;
        }
        if (const auto* hc_val = FindMapValue(*args, "highContrast")) {
          if (const auto* b = std::get_if<bool>(hc_val)) {
            requested_high_contrast = *b;
          }
        }
        if (const auto* backdrop_val = FindMapValue(*args, "backdrop")) {
          if (const auto* s = std::get_if<std::string>(backdrop_val)) {
            backdrop_mode = *s;
          }
        }
      }
      appearance_configured = true;
      ApplyAppearance(frame);
      result->Success(Value(backdrop_active));
      return;
    } else if (name == "wallpaper") {
      const std::string path = WallpaperPath();
      if (path.empty()) {
        result->Success();
      } else {
        result->Success(Value(path));
      }
      return;
    } else if (name == "geometry") {
      ReportGeometry(frame);
      result->Success();
      return;
    } else if (name == "setTitleBarMetrics") {
      const auto* args =
          call.arguments()
              ? std::get_if<flutter::EncodableMap>(call.arguments())
              : nullptr;
      if (!args) {
        result->Error("invalid_args", "Expected map for setTitleBarMetrics");
        return;
      }
      if (const auto* height_val = FindMapValue(*args, "titleBarHeight")) {
        if (const auto h = AsDouble(*height_val)) {
          title_bar_height = std::max(0.0, *h);
        }
      }
      if (const auto* barrier_val = FindMapValue(*args, "hasModalBarrier")) {
        if (const auto* b = std::get_if<bool>(barrier_val)) {
          has_modal_barrier = *b;
        }
      } else {
        has_modal_barrier = false;
      }
      drag_rects.clear();
      if (const auto* drags_val = FindMapValue(*args, "dragRects")) {
        if (const auto* list =
                std::get_if<flutter::EncodableList>(drags_val)) {
          drag_rects.reserve(list->size());
          for (const auto& item : *list) {
            if (const auto rect = ParseRect(item)) {
              drag_rects.push_back(*rect);
            }
          }
        }
      }
      min_rect.reset();
      if (const auto* min_val = FindMapValue(*args, "minRect")) {
        min_rect = ParseRect(*min_val);
      }
      max_rect.reset();
      if (const auto* max_val = FindMapValue(*args, "maxRect")) {
        max_rect = ParseRect(*max_val);
      }
      close_rect.reset();
      if (const auto* close_val = FindMapValue(*args, "closeRect")) {
        close_rect = ParseRect(*close_val);
      }
      has_title_bar_metrics = true;
      result->Success();
      return;
    } else if (name == "close") PostMessage(frame, WM_CLOSE, 0, 0);
    else if (name == "minimize") PostMessage(frame, WM_SYSCOMMAND, SC_MINIMIZE, 0);
    else if (name == "maximize") Toggle(frame);
    else if (name == "state") Report(frame);
    else if (name == "drag") {
      if (!has_modal_barrier) {
        POINT pt{};
        GetCursorPos(&pt);
        ReleaseCapture();
        PostMessage(frame, WM_NCLBUTTONDOWN, HTCAPTION, MAKELPARAM(pt.x, pt.y));
      }
    } else { result->NotImplemented(); return; }
    result->Success();
  });
  motion_channel = std::make_unique<Channel>(
      messenger, "modavd/motion", &flutter::StandardMethodCodec::GetInstance());
  motion_channel->SetMethodCallHandler([](const auto& call, auto result) {
    if (call.method_name() != "getDisabled") {
      result->NotImplemented();
      return;
    }
    const auto disabled = ClientMotionDisabled();
    if (disabled.has_value()) {
      last_motion_disabled = disabled;
      result->Success(Value(*disabled));
    } else {
      result->Success();
    }
  });
  SetWindowSubclass(child, ChildProc, 1, reinterpret_cast<DWORD_PTR>(frame));
  // Keep the original WS_OVERLAPPEDWINDOW style: native animations, Snap
  // Layouts and the system menu stay Win32, and with only a 1px frame extension
  // DWM paints no caption of its own. Mica is drawn by Flutter, not by DWM.
  ApplyCornerPreference(frame);
  MARGINS margin{0, 0, 1, 0};
  DwmExtendFrameIntoClientArea(frame, &margin);
  SetWindowPos(frame, nullptr, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE |
      SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
}

std::optional<LRESULT> FrameProc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
  switch (msg) {
    case WM_NCCALCSIZE:
      if (wp) {
        if (IsZoomed(hwnd)) {
          MONITORINFO info{};
          info.cbSize = sizeof(info);
          if (GetMonitorInfo(MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST), &info)) {
            reinterpret_cast<NCCALCSIZE_PARAMS*>(lp)->rgrc[0] = info.rcWork;
          }
        }
        return 0;
      }
      break;
    case WM_GETMINMAXINFO: {
      auto limits = reinterpret_cast<MINMAXINFO*>(lp);
      limits->ptMinTrackSize.x = Scale(hwnd, 480);
      limits->ptMinTrackSize.y = Scale(hwnd, 500);
      return 0;
    }
    case WM_ERASEBKGND:
      if (backdrop_active) {
        return 1;
      }
      break;
    case WM_NCHITTEST: return HitAt(hwnd, lp);
    case WM_NCMOUSEMOVE:
      if (!tracking) {
        TRACKMOUSEEVENT e{sizeof(TRACKMOUSEEVENT), TME_NONCLIENT | TME_LEAVE, hwnd, 0};
        tracking = TrackMouseEvent(&e) != FALSE;
      }
      if (hover != (wp == HTMAXBUTTON)) { hover = wp == HTMAXBUTTON; Report(hwnd); }
      break;  // DefWindowProc receives hover for Windows 11 snap layouts.
    case WM_NCMOUSELEAVE:
      tracking = false;
      if (hover) { hover = false; Report(hwnd); }
      break;
    case WM_NCLBUTTONDOWN:
      if (wp == HTMAXBUTTON) {
        pressed = true;
        SetCapture(hwnd);
        Report(hwnd);
        return 0;
      }
      break;
    case WM_NCLBUTTONUP:
      if (pressed) {
        pressed = false;
        const bool activate = (wp == HTMAXBUTTON);
        ReleaseCapture();
        if (activate) Toggle(hwnd);
        Report(hwnd);
        return 0;
      }
      break;
    case WM_LBUTTONUP:
      if (pressed) {
        pressed = false;
        POINT pt{GET_X_LPARAM(lp), GET_Y_LPARAM(lp)};
        ClientToScreen(hwnd, &pt);
        bool activate = HitAt(hwnd, MAKELPARAM(pt.x, pt.y)) == HTMAXBUTTON;
        ReleaseCapture();
        if (activate) Toggle(hwnd);
        Report(hwnd);
        return 0;
      }
      break;
    case WM_NCRBUTTONUP:
      if (wp == HTCAPTION && !has_modal_barrier) {
        ShowSystemMenuAt(hwnd, GET_X_LPARAM(lp), GET_Y_LPARAM(lp));
        return 0;
      }
      break;
    case WM_SYSKEYDOWN:
      if (wp == VK_SPACE && (lp & (1 << 29)) != 0) {
        return 0;
      }
      break;
    case WM_SYSCHAR:
      if (wp == VK_SPACE && (lp & (1 << 29)) != 0) {
        PostMessage(hwnd, WM_SYSCOMMAND, SC_KEYMENU, VK_SPACE);
        return 0;
      }
      break;
    case WM_SYSCOMMAND:
      if ((wp & 0xFFF0) == SC_KEYMENU && lp == VK_SPACE) {
        if (!has_modal_barrier) {
          POINT anchor{0, 0};
          ClientToScreen(hwnd, &anchor);
          ShowSystemMenuAt(hwnd, anchor.x, anchor.y);
        }
        return 0;
      }
      break;
    case WM_CAPTURECHANGED:
      if (pressed) { pressed = false; Report(hwnd); }
      break;
    case WM_ACTIVATE: {
      const bool now_active = (LOWORD(wp) != WA_INACTIVE);
      if (active != now_active) {
        active = now_active;
        Report(hwnd);
      }
      break;
    }
    case WM_DPICHANGED:
      if (HIWORD(wp) > 0) {
        current_dpi = HIWORD(wp);
      }
      break;
    case WM_MOVE:
      ReportGeometry(hwnd);
      break;
    case WM_SIZE:
      ReportGeometry(hwnd);
      if (zoomed != (IsZoomed(hwnd) != FALSE)) {
        ApplyCornerPreference(hwnd);
        Report(hwnd);
      }
      break;
    case WM_DWMCOLORIZATIONCOLORCHANGED:
      if (appearance_configured) {
        ApplyAppearance(hwnd);
        return 0;
      }
      break;
    case WM_SYSCOLORCHANGE: {
      const bool prev_hc = high_contrast;
      const auto prev_colors = system_colors;
      RefreshSystemTelemetry();
      if (appearance_configured && prev_hc != high_contrast) {
        ApplyAppearance(hwnd);
      }
      if (prev_hc != high_contrast || prev_colors != system_colors) {
        Report(hwnd);
      }
      break;
    }
    case WM_SETTINGCHANGE: {
      if (wp == SPI_SETDESKWALLPAPER && channel) {
        channel->InvokeMethod("wallpaperChanged", nullptr);
      }
      ReportClientMotion();
      const bool prev_hc = high_contrast;
      const auto prev_colors = system_colors;
      RefreshSystemTelemetry();
      if (appearance_configured && prev_hc != high_contrast) {
        ApplyAppearance(hwnd);
      }
      if (prev_hc != high_contrast || prev_colors != system_colors) {
        Report(hwnd);
      }
      break;
    }
    case WM_DESTROY:
      ResetFrame();
      break;
  }
  return std::nullopt;
}
