# المساهمة في ذَكِّر

المساهمات مرحب بها. افتح issue قبل أي تغيير كبير.

## قبل إرسال طلب الدمج

```bash
flutter pub get
flutter analyze
flutter test
```

يجب أن ينجح الأمران `analyze` و`test`.

## نصوص الأذكار

- **لا يُعدَّل نص ذكر باليد أبدًا.** التعديل يكون عن طريق `tool/build_content.py` فقط، مع ذكر المصدر.
- إن وجدت خطأ فافتح issue واذكر الموضع والنص الصحيح ومصدره.
- لا تضف صوتًا أو نصًا دون مصدر ورخصة معروفين، وسجّله في `docs/SOURCES.md`.

## الجدولة

`ReminderConfig.nextFire` هو المرجع، و`Schedule.kt` في أندرويد يطابقه. أي تغيير في أحدهما يلزم تغيير الآخر، مع تحديث الحالات المشتركة في `test/fixtures/schedule_vectors.json` التي يختبرها الطرفان.

## عام

- الحدود بين الواجهة وكود الأنظمة في [docs/CONTRACTS.md](docs/CONTRACTS.md)، وقواعد التصميم في [docs/DESIGN.md](docs/DESIGN.md).
- لا ترفع ملفات البناء أو مفاتيح التوقيع أو ملفات `.env`.
- مساهمتك تُنشر برخصة GPL-3.0-or-later.

## English

Open an issue before large changes. `flutter analyze` and `flutter test` must pass. Never edit dhikr text by hand: change it only through `tool/build_content.py`, with a cited source. Keep `ReminderConfig.nextFire` and `Schedule.kt` in step through `test/fixtures/schedule_vectors.json`. Do not commit build output, signing keys or `.env` files. Contributions are licensed GPL-3.0-or-later.
