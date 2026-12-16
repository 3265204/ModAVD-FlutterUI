// Bind the session to the expected local process before a cookie leaves Dart.
#include <winsock2.h>
#include <windows.h>
#include <iphlpapi.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <string>
#include <vector>

namespace {
using Value = flutter::EncodableValue;
bool OwnsListener(int32_t pid, int32_t port, const std::string& expected) {
  if (pid <= 0 || port <= 0 || port > 65535 || expected.empty()) return false;
  HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION | SYNCHRONIZE,
                               FALSE, static_cast<DWORD>(pid));
  if (!process) return false;
  wchar_t path[32768];
  DWORD len = static_cast<DWORD>(_countof(path));
  bool ok = QueryFullProcessImageNameW(process, 0, path, &len) != FALSE;
  if (ok) {
    std::wstring wanted(expected.size()+1, L'\0');
    ok = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, expected.c_str(), -1,
                             wanted.data(), static_cast<int>(wanted.size())) > 0
         && CompareStringOrdinal(path, -1, wanted.c_str(), -1, TRUE) == CSTR_EQUAL;
  }
  bool match = false;
  DWORD bytes = 0;
  if (ok && GetExtendedTcpTable(nullptr, &bytes, FALSE, AF_INET, TCP_TABLE_OWNER_PID_LISTENER,
                                0) == ERROR_INSUFFICIENT_BUFFER && bytes < 16000000) {
    std::vector<unsigned char> buf(bytes);
    if (GetExtendedTcpTable(buf.data(), &bytes, FALSE, AF_INET,
                             TCP_TABLE_OWNER_PID_LISTENER, 0) == NO_ERROR) {
      auto table = reinterpret_cast<const MIB_TCPTABLE_OWNER_PID*>(buf.data());
      for (DWORD i = 0; i < table->dwNumEntries; ++i) {
        const auto& row = table->table[i];
        if (row.dwLocalAddr == htonl(INADDR_LOOPBACK) &&
            ntohs(static_cast<u_short>(row.dwLocalPort)) == port &&
            row.dwOwningPid == static_cast<DWORD>(pid)) {
          match = WaitForSingleObject(process, 0) == WAIT_TIMEOUT;
          break;
        }
      }
    }
  }
  CloseHandle(process);
  return match;
}
int32_t FindOwnedListener(int32_t port, const std::string& expected) {
  if (port < 1024 || port > 65535 || port == 5037 || expected.empty()) return 0;
  DWORD bytes = 0;
  if (GetExtendedTcpTable(nullptr, &bytes, FALSE, AF_INET,
                          TCP_TABLE_OWNER_PID_LISTENER, 0) != ERROR_INSUFFICIENT_BUFFER ||
      bytes >= 16000000) return 0;
  std::vector<unsigned char> buf(bytes);
  if (GetExtendedTcpTable(buf.data(), &bytes, FALSE, AF_INET,
                          TCP_TABLE_OWNER_PID_LISTENER, 0) != NO_ERROR) return 0;
  auto table = reinterpret_cast<const MIB_TCPTABLE_OWNER_PID*>(buf.data());
  int32_t found = 0;
  for (DWORD i = 0; i < table->dwNumEntries; ++i) {
    const auto& row = table->table[i];
    if (row.dwLocalAddr != htonl(INADDR_LOOPBACK) ||
        ntohs(static_cast<u_short>(row.dwLocalPort)) != port) continue;
    if (found > 0) return 0;
    found = static_cast<int32_t>(row.dwOwningPid);
  }
  return OwnsListener(found, port, expected) ? found : 0;
}
}  // namespace

void RegisterOwnerCheck(flutter::BinaryMessenger* messenger) {
  flutter::MethodChannel<Value> channel(messenger, "modavd/owner",
                                        &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler([](const auto& call, auto result) {
    auto args = std::get_if<flutter::EncodableList>(call.arguments());
    if (call.method_name() == "listener") {
      if (!args || args->size() != 2) { result->Success(Value(int32_t{0})); return; }
      auto port = std::get_if<int32_t>(&(*args)[0]);
      auto path = std::get_if<std::string>(&(*args)[1]);
      result->Success(Value(port && path ? FindOwnedListener(*port, *path) : int32_t{0}));
      return;
    }
    if (call.method_name() != "check") { result->NotImplemented(); return; }
    if (!args || args->size() != 3) { result->Success(Value(false)); return; }
    auto pid = std::get_if<int32_t>(&(*args)[0]);
    auto port = std::get_if<int32_t>(&(*args)[1]);
    auto path = std::get_if<std::string>(&(*args)[2]);
    result->Success(Value(pid && port && path && OwnsListener(*pid, *port, *path)));
  });
}
