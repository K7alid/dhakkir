#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>

#include "win32_window.h"

// Posted by a second launch to bring the running instance forward.
constexpr const wchar_t kShowMessageName[] = L"dev.dhakkir.dhakkir.show";

enum class WindowKind {
  kMain,
  // The main window of a --hidden launch: lives in the tray until asked for.
  kHidden,
  // The reminder card: frameless, on top, never takes the focus.
  kPopup,
};

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  FlutterWindow(const flutter::DartProject& project, WindowKind kind);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  WindowKind kind_;

  UINT show_message_;

  // "dhakkir/window", shared with Dart.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;

  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
