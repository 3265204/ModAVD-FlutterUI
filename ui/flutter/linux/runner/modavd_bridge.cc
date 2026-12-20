#include "modavd_bridge.h"

#include <dirent.h>
#include <errno.h>
#include <glib-unix.h>
#include <fcntl.h>
#include <poll.h>
#include <sys/stat.h>
#include <unistd.h>

#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

namespace {

std::string g_bootstrap;
pid_t g_parent_pid = 0;
FlMethodChannel* g_frame_channel = nullptr;
FlMethodChannel* g_owner_channel = nullptr;
GtkWindow* g_window = nullptr;
bool g_prefer_dark = false;

std::string TrimWhitespace(const std::string& s) {
  size_t start = 0;
  while (start < s.size() &&
         (s[start] == ' ' || s[start] == '\t' || s[start] == '\n' ||
          s[start] == '\r')) {
    ++start;
  }
  size_t end = s.size();
  while (end > start &&
         (s[end - 1] == ' ' || s[end - 1] == '\t' || s[end - 1] == '\n' ||
          s[end - 1] == '\r')) {
    --end;
  }
  return s.substr(start, end - start);
}

std::string UnquoteAndDecodeUri(std::string raw) {
  raw = TrimWhitespace(raw);
  if (raw.size() >= 2 &&
      ((raw.front() == '\'' && raw.back() == '\'') ||
       (raw.front() == '"' && raw.back() == '"'))) {
    raw = raw.substr(1, raw.size() - 2);
  }
  if (raw.rfind("file://", 0) == 0) {
    gchar* path = g_filename_from_uri(raw.c_str(), nullptr, nullptr);
    if (path) {
      std::string out(path);
      g_free(path);
      return out;
    }
    raw = raw.substr(7);
  }
  return raw;
}

bool ReadableFile(const std::string& path) {
  if (path.empty() || path.front() != '/') return false;
  struct stat st{};
  return stat(path.c_str(), &st) == 0 && S_ISREG(st.st_mode) &&
         access(path.c_str(), R_OK) == 0;
}

std::string RunSingleLineCommand(const char* cmd) {
  gchar* stdout_buf = nullptr;
  gint exit_status = 0;
  if (!g_spawn_command_line_sync(cmd, &stdout_buf, nullptr, &exit_status,
                                 nullptr)) {
    return {};
  }
  std::string out;
  if (stdout_buf && exit_status == 0) {
    out = TrimWhitespace(stdout_buf);
  }
  g_free(stdout_buf);
  return out;
}

bool EndsWithInsensitive(const std::string& s, const char* suffix) {
  const size_t n = std::strlen(suffix);
  if (s.size() < n) return false;
  return g_ascii_strcasecmp(s.c_str() + (s.size() - n), suffix) == 0;
}

bool IsSupportedImage(const std::string& path) {
  return EndsWithInsensitive(path, ".png") ||
         EndsWithInsensitive(path, ".jpg") ||
         EndsWithInsensitive(path, ".jpeg") ||
         EndsWithInsensitive(path, ".webp") ||
         EndsWithInsensitive(path, ".bmp") ||
         EndsWithInsensitive(path, ".gif") ||
         EndsWithInsensitive(path, ".svg") ||
         EndsWithInsensitive(path, ".svgz");
}

std::string ResolveReadableImage(const std::string& path) {
  if (!ReadableFile(path)) return {};
  char resolved[PATH_MAX];
  const std::string actual =
      realpath(path.c_str(), resolved) ? std::string(resolved) : path;
  if (!IsSupportedImage(actual)) return {};
  return actual;
}

std::string Unquote(std::string raw);
std::string RenderColorWallpaperPng(const std::string& cache_key,
                                    const std::string& c1_str,
                                    const std::string& c2_str,
                                    const std::string& shading);

std::string DetectGnomeWallpaper() {
  const char* cmds_dark[] = {
      "gsettings get org.gnome.desktop.background picture-uri-dark",
      "gsettings get org.gnome.desktop.background picture-uri",
  };
  const char* cmds_light[] = {
      "gsettings get org.gnome.desktop.background picture-uri",
      "gsettings get org.gnome.desktop.background picture-uri-dark",
  };
  const auto& cmds = g_prefer_dark ? cmds_dark : cmds_light;
  for (const char* cmd : cmds) {
    std::string path =
        ResolveReadableImage(UnquoteAndDecodeUri(RunSingleLineCommand(cmd)));
    if (!path.empty()) return path;
  }
  const std::string shading = Unquote(RunSingleLineCommand(
      "gsettings get org.gnome.desktop.background color-shading-type"));
  const std::string c1 = Unquote(RunSingleLineCommand(
      "gsettings get org.gnome.desktop.background primary-color"));
  const std::string c2 = Unquote(RunSingleLineCommand(
      "gsettings get org.gnome.desktop.background secondary-color"));
  if (!c1.empty()) {
    return RenderColorWallpaperPng("gnome", c1, c2, shading);
  }
  return {};
}

std::string DetectXfceWallpaper() {
  std::string props = RunSingleLineCommand("xfconf-query -c xfce4-desktop -l");
  if (props.empty()) return {};
  std::istringstream iss(props);
  std::string line;
  while (std::getline(iss, line)) {
    line = TrimWhitespace(line);
    if (line.find("last-image") == std::string::npos) continue;
    std::string cmd = "xfconf-query -c xfce4-desktop -p " + line;
    std::string path =
        ResolveReadableImage(UnquoteAndDecodeUri(RunSingleLineCommand(cmd.c_str())));
    if (!path.empty()) return path;
  }
  return {};
}

std::string DetectCinnamonWallpaper() {
  std::string path = ResolveReadableImage(UnquoteAndDecodeUri(
      RunSingleLineCommand("gsettings get org.cinnamon.desktop.background picture-uri")));
  if (!path.empty()) return path;
  const std::string shading = Unquote(RunSingleLineCommand(
      "gsettings get org.cinnamon.desktop.background color-shading-type"));
  const std::string c1 = Unquote(RunSingleLineCommand(
      "gsettings get org.cinnamon.desktop.background primary-color"));
  const std::string c2 = Unquote(RunSingleLineCommand(
      "gsettings get org.cinnamon.desktop.background secondary-color"));
  if (!c1.empty()) {
    return RenderColorWallpaperPng("cinnamon", c1, c2, shading);
  }
  return {};
}

std::string Unquote(std::string raw) {
  raw = TrimWhitespace(raw);
  if (raw.size() >= 2 &&
      ((raw.front() == '\'' && raw.back() == '\'') ||
       (raw.front() == '"' && raw.back() == '"'))) {
    raw = raw.substr(1, raw.size() - 2);
  }
  return raw;
}

std::string RenderColorWallpaperPng(const std::string& cache_key,
                                    const std::string& c1_str,
                                    const std::string& c2_str,
                                    const std::string& shading) {
  GdkRGBA c1{};
  GdkRGBA c2{};
  if (!gdk_rgba_parse(&c1, c1_str.c_str())) return {};
  if (c2_str.empty() || !gdk_rgba_parse(&c2, c2_str.c_str())) c2 = c1;
  const char* cache_dir = g_get_user_cache_dir();
  if (!cache_dir) return {};
  g_autofree gchar* hash = g_compute_checksum_for_string(
      G_CHECKSUM_SHA256,
      (cache_key + "|" + c1_str + "|" + c2_str + "|" + shading).c_str(), -1);
  if (!hash) return {};
  const std::string out_dir = std::string(cache_dir) + "/modavd";
  g_mkdir_with_parents(out_dir.c_str(), 0700);
  const std::string out_path =
      out_dir + "/wallpaper-" + std::string(hash).substr(0, 16) + ".png";
  struct stat st{};
  if (stat(out_path.c_str(), &st) == 0 && st.st_size > 0) return out_path;
  constexpr int kW = 128;
  constexpr int kH = 72;
  g_autoptr(GdkPixbuf) pixbuf =
      gdk_pixbuf_new(GDK_COLORSPACE_RGB, FALSE, 8, kW, kH);
  if (!pixbuf) return {};
  guchar* pixels = gdk_pixbuf_get_pixels(pixbuf);
  const int rowstride = gdk_pixbuf_get_rowstride(pixbuf);
  const bool horiz = shading == "horizontal-gradient";
  const bool solid = shading == "solid";
  for (int y = 0; y < kH; ++y) {
    guchar* row = pixels + y * rowstride;
    for (int x = 0; x < kW; ++x) {
      const double t = solid
                           ? 0.0
                           : horiz ? static_cast<double>(x) / (kW - 1)
                                   : static_cast<double>(y) / (kH - 1);
      row[x * 3 + 0] = static_cast<guchar>(
          std::clamp((c1.red * (1.0 - t) + c2.red * t) * 255.0, 0.0, 255.0));
      row[x * 3 + 1] = static_cast<guchar>(
          std::clamp((c1.green * (1.0 - t) + c2.green * t) * 255.0, 0.0, 255.0));
      row[x * 3 + 2] = static_cast<guchar>(
          std::clamp((c1.blue * (1.0 - t) + c2.blue * t) * 255.0, 0.0, 255.0));
    }
  }
  g_autoptr(GError) err = nullptr;
  if (!gdk_pixbuf_save(pixbuf, out_path.c_str(), "png", &err, nullptr)) {
    return {};
  }
  return out_path;
}

std::string DetectMateWallpaper() {
  std::string path = ResolveReadableImage(UnquoteAndDecodeUri(
      RunSingleLineCommand("gsettings get org.mate.background picture-filename")));
  if (!path.empty()) return path;
  const std::string shading =
      Unquote(RunSingleLineCommand("gsettings get org.mate.background color-shading-type"));
  const std::string c1 =
      Unquote(RunSingleLineCommand("gsettings get org.mate.background primary-color"));
  const std::string c2 =
      Unquote(RunSingleLineCommand("gsettings get org.mate.background secondary-color"));
  if (!c1.empty()) {
    return RenderColorWallpaperPng("mate", c1, c2, shading);
  }
  return {};
}

std::string PickKdeWallpaperFromDir(const std::string& dir_path) {
  const std::string images_dir = dir_path + "/contents/images";
  DIR* dir = opendir(images_dir.c_str());
  if (!dir) return {};
  std::string best;
  off_t best_size = 0;
  while (struct dirent* entry = readdir(dir)) {
    if (entry->d_name[0] == '.') continue;
    const std::string candidate =
        ResolveReadableImage(images_dir + "/" + entry->d_name);
    if (candidate.empty()) continue;
    struct stat st{};
    if (stat(candidate.c_str(), &st) == 0 && st.st_size > best_size) {
      best_size = st.st_size;
      best = candidate;
    }
  }
  closedir(dir);
  return best;
}

std::string DetectKdeWallpaper() {
  const char* home = g_get_home_dir();
  if (!home) return {};
  const std::string cfg =
      std::string(home) + "/.config/plasma-org.kde.plasma.desktop-appletsrc";
  std::ifstream in(cfg);
  if (!in.is_open()) return {};
  std::string line;
  while (std::getline(in, line)) {
    if (line.rfind("Image=", 0) == 0) {
      const std::string raw = UnquoteAndDecodeUri(line.substr(6));
      if (auto file = ResolveReadableImage(raw); !file.empty()) return file;
      struct stat st{};
      if (stat(raw.c_str(), &st) == 0 && S_ISDIR(st.st_mode)) {
        if (auto picked = PickKdeWallpaperFromDir(raw); !picked.empty()) {
          return picked;
        }
      }
    }
  }
  return {};
}

std::string EnsureRasterWallpaper(const std::string& path) {
  if (!EndsWithInsensitive(path, ".svg") &&
      !EndsWithInsensitive(path, ".svgz")) {
    return path;
  }
  const char* cache_dir = g_get_user_cache_dir();
  if (!cache_dir) return {};
  g_autofree gchar* hash =
      g_compute_checksum_for_string(G_CHECKSUM_SHA256, path.c_str(), -1);
  if (!hash) return {};
  const std::string out_dir = std::string(cache_dir) + "/modavd";
  g_mkdir_with_parents(out_dir.c_str(), 0700);
  const std::string out_path =
      out_dir + "/wallpaper-" + std::string(hash).substr(0, 16) + ".png";
  struct stat src_st{};
  struct stat dst_st{};
  if (stat(path.c_str(), &src_st) == 0 && stat(out_path.c_str(), &dst_st) == 0 &&
      dst_st.st_mtime >= src_st.st_mtime && dst_st.st_size > 0) {
    return out_path;
  }
  g_autoptr(GError) err = nullptr;
  g_autoptr(GdkPixbuf) pixbuf =
      gdk_pixbuf_new_from_file_at_scale(path.c_str(), 256, -1, TRUE, &err);
  if (!pixbuf) return {};
  if (!gdk_pixbuf_save(pixbuf, out_path.c_str(), "png", &err, nullptr)) {
    return {};
  }
  return out_path;
}

std::string DetectWallpaperPath() {
  const char* raw_desktop = g_getenv("XDG_CURRENT_DESKTOP");
  g_autofree gchar* lower_desktop =
      raw_desktop ? g_ascii_strdown(raw_desktop, -1) : nullptr;
  auto is_desktop = [&](const char* name) {
    return lower_desktop && std::strstr(lower_desktop, name) != nullptr;
  };
  auto try_raster = [](const std::string& p) -> std::string {
    return p.empty() ? std::string{} : EnsureRasterWallpaper(p);
  };
  if (is_desktop("cinnamon")) {
    return try_raster(DetectCinnamonWallpaper());
  }
  if (is_desktop("mate")) {
    return try_raster(DetectMateWallpaper());
  }
  if (is_desktop("xfce")) {
    return try_raster(DetectXfceWallpaper());
  }
  if (is_desktop("kde")) {
    return try_raster(DetectKdeWallpaper());
  }
  if (is_desktop("gnome")) {
    return try_raster(DetectGnomeWallpaper());
  }
  // Fallback across supported desktops only when XDG_CURRENT_DESKTOP is unset or unknown.
  if (auto r = try_raster(DetectGnomeWallpaper()); !r.empty()) return r;
  if (auto r = try_raster(DetectCinnamonWallpaper()); !r.empty()) return r;
  if (auto r = try_raster(DetectMateWallpaper()); !r.empty()) return r;
  if (auto r = try_raster(DetectKdeWallpaper()); !r.empty()) return r;
  if (auto r = try_raster(DetectXfceWallpaper()); !r.empty()) return r;
  return {};
}

void SendGeometry() {
  if (!g_frame_channel || !g_window) return;
  GdkWindow* gdk_win = gtk_widget_get_window(GTK_WIDGET(g_window));
  if (!gdk_win) return;
  GdkDisplay* display = gdk_window_get_display(gdk_win);
  GdkMonitor* monitor =
      display ? gdk_display_get_monitor_at_window(display, gdk_win) : nullptr;
  if (!monitor) return;
  gint ox = 0;
  gint oy = 0;
  gtk_window_get_position(g_window, &ox, &oy);
  GdkRectangle rect{};
  gdk_monitor_get_geometry(monitor, &rect);
  const gint scale = std::max<gint>(1, gtk_widget_get_scale_factor(GTK_WIDGET(g_window)));
  g_autoptr(FlValue) args = fl_value_new_list();
  fl_value_append_take(args, fl_value_new_int(static_cast<int64_t>(ox * scale)));
  fl_value_append_take(args, fl_value_new_int(static_cast<int64_t>(oy * scale)));
  fl_value_append_take(args, fl_value_new_int(static_cast<int64_t>(rect.x * scale)));
  fl_value_append_take(args, fl_value_new_int(static_cast<int64_t>(rect.y * scale)));
  fl_value_append_take(args, fl_value_new_int(static_cast<int64_t>(rect.width * scale)));
  fl_value_append_take(args, fl_value_new_int(static_cast<int64_t>(rect.height * scale)));
  fl_method_channel_invoke_method(g_frame_channel, "geometry", args, nullptr,
                                  nullptr, nullptr);
}

void SendWindowState() {
  if (!g_frame_channel || !g_window) return;
  const bool zoomed = gtk_window_is_maximized(g_window);
  const bool active = gtk_window_is_active(g_window);
  g_autoptr(FlValue) args = fl_value_new_list();
  fl_value_append_take(args, fl_value_new_bool(zoomed));
  fl_value_append_take(args, fl_value_new_bool(FALSE));
  fl_value_append_take(args, fl_value_new_bool(FALSE));
  fl_value_append_take(args, fl_value_new_bool(active));
  fl_value_append_take(args, fl_value_new_bool(FALSE));
  fl_value_append_take(args, fl_value_new_bool(FALSE));
  fl_method_channel_invoke_method(g_frame_channel, "state", args, nullptr,
                                  nullptr, nullptr);
}

gboolean OnConfigureEvent(GtkWidget* /*widget*/,
                          GdkEventConfigure* /*event*/,
                          gpointer /*user_data*/) {
  SendGeometry();
  return FALSE;
}

gboolean OnWindowStateEvent(GtkWidget* /*widget*/,
                            GdkEventWindowState* /*event*/,
                            gpointer /*user_data*/) {
  SendWindowState();
  SendGeometry();
  return FALSE;
}

void OnActiveNotify(GObject* /*obj*/,
                    GParamSpec* /*pspec*/,
                    gpointer /*user_data*/) {
  SendWindowState();
}

std::string ReadExePath(pid_t pid) {
  if (pid <= 0) return {};
  const std::string link = "/proc/" + std::to_string(pid) + "/exe";
  std::array<char, 4096> buf{};
  const ssize_t n = readlink(link.c_str(), buf.data(), buf.size() - 1);
  if (n <= 0) return {};
  return std::string(buf.data(), static_cast<size_t>(n));
}

// Finds the TCP socket inode listening on 127.0.0.1:<port> (or ::1:<port>).
std::string FindLoopbackListenerInode(int port) {
  if (port <= 0 || port > 65535) return {};
  const char* tables[] = {"/proc/net/tcp", "/proc/net/tcp6"};
  for (const char* table : tables) {
    std::ifstream in(table);
    std::string line;
    if (!std::getline(in, line)) continue;  // skip header
    while (std::getline(in, line)) {
      std::istringstream iss(line);
      std::string sl, local, rem, state, queue, tr, retrnsmt, uid, timeout, inode;
      if (!(iss >> sl >> local >> rem >> state >> queue >> tr >> retrnsmt >>
            uid >> timeout >> inode)) {
        continue;
      }
      if (state != "0A") continue;  // TCP_LISTEN
      const auto colon = local.rfind(':');
      if (colon == std::string::npos) continue;
      const std::string addr = local.substr(0, colon);
      const std::string port_hex = local.substr(colon + 1);
      char* end = nullptr;
      const long parsed_port = std::strtol(port_hex.c_str(), &end, 16);
      if (end == port_hex.c_str() || parsed_port != port) continue;
      const bool is_v4_loop = (addr == "0100007F");
      const bool is_v6_loop =
          (addr == "00000000000000000000000001000000");
      if (is_v4_loop || is_v6_loop) {
        return inode;
      }
    }
  }
  return {};
}

bool ProcessOwnsInode(pid_t pid, const std::string& inode) {
  const std::string target = "socket:[" + inode + "]";
  const std::string fd_dir = "/proc/" + std::to_string(pid) + "/fd";
  DIR* dir = opendir(fd_dir.c_str());
  if (!dir) return false;
  bool found = false;
  while (struct dirent* entry = readdir(dir)) {
    if (entry->d_name[0] == '.') continue;
    const std::string link = fd_dir + "/" + entry->d_name;
    std::array<char, 256> buf{};
    const ssize_t n = readlink(link.c_str(), buf.data(), buf.size() - 1);
    if (n > 0 && target.compare(0, target.size(), buf.data(),
                                static_cast<size_t>(n)) == 0) {
      found = true;
      break;
    }
  }
  closedir(dir);
  return found;
}

bool OwnsListener(pid_t pid, int port, const std::string& expected_exe) {
  if (pid <= 0 || expected_exe.empty()) return false;
  if (ReadExePath(pid) != expected_exe) return false;
  const std::string inode = FindLoopbackListenerInode(port);
  if (inode.empty()) return false;
  return ProcessOwnsInode(pid, inode);
}

pid_t FindListenerPid(int port, const std::string& expected_exe) {
  if (expected_exe.empty()) return 0;
  const std::string inode = FindLoopbackListenerInode(port);
  if (inode.empty()) return 0;
  DIR* proc = opendir("/proc");
  if (!proc) return 0;
  pid_t found = 0;
  while (struct dirent* entry = readdir(proc)) {
    char* end = nullptr;
    const long val = std::strtol(entry->d_name, &end, 10);
    if (end == entry->d_name || *end != '\0' || val <= 0) continue;
    const pid_t pid = static_cast<pid_t>(val);
    if (ReadExePath(pid) == expected_exe && ProcessOwnsInode(pid, inode)) {
      found = pid;
      break;
    }
  }
  closedir(proc);
  return found;
}

// The packaged manager owns the write end. EOF also covers a parent crash.
gboolean OnManagerControl(gint fd, GIOCondition condition, gpointer data) {
  auto* window = GTK_WINDOW(data);
  char requests[64];
  if (condition & G_IO_IN) {
    const ssize_t n = read(fd, requests, sizeof(requests));
    if (n > 0) {
      if (std::memchr(requests, 'F', n)) gtk_window_present(window);
      return G_SOURCE_CONTINUE;
    }
    if (n < 0 && errno == EINTR) return G_SOURCE_CONTINUE;
  }
  close(fd);
  gtk_window_close(window);
  return G_SOURCE_REMOVE;
}

void HandleOwnerCall(FlMethodChannel* /*channel*/,
                     FlMethodCall* call,
                     gpointer /*user_data*/) {
  const gchar* method = fl_method_call_get_name(call);
  FlValue* args = fl_method_call_get_args(call);
  // Match host.ManagerRootKey on Linux, including alternate paths to one root.
  if (std::strcmp(method, "rootKey") == 0) {
    struct stat st{};
    if (!args || fl_value_get_type(args) != FL_VALUE_TYPE_STRING ||
        stat(fl_value_get_string(args), &st) != 0 || !S_ISDIR(st.st_mode)) {
      fl_method_call_respond_success(call, nullptr, nullptr);
      return;
    }
    const auto id = std::to_string(st.st_dev) + ":" + std::to_string(st.st_ino);
    g_autofree gchar* hash =
        g_compute_checksum_for_string(G_CHECKSUM_SHA256, id.c_str(), -1);
    g_autoptr(FlValue) result = fl_value_new_string_sized(hash, 16);
    fl_method_call_respond_success(call, result, nullptr);
    return;
  }
  if (std::strcmp(method, "check") == 0) {
    bool ok = false;
    if (args && fl_value_get_type(args) == FL_VALUE_TYPE_LIST &&
        fl_value_get_length(args) == 3) {
      FlValue* v_pid = fl_value_get_list_value(args, 0);
      FlValue* v_port = fl_value_get_list_value(args, 1);
      FlValue* v_exe = fl_value_get_list_value(args, 2);
      if (fl_value_get_type(v_pid) == FL_VALUE_TYPE_INT &&
          fl_value_get_type(v_port) == FL_VALUE_TYPE_INT &&
          fl_value_get_type(v_exe) == FL_VALUE_TYPE_STRING) {
        ok = OwnsListener(static_cast<pid_t>(fl_value_get_int(v_pid)),
                          static_cast<int>(fl_value_get_int(v_port)),
                          fl_value_get_string(v_exe));
      }
    }
    g_autoptr(FlValue) result = fl_value_new_bool(ok);
    fl_method_call_respond_success(call, result, nullptr);
    return;
  }
  if (std::strcmp(method, "listener") == 0) {
    pid_t pid = 0;
    if (args && fl_value_get_type(args) == FL_VALUE_TYPE_LIST &&
        fl_value_get_length(args) == 2) {
      FlValue* v_port = fl_value_get_list_value(args, 0);
      FlValue* v_exe = fl_value_get_list_value(args, 1);
      if (fl_value_get_type(v_port) == FL_VALUE_TYPE_INT &&
          fl_value_get_type(v_exe) == FL_VALUE_TYPE_STRING) {
        pid = FindListenerPid(static_cast<int>(fl_value_get_int(v_port)),
                              fl_value_get_string(v_exe));
      }
    }
    g_autoptr(FlValue) result = fl_value_new_int(static_cast<int64_t>(pid));
    fl_method_call_respond_success(call, result, nullptr);
    return;
  }
  fl_method_call_respond_not_implemented(call, nullptr);
}

void HandleFrameCall(FlMethodChannel* /*channel*/,
                     FlMethodCall* call,
                     gpointer /*user_data*/) {
  const gchar* method = fl_method_call_get_name(call);
  if (std::strcmp(method, "takeManagerBootstrap") == 0) {
    if (g_bootstrap.empty() || g_parent_pid <= 0) {
      fl_method_call_respond_success(call, nullptr, nullptr);
      return;
    }
    const std::string image = ReadExePath(g_parent_pid);
    const pid_t parent = g_parent_pid;
    g_parent_pid = 0;
    if (image.empty()) {
      std::fill(g_bootstrap.begin(), g_bootstrap.end(), '\0');
      g_bootstrap.clear();
      fl_method_call_respond_success(call, nullptr, nullptr);
      return;
    }
    g_autoptr(FlValue) list = fl_value_new_list();
    fl_value_append_take(list, fl_value_new_string(g_bootstrap.c_str()));
    fl_value_append_take(list, fl_value_new_int(static_cast<int64_t>(parent)));
    fl_value_append_take(list, fl_value_new_string(image.c_str()));
    std::fill(g_bootstrap.begin(), g_bootstrap.end(), '\0');
    g_bootstrap.clear();
    fl_method_call_respond_success(call, list, nullptr);
    return;
  }
  if (std::strcmp(method, "openOfficialInstall") == 0) {
    g_autoptr(GError) err = nullptr;
    const gboolean ok = gtk_show_uri_on_window(
        g_window, "https://github.com/ModAVD/ModAVD/releases", GDK_CURRENT_TIME,
        &err);
    g_autoptr(FlValue) result = fl_value_new_bool(ok);
    fl_method_call_respond_success(call, result, nullptr);
    return;
  }
  if (std::strcmp(method, "close") == 0 && g_window) {
    gtk_window_close(g_window);
    fl_method_call_respond_success(call, nullptr, nullptr);
    return;
  }
  if (std::strcmp(method, "minimize") == 0 && g_window) {
    gtk_window_iconify(g_window);
    fl_method_call_respond_success(call, nullptr, nullptr);
    return;
  }
  if (std::strcmp(method, "maximize") == 0 && g_window) {
    if (gtk_window_is_maximized(g_window)) {
      gtk_window_unmaximize(g_window);
    } else {
      gtk_window_maximize(g_window);
    }
    fl_method_call_respond_success(call, nullptr, nullptr);
    return;
  }
  if (std::strcmp(method, "drag") == 0 && g_window) {
    GdkDisplay* display = gtk_widget_get_display(GTK_WIDGET(g_window));
    GdkSeat* seat = display ? gdk_display_get_default_seat(display) : nullptr;
    GdkDevice* pointer = seat ? gdk_seat_get_pointer(seat) : nullptr;
    gint root_x = 0;
    gint root_y = 0;
    if (pointer) {
      gdk_device_get_position(pointer, nullptr, &root_x, &root_y);
      gtk_window_begin_move_drag(g_window, 1, root_x, root_y, GDK_CURRENT_TIME);
    }
    fl_method_call_respond_success(call, nullptr, nullptr);
    return;
  }
  if (std::strcmp(method, "setAppearance") == 0) {
    FlValue* args = fl_method_call_get_args(call);
    if (args && fl_value_get_type(args) == FL_VALUE_TYPE_MAP) {
      FlValue* v_dark = fl_value_lookup_string(args, "dark");
      if (v_dark && fl_value_get_type(v_dark) == FL_VALUE_TYPE_BOOL) {
        const bool next_dark = fl_value_get_bool(v_dark);
        if (next_dark != g_prefer_dark) {
          g_prefer_dark = next_dark;
          if (g_frame_channel) {
            fl_method_channel_invoke_method(g_frame_channel, "wallpaperChanged",
                                            nullptr, nullptr, nullptr, nullptr);
          }
        }
      }
    }
    g_autoptr(FlValue) result = fl_value_new_bool(FALSE);
    fl_method_call_respond_success(call, result, nullptr);
    return;
  }
  if (std::strcmp(method, "wallpaper") == 0) {
    const std::string path = DetectWallpaperPath();
    if (path.empty()) {
      fl_method_call_respond_success(call, nullptr, nullptr);
    } else {
      g_autoptr(FlValue) result = fl_value_new_string(path.c_str());
      fl_method_call_respond_success(call, result, nullptr);
    }
    return;
  }
  if (std::strcmp(method, "geometry") == 0) {
    SendGeometry();
    fl_method_call_respond_success(call, nullptr, nullptr);
    return;
  }
  if (std::strcmp(method, "state") == 0) {
    SendWindowState();
    fl_method_call_respond_success(call, nullptr, nullptr);
    return;
  }
  if (std::strcmp(method, "setTitleBarMetrics") == 0) {
    fl_method_call_respond_success(call, nullptr, nullptr);
    return;
  }
  fl_method_call_respond_not_implemented(call, nullptr);
}

}  // namespace

