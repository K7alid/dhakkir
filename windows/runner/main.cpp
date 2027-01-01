#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>
#include <string>
#include <vector>

#include "flutter_window.h"
#include "utils.h"

namespace {

// "Dhakkir" in Arabic, spelled with escapes to be independent of the source
// encoding.
constexpr const wchar_t kTitle[] = L"\u0630\u064e\u0643\u0651\u0650\u0631";
constexpr const wchar_t kPopupTitle[] =
    L"\u0630\u064e\u0643\u0651\u0650\u0631 popup";

// Asks the instance already running to show its window.
void RaiseRunningInstance() {
  HWND window = ::FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW", kTitle);
  if (!window) {
    return;
  }
  DWORD process_id = 0;
  ::GetWindowThreadProcessId(window, &process_id);
  ::AllowSetForegroundWindow(process_id);
  ::PostMessageW(window, ::RegisterWindowMessageW(kShowMessageName), 0, 0);
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  std::vector<std::string> command_line_arguments = GetCommandLineArguments();
  const bool popup = !command_line_arguments.empty() &&
                     command_line_arguments.front() == "--popup";
  const bool hidden =
      std::find(command_line_arguments.begin(), command_line_arguments.end(),
                "--hidden") != command_line_arguments.end();

  // One instance of the app; popup processes are exempt. The mutex lives as
  // long as the process does.
  if (!popup) {
    ::CreateMutexW(nullptr, FALSE, L"dev.dhakkir.dhakkir.single");
    if (::GetLastError() == ERROR_ALREADY_EXISTS) {
      if (!hidden) {
        RaiseRunningInstance();
      }
      return EXIT_SUCCESS;
    }
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project, popup    ? WindowKind::kPopup
                                : hidden ? WindowKind::kHidden
                                         : WindowKind::kMain);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(popup ? 380 : 1080, popup ? 200 : 760);
  if (!window.Create(popup ? kPopupTitle : kTitle, origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  // Quitting from Dart leaves the window alive. Tear it down while it can still
  // tell that its Flutter controller is gone.
  window.Destroy();

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
