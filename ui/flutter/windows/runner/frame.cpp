#include <windows.h>
#include <shellapi.h>
// Custom Flutter title bar over a genuine WS_OVERLAPPEDWINDOW. The outer
// resize frame, native caption drag, system menu and snap target stay Win32.
#include <optional>
#include <memory>
#include <array>
#include <string>

#include <windows.h>
#include <tlhelp32.h>
#include <windowsx.h>
#include <commctrl.h>
#include <dwmapi.h>
#include <flutter_windows.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

namespace {
using Value = flutter::EncodableValue;
using Channel = flutter::MethodChannel<Value>;
std::unique_ptr<Channel> channel;
std::unique_ptr<Channel> motion_channel;
std::optional<bool> last_motion_disabled;
std::string bootstrap;
DWORD manager_parent = 0;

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
bool hover = false;
bool tracking = false;
bool zoomed = false;
bool pressed = false;
int Scale(HWND window, int value) {
  UINT dpi = FlutterDesktopGetDpiForMonitor(
      MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST));
  return MulDiv(value, static_cast<int>(dpi), 96);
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
    channel->InvokeMethod("state", std::make_unique<Value>(
        flutter::EncodableList{Value(zoomed),Value(hover),Value(pressed)}));
  }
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
  if (y >= 0 && y < Scale(window,48)) {
    if (x >= width - Scale(window,92) && x < width - Scale(window,46)) {
      return HTMAXBUTTON;
    }
    // Neither the left navigation buttons nor the right search box is a drag zone.
    if (x >= Scale(window,112) && x < width - Scale(window,480)) return HTCAPTION;
  }
  return HTCLIENT;
}
LRESULT CALLBACK ChildProc(HWND child, UINT msg, WPARAM wp, LPARAM lp,
                          UINT_PTR id, DWORD_PTR data) {
  if (msg == WM_NCHITTEST &&
      HitAt(reinterpret_cast<HWND>(data), lp) != HTCLIENT) return HTTRANSPARENT;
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

void InstallFrame(HWND frame, HWND child, flutter::BinaryMessenger* messenger) {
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
    } else if (name == "close") PostMessage(frame, WM_CLOSE, 0, 0);
    else if (name == "minimize") PostMessage(frame, WM_SYSCOMMAND, SC_MINIMIZE, 0);
    else if (name == "maximize") Toggle(frame);
    else if (name == "state") Report(frame);
    else if (name == "drag") {
      POINT pt{};
      GetCursorPos(&pt);
      ReleaseCapture();
      PostMessage(frame, WM_NCLBUTTONDOWN, HTCAPTION, MAKELPARAM(pt.x, pt.y));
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
  MARGINS margin{0,0,1,0};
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
    case WM_CAPTURECHANGED:
      if (pressed) { pressed = false; Report(hwnd); }
      break;
    case WM_SIZE:
      if (zoomed != (IsZoomed(hwnd) != FALSE)) Report(hwnd);
      break;
    case WM_SETTINGCHANGE:
      ReportClientMotion();
      break;
    case WM_DESTROY:
      motion_channel.reset();
      last_motion_disabled.reset();
      channel.reset();
      break;
  }
  return std::nullopt;
}