void modavd_receive_bootstrap() {
  struct stat st{};
  if (fstat(STDIN_FILENO, &st) != 0 || !S_ISFIFO(st.st_mode)) {
    return;
  }
  constexpr size_t kMaxBytes = 8192;
  std::array<char, 8192> buf{};
  struct pollfd pfd{};
  pfd.fd = STDIN_FILENO;
  pfd.events = POLLIN;
  for (int attempt = 0; attempt < 250; ++attempt) {
    const int ready = poll(&pfd, 1, 10);
    if (ready < 0) break;
    if (ready == 0) continue;
    const size_t avail = kMaxBytes - g_bootstrap.size();
    if (avail == 0) break;
    const ssize_t n = read(STDIN_FILENO, buf.data(), avail);
    if (n <= 0) break;
    g_bootstrap.append(buf.data(), static_cast<size_t>(n));
    std::fill(buf.begin(), buf.begin() + n, '\0');
    if (!g_bootstrap.empty() && g_bootstrap.back() == '\n') {
      g_parent_pid = getppid();
      return;
    }
  }
  std::fill(g_bootstrap.begin(), g_bootstrap.end(), '\0');
  g_bootstrap.clear();
}

void modavd_install_channels(GtkWindow* window, FlBinaryMessenger* messenger) {
  g_window = window;
  struct stat control{};
  if (g_parent_pid > 0 && fstat(3, &control) == 0 && S_ISFIFO(control.st_mode)) {
    fcntl(3, F_SETFD, FD_CLOEXEC);
    g_unix_fd_add(3, static_cast<GIOCondition>(G_IO_IN | G_IO_HUP | G_IO_ERR),
                  OnManagerControl, window);
  }
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_owner_channel = fl_method_channel_new(messenger, "modavd/owner",
                                          FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(g_owner_channel, HandleOwnerCall,
                                            nullptr, nullptr);
  g_frame_channel = fl_method_channel_new(messenger, "modavd/frame",
                                          FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(g_frame_channel, HandleFrameCall,
                                            nullptr, nullptr);
  g_signal_connect(G_OBJECT(window), "configure-event",
                   G_CALLBACK(OnConfigureEvent), nullptr);
  g_signal_connect(G_OBJECT(window), "window-state-event",
                   G_CALLBACK(OnWindowStateEvent), nullptr);
  g_signal_connect(G_OBJECT(window), "notify::is-active",
                   G_CALLBACK(OnActiveNotify), nullptr);
}
