import 'package:flutter/foundation.dart';

/// False while the desktop window is hidden in the tray. The app stops every
/// animation then, so that idling costs nothing.
class AppVisibility extends ValueNotifier<bool> {
  AppVisibility() : super(true);
}
