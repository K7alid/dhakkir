# Contracts

Dart interfaces live in `lib/features/reminders/domain` and `lib/core/audio`. They are the boundary between the app and platform code.

## Scheduling rules
`ReminderConfig.nextFire(from)` is the reference. Kotlin mirrors it; both run `test/fixtures/schedule_vectors.json`.
- Interval: `from + interval`; if that lands in quiet hours `[start, end)`, the moment they end.
- Fixed times: next listed time strictly after `from`. Quiet hours do not apply.
- After firing, the next one is computed from the moment of firing. Changing settings reschedules from now.
- Pause: nothing fires until `pausedUntil`; the next one is `nextFire(pausedUntil)`.
- A reminder more than 10 minutes late (device asleep or off) is skipped, never replayed in a burst.
  Android allows 11, because its backup alarm may itself come 10 minutes late.
- Random order never repeats the previous reminder when more than one is selected. Sequential follows catalogue order.

## Android channels
`dhakkir/reminders`, Dart to native: `apply({config: json, catalogue: json})`, `getStatus()`, `fireNow({id?})`,
`pauseUntil({ms?})`, `requestPermission({name})`, `takeLaunchReminder()`.
Native to Dart: `statusChanged(status)`, `openReminder({id})`.
Status: `{nextFireMs?, pausedUntilMs?, permissions: {name: bool}}`, names from `EnginePermission`.

`dhakkir/audio`, Dart to native: `play({asset, volume})`, `stop()`. Native to Dart: `finished({asset})`.

## Desktop popup process
The app relaunches its own executable as `--popup <base64url(json)>` with `{prompt, text, seconds, dark}`.
Audio plays in the parent. The child reports the outcome by exit code:
0 timed out, 10 dismissed, 11 open the app, 12 pause for an hour.
