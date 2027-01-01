import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:tray_manager/tray_manager.dart' as tm;
import 'package:xdg_status_notifier_item/xdg_status_notifier_item.dart';

/// What the tray menu can do.
class TrayActions {
  const TrayActions({
    required this.open,
    required this.remindNow,
    required this.togglePause,
    required this.quit,
  });

  final void Function() open;
  final void Function() remindNow;
  final void Function() togglePause;
  final void Function() quit;
}

const _openLabel = 'افتح ذَكِّر';
const _nowLabel = 'ذكّرني الآن';
const _quitLabel = 'خروج';
String _pauseLabel(bool paused) => paused ? 'استئناف' : 'ساعة هدوء';

String _asset(String relative) => [
  File(Platform.resolvedExecutable).parent.path,
  'data',
  ...relative.split('/'),
].join(Platform.pathSeparator);

abstract class Tray {
  factory Tray(TrayActions actions) =>
      Platform.isLinux ? _LinuxTray(actions) : _WindowsTray(actions);

  Future<void> start();

  /// Whether the icon is really on screen right now, i.e. whether a hidden
  /// window could still be reached.
  Future<bool> get available;

  Future<void> setPaused(bool paused);
  Future<void> dispose();
}

const _watcher = 'org.kde.StatusNotifierWatcher';

class _LinuxTray implements Tray {
  _LinuxTray(this.actions);

  final TrayActions actions;
  DBusClient? _bus;
  StatusNotifierItemClient? _item;
  StreamSubscription<DBusNameOwnerChangedEvent>? _owners;
  bool _registered = false;
  bool _paused = false;

  DBusMenuItem _menu() {
    Future<void> Function() run(void Function() action) =>
        () async => action();
    return DBusMenuItem(
      children: [
        DBusMenuItem(label: _openLabel, onClicked: run(actions.open)),
        DBusMenuItem(label: _nowLabel, onClicked: run(actions.remindNow)),
        DBusMenuItem(
          label: _pauseLabel(_paused),
          onClicked: run(actions.togglePause),
        ),
        DBusMenuItem.separator(),
        DBusMenuItem(label: _quitLabel, onClicked: run(actions.quit)),
      ],
    );
  }

  @override
  Future<void> start() async {
    final bus = _bus = DBusClient.session();
    final item = _item = StatusNotifierItemClient(
      bus: bus,
      id: 'dev.dhakkir.dhakkir',
      title: 'ذَكِّر',
      iconName: _asset('flutter_assets/assets/icon/tray.png'),
      menu: _menu(),
      onActivate: (x, y) async => actions.open(),
    );
    // The host goes away and comes back, e.g. around the GNOME lock screen.
    _owners = bus.nameOwnerChanged.listen((e) {
      if (e.name != _watcher) return;
      _registered = false;
      if (e.newOwner != null) unawaited(_register());
    });
    try {
      await item.connect();
      _registered = true;
    } catch (_) {
      // No watcher yet; the listener above registers when it appears.
    }
  }

  Future<void> _register() async {
    try {
      await _bus!.callMethod(
        destination: _watcher,
        path: DBusObjectPath('/StatusNotifierWatcher'),
        interface: _watcher,
        name: 'RegisterStatusNotifierItem',
        values: [DBusString('org.kde.StatusNotifierItem-$pid-1')],
        replySignature: DBusSignature.empty,
      );
      _registered = true;
    } catch (_) {}
  }

  @override
  Future<bool> get available async {
    if (!_registered) return false;
    try {
      final reply = await _bus!.callMethod(
        destination: _watcher,
        path: DBusObjectPath('/StatusNotifierWatcher'),
        interface: 'org.freedesktop.DBus.Properties',
        name: 'Get',
        values: [
          const DBusString(_watcher),
          const DBusString('IsStatusNotifierHostRegistered'),
        ],
        replySignature: DBusSignature('v'),
      );
      return reply.values.first.asVariant().asBoolean();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> setPaused(bool paused) async {
    if (paused == _paused) return;
    _paused = paused;
    try {
      await _item?.updateMenu(_menu());
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    await _owners?.cancel();
    await _bus?.close();
    _registered = false;
  }
}

class _WindowsTray with tm.TrayListener implements Tray {
  _WindowsTray(this.actions);

  final TrayActions actions;
  bool _ready = false;
  bool _paused = false;

  @override
  Future<void> start() async {
    try {
      tm.trayManager.addListener(this);
      // The runner's icon, installed next to the assets by CMake.
      await tm.trayManager.setIcon(_asset('app_icon.ico'));
      await tm.trayManager.setToolTip('ذَكِّر');
      await _setMenu();
      _ready = true;
    } catch (_) {}
  }

  Future<void> _setMenu() => tm.trayManager.setContextMenu(
    tm.Menu(
      items: [
        tm.MenuItem(label: _openLabel, onClick: (_) => actions.open()),
        tm.MenuItem(label: _nowLabel, onClick: (_) => actions.remindNow()),
        tm.MenuItem(
          label: _pauseLabel(_paused),
          onClick: (_) => actions.togglePause(),
        ),
        tm.MenuItem.separator(),
        tm.MenuItem(label: _quitLabel, onClick: (_) => actions.quit()),
      ],
    ),
  );

  @override
  void onTrayIconMouseDown() => actions.open();

  @override
  void onTrayIconRightMouseDown() => tm.trayManager.popUpContextMenu();

  @override
  Future<bool> get available async => _ready;

  @override
  Future<void> setPaused(bool paused) async {
    if (paused == _paused) return;
    _paused = paused;
    if (_ready) await _setMenu();
  }

  @override
  Future<void> dispose() async {
    if (_ready) await tm.trayManager.destroy();
    _ready = false;
  }
}
