#include "modavd_bridge.h"

#include <dirent.h>
#include <errno.h>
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

void HandleOwnerCall(FlMethodChannel* /*channel*/,
                     FlMethodCall* call,
                     gpointer /*user_data*/) {
  const gchar* method = fl_method_call_get_name(call);
  FlValue* args = fl_method_call_get_args(call);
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
  if (std::strcmp(method, "setAppearance") == 0) {
    g_autoptr(FlValue) result = fl_value_new_bool(FALSE);
    fl_method_call_respond_success(call, result, nullptr);
    return;
  }
  if (std::strcmp(method, "wallpaper") == 0 ||
      std::strcmp(method, "geometry") == 0 ||
      std::strcmp(method, "state") == 0 ||
      std::strcmp(method, "setTitleBarMetrics") == 0) {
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
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_owner_channel = fl_method_channel_new(messenger, "modavd/owner",
                                          FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(g_owner_channel, HandleOwnerCall,
                                            nullptr, nullptr);
  g_frame_channel = fl_method_channel_new(messenger, "modavd/frame",
                                          FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(g_frame_channel, HandleFrameCall,
                                            nullptr, nullptr);
}
