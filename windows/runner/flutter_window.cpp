#include "flutter_window.h"

#include <dwmapi.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project,
                             WindowKind kind)
    : kind_(kind),
      show_message_(::RegisterWindowMessageW(kShowMessageName)),
      project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  // Before the view is attached: SetChildContent looks at the style.
  if (kind_ == WindowKind::kPopup) {
    HWND window = GetHandle();
    ::SetWindowLongPtr(window, GWL_STYLE, WS_POPUP);
    ::SetWindowLongPtr(window, GWL_EXSTYLE,
                       WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE);
    ::SetWindowPos(window, HWND_TOPMOST, 0, 0, 0, 0,
                   SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE |
                       SWP_FRAMECHANGED);
    // Rounded corners on Windows 11 (DWMWA_WINDOW_CORNER_PREFERENCE =
    // DWMWCP_ROUND); ignored by older versions.
    const int preference = 2;
    ::DwmSetWindowAttribute(window, 33, &preference, sizeof(preference));
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "dhakkir/window",
          &flutter::StandardMethodCodec::GetInstance());

  if (kind_ == WindowKind::kPopup) {
    channel_->SetMethodCallHandler([this](const auto& call, auto result) {
      if (call.method_name() == "showPopup") {
        ::ShowWindow(GetHandle(), SW_SHOWNOACTIVATE);
        result->Success();
      } else {
        result->NotImplemented();
      }
    });
  } else if (kind_ == WindowKind::kMain) {
    flutter_controller_->engine()->SetNextFrameCallback([&]() {
      this->Show();
    });
  }

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (kind_ == WindowKind::kPopup) {
    // Moving and resizing the card must not activate it, nor must a click.
    if (message == WM_WINDOWPOSCHANGING) {
      reinterpret_cast<WINDOWPOS*>(lparam)->flags |= SWP_NOACTIVATE;
    } else if (message == WM_MOUSEACTIVATE) {
      return MA_NOACTIVATE;
    }
  } else if (message == show_message_) {
    ::ShowWindow(hwnd, ::IsIconic(hwnd) ? SW_RESTORE : SW_SHOW);
    ::SetForegroundWindow(hwnd);
    if (channel_) {
      channel_->InvokeMethod("activate", nullptr);
    }
    return 0;
  }

  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
