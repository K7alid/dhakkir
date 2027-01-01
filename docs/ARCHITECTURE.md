# Architecture

Feature-first clean architecture with Cubit. The app will grow (prayer times, Quran, qibla...), so each part is a
folder that can be added without touching the others.

```
lib/
  main.dart            entry point: picks the platform services, runs the app
  app/                 dependencies.dart (composition root), app.dart, shell.dart, desktop/ (window, tray, login)
  core/                used by every feature, knows none of them
    art/               the arch, the sky, the icons
    audio/             AudioService, one player per platform, AudioCubit
    settings/          appearance and text size, used on every screen
    storage/ lifecycle/ theme/ utils/
    widgets/           components shared by the whole app
  features/<name>/
    domain/            entities, repository interfaces, rules. Pure Dart (flutter/foundation at most)
    data/              implementations: assets, preferences, platform engines
    presentation/
      cubit/           state, and what the user can do
      screens/
      widgets/         components shared inside this feature only
```

Base features stand alone: `adhkar`, `reminders`. Composing features put them together: `home`, `onboarding`, `settings`.

## Rules
`test/architecture_test.dart` fails when one of the first four is broken.

1. Dependencies point inward: presentation -> domain <- data. Domain imports neither.
2. `core` never imports a feature or `app`. Features never import `app`.
3. Presentation and data do not know each other. Only `app/dependencies.dart` and `main.dart` name concrete classes.
4. A base feature never imports another feature. A composing feature may use a base feature's domain and presentation.
5. A widget used by two features moves to `core/widgets`; by two screens of one feature, to that feature's `widgets`.
6. Add a use-case class only when there is a rule to hold (`SearchIndex`, `journeyStart`), not to forward a call.

## Adding a feature
Create `features/<name>` with the three layers, register its repository and cubit in `app/dependencies.dart`,
add its screen to `app/shell.dart`, and, if it stands alone, its name to `base` in the architecture test.
