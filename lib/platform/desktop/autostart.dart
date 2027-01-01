import 'dart:io';

/// Start at login, always hidden in the tray.
Future<void> setLaunchAtStartup(bool enabled) async {
  try {
    if (Platform.isLinux) {
      await _linux(enabled);
    } else if (Platform.isWindows) {
      await _windows(enabled);
    }
  } on IOException catch (_) {
    // Not being able to write the entry must never stop the app.
  }
}

/// Contents of the XDG autostart entry for [executable].
String autostartEntry(String executable) {
  // Quoting per the Desktop Entry Specification, then string escaping.
  final quoted = executable
      .replaceAllMapped(RegExp(r'["`$\\]'), (m) => '\\${m[0]}')
      .replaceAll(r'\', r'\\')
      .replaceAll('%', '%%');
  return '[Desktop Entry]\n'
      'Type=Application\n'
      'Name=ذَكِّر\n'
      'Exec="$quoted" --hidden\n'
      'Terminal=false\n'
      'X-GNOME-Autostart-enabled=true\n';
}

Future<void> _linux(bool enabled) async {
  final env = Platform.environment;
  final xdg = env['XDG_CONFIG_HOME'];
  final base = xdg != null && xdg.isNotEmpty ? xdg : '${env['HOME']}/.config';
  final file = File('$base/autostart/dev.dhakkir.dhakkir.desktop');
  if (!enabled) {
    if (await file.exists()) await file.delete();
    return;
  }
  final entry = autostartEntry(Platform.resolvedExecutable);
  if (await file.exists() && await file.readAsString() == entry) return;
  await file.parent.create(recursive: true);
  await file.writeAsString(entry);
}

Future<void> _windows(bool enabled) async {
  const key = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
  await Process.run(
    'reg.exe',
    enabled
        ? [
            'add',
            key,
            '/v',
            'Dhakkir',
            '/t',
            'REG_SZ',
            '/d',
            '"${Platform.resolvedExecutable}" --hidden',
            '/f',
          ]
        : ['delete', key, '/v', 'Dhakkir', '/f'],
  );
}
