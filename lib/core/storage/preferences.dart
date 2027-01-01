import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens the settings file. Desktops keep it as JSON, which a power cut in the
/// middle of a write can leave unreadable; starting over with the defaults
/// beats an app that never opens again. The broken file is kept beside it.
Future<SharedPreferences> openPreferences() async {
  try {
    return await SharedPreferences.getInstance();
  } on FormatException {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/shared_preferences.json');
    await file.rename('${file.path}.broken');
    return SharedPreferences.getInstance();
  }
}
