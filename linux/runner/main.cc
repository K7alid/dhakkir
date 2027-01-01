#include <cstring>

#include "my_application.h"

int main(int argc, char** argv) {
  gboolean popup = argc > 1 && std::strcmp(argv[1], "--popup") == 0;
  if (popup) {
    // A Wayland client cannot place itself, stay on top or refuse focus; an
    // XWayland one can. Only the popup process needs that.
    gdk_set_allowed_backends("x11,*");
  }
  g_autoptr(MyApplication) app = my_application_new(popup);
  return g_application_run(G_APPLICATION(app), argc, argv);
}
