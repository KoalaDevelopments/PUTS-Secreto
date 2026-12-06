#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <shobjidl.h>

#include <cstdlib>
#include <cwchar>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // The Velopack installer and Update.exe run the app with
  // --veloapp-install|updated|obsolete|uninstall <version> and wait for it to
  // exit. The app has nothing to do on these, so it exits before opening a
  // window (see lib/core/updates/velopack.dart).
  if (__argc >= 2 && ::wcsncmp(__wargv[1], L"--veloapp-", 10) == 0) {
    return EXIT_SUCCESS;
  }

  // The id Velopack gives the Start menu and desktop shortcuts ("velopack."
  // + --packId in .github/workflows/windows.yml), so the running window and a
  // pinned shortcut share one taskbar button.
  ::SetCurrentProcessExplicitAppUserModelID(L"velopack.PutsSecreto");

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"puts_secreto", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
