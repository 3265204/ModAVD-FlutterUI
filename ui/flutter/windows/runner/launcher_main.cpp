// Lightweight native launcher stub for ModAVD-FlutterUI on Windows.
// Lives at <bundle>\ModAVD-FlutterUI.exe and launches
// <bundle>\ui\flutter\modavd_fluent.exe while keeping DLLs and Flutter assets
// isolated inside ui\flutter\.
#include <windows.h>

#include <string>
#include <vector>

namespace {

std::wstring ExecutableDir() {
  std::vector<wchar_t> buf(MAX_PATH);
  for (;;) {
    const DWORD len = GetModuleFileNameW(
        nullptr, buf.data(), static_cast<DWORD>(buf.size()));
    if (len == 0) return {};
    if (len < buf.size() - 1) {
      std::wstring path(buf.data(), len);
      const size_t sep = path.find_last_of(L"\\/");
      return sep == std::wstring::npos ? std::wstring{} : path.substr(0, sep);
    }
    if (buf.size() >= 32768) return {};
    buf.resize(buf.size() * 2);
  }
}

bool FileExists(const std::wstring& path) {
  const DWORD attr = GetFileAttributesW(path.c_str());
  return attr != INVALID_FILE_ATTRIBUTES &&
         (attr & FILE_ATTRIBUTE_DIRECTORY) == 0;
}

// Returns the raw argument tail after argv[0] from GetCommandLineW(),
// preserving original quoting verbatim.
std::wstring RawArgumentTail() {
  const wchar_t* cmd = GetCommandLineW();
  if (!cmd) return {};
  const wchar_t* p = cmd;
  while (*p == L' ' || *p == L'\t') ++p;
  if (*p == L'"') {
    ++p;
    while (*p && *p != L'"') ++p;
    if (*p == L'"') ++p;
  } else {
    while (*p && *p != L' ' && *p != L'\t') ++p;
  }
  while (*p == L' ' || *p == L'\t') ++p;
  return std::wstring(p);
}

void ShowMissingError(const std::wstring& expected) {
  const std::wstring msg =
      L"ModAVD FlutterUI runner was not found:\n" + expected +
      L"\n\nPlease re-extract the complete ModAVD-FlutterUI package.";
  MessageBoxW(nullptr, msg.c_str(), L"ModAVD FlutterUI",
              MB_OK | MB_ICONERROR);
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE, _In_opt_ HINSTANCE, _In_ wchar_t*,
                      _In_ int) {
  const std::wstring base = ExecutableDir();
  if (base.empty()) return EXIT_FAILURE;

  std::wstring runner_dir = base + L"\\ui\\flutter";
  std::wstring runner = runner_dir + L"\\modavd_fluent.exe";
  if (!FileExists(runner)) {
    const std::wstring fallback = base + L"\\modavd_fluent.exe";
    if (FileExists(fallback)) {
      runner_dir = base;
      runner = fallback;
    } else {
      ShowMissingError(runner);
      return EXIT_FAILURE;
    }
  }

  std::wstring cmdline = L"\"" + runner + L"\"";
  const std::wstring tail = RawArgumentTail();
  if (!tail.empty()) {
    cmdline += L" ";
    cmdline += tail;
  }
  std::vector<wchar_t> mutable_cmd(cmdline.begin(), cmdline.end());
  mutable_cmd.push_back(L'\0');

  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};
  const BOOL ok = CreateProcessW(
      runner.c_str(), mutable_cmd.data(), nullptr, nullptr, FALSE, 0, nullptr,
      runner_dir.c_str(), &si, &pi);
  if (!ok) {
    ShowMissingError(runner);
    return EXIT_FAILURE;
  }
  CloseHandle(pi.hThread);
  CloseHandle(pi.hProcess);
  return EXIT_SUCCESS;
}
