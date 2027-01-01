# ذَكِّر

[![build](https://github.com/K7alid/dhakkir/actions/workflows/build.yml/badge.svg)](https://github.com/K7alid/dhakkir/actions/workflows/build.yml)

تطبيق مفتوح المصدر لأندرويد وويندوز ولينكس. يقول لك ذكرًا قصيرًا بصوت مسموع ويُظهر بطاقة على الشاشة، على فترات منتظمة أو في أوقات تحددها، وهو يعمل في الخلفية. وفيه «حصن المسلم» كاملًا للقراءة والاستماع دون اتصال بالإنترنت.

[English](#english)

<p>
  <img src="docs/screenshots/home.png" width="24%" alt="الشاشة الرئيسية نهارًا">
  <img src="docs/screenshots/home_night.png" width="24%" alt="الشاشة الرئيسية ليلًا">
  <img src="docs/screenshots/reader.png" width="24%" alt="قراءة الأذكار مع العداد">
  <img src="docs/screenshots/reminders.png" width="24%" alt="إعدادات التذكير">
</p>

![نسخة سطح المكتب](docs/screenshots/desktop.png)

<p align="center"><img src="docs/screenshots/android_popup.png" width="32%" alt="بطاقة التذكير فوق الشاشة الرئيسية والتطبيق مغلق"></p>

## ماذا يفعل

- تذكير كل فترة (كل ١٥ دقيقة افتراضيًا) أو في أوقات ثابتة.
- اختيار الأذكار التي تسمعها، بترتيب عشوائي أو متتابع.
- ساعات هدوء (من ١١ مساءً إلى ٦ صباحًا افتراضيًا). تسري على التذكير المتكرر، لا على الأوقات الثابتة.
- إيقاف مؤقت لساعة من البطاقة أو من أيقونة النظام.
- التحكم في الصوت وحده، والبطاقة وحدها، ومدة ظهورها.
- قراءة «حصن المسلم» والاستماع إليه، مع المفضلة وتكبير الخط والوضع الليلي.

## العمل في الخلفية

**أندرويد:** التذكيرات يجدولها النظام، فلا يلزم أن يبقى التطبيق مفتوحًا. امنحه الأذونات التي يطلبها: الإشعارات، والمنبهات الدقيقة، والظهور فوق التطبيقات (للبطاقة)، واستثناءه من توفير البطارية. بعض الأجهزة تقتل التطبيقات في الخلفية رغم ذلك؛ راجع إعدادات البطارية في جهازك.

**ويندوز ولينكس:** إغلاق النافذة يخفي التطبيق في أيقونة النظام ولا ينهيه. للإنهاء اختر «خروج» من قائمة الأيقونة. يمكنه أن يبدأ مخفيًا مع تسجيل الدخول (بالخيار `--hidden`). وإن لم توجد أيقونة نظام تُصغَّر النافذة بدل إخفائها.

التذكير الذي يتأخر أكثر من عشر دقائق (لأن الجهاز كان نائمًا أو مطفأً) يُتجاوز ولا يتراكم.

## التثبيت من الإصدارات

نزّل ملف نظامك من [صفحة الإصدارات](https://github.com/K7alid/dhakkir/releases).

**أندرويد:** افتح ملف `apk` على الهاتف واسمح بالتثبيت من هذا المصدر.

**لينكس (Ubuntu / Debian):** نزّل ملف `deb` ثم `sudo apt install ./dhakkir_*.deb`.

**لينكس (x64، أي توزيعة):**

```bash
mkdir -p ~/.local/opt/dhakkir
tar -xzf dhakkir-linux-x64.tar.gz -C ~/.local/opt/dhakkir
~/.local/opt/dhakkir/dhakkir
```

لتشغيل الصوت يلزم أحد هذه الأوامر: `pw-play` أو `paplay` أو `gst-play-1.0` أو `ffplay`. وفي GNOME تحتاج أيقونة النظام إلى إضافة AppIndicator. إذا نقلت المجلد فافتح التطبيق مرة ليتحدث مسار التشغيل التلقائي.

**ويندوز:** الكود موجود لكن لم يُجرَّب بعد على جهاز حقيقي، فلا توجد نسخة جاهزة الآن. يمكن بناؤها من المصدر.

## التثبيت من المصدر

تحتاج إلى Flutter 3.35.7.

```bash
git clone https://github.com/K7alid/dhakkir.git
cd dhakkir
flutter pub get
```

لينكس (Ubuntu / Debian):

```bash
sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev
flutter build linux --release
./build/linux/x64/release/bundle/dhakkir
```

ويندوز (مع Visual Studio وحزمة «Desktop development with C++»):

```powershell
flutter build windows --release
.\build\windows\x64\runner\Release\dhakkir.exe
```

أندرويد (مع Android SDK وJDK 17):

```bash
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk
```

ملف `apk` موقَّع حاليًا بمفتاح التطوير (debug). قد يلزم حذف النسخة المثبتة قبل تثبيت نسخة بُنيت على جهاز آخر.

## خريطة المشروع

البنية Clean Architecture مقسّمة حسب الـ features مع Cubit، والقواعد كاملة في [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

| المسار | المحتوى |
|---|---|
| `lib/app` | تجميع التطبيق: الاعتماديات، والتنقل، ونافذة سطح المكتب وأيقونته |
| `lib/core` | المشترك بين كل الأجزاء: المظهر، والرسم، والصوت، والمكونات |
| `lib/features` | `reminders` و`adhkar` و`home` و`onboarding` و`settings`، وفي كل منها `domain` و`data` و`presentation` |
| `android`، `linux`، `windows` | الأكواد الأصلية لكل نظام |
| `assets` | النصوص والأصوات والخطوط |
| `tool` | بناء المحتوى وصور هذه الصفحة |
| `test` | الاختبارات، ومنها ما يمنع كسر قواعد البنية |
| `docs` | [البنية](docs/ARCHITECTURE.md)، [العقود](docs/CONTRACTS.md)، [التصميم](docs/DESIGN.md)، [المصادر](docs/SOURCES.md) |

## المساهمة

اقرأ [CONTRIBUTING.md](CONTRIBUTING.md).

## حدود معروفة

- ويندوز مؤجل: الكود موجود ولم يُجرَّب.
- موعد التذكير في أندرويد يتأثر بالأذونات وبسياسة البطارية لدى الشركة المصنعة.
- لا توجد نسخة لـ iOS أو macOS.
- واجهة التطبيق بالعربية.
- لا تسري ساعات الهدوء على الأوقات الثابتة.

## الترخيص

الشيفرة برخصة [GPL-3.0-or-later](LICENSE). نص «حصن المسلم» وتسجيلاته **غير مشمولين** بهذه الرخصة؛ التفاصيل في [NOTICE.md](NOTICE.md).

---

## English

Dhakkir is an open-source Flutter app for Android, Windows and Linux. It says short adhkar aloud and shows a card on screen, at intervals or at set times, while running in the background. It also includes the whole of Hisn al-Muslim to read and listen to offline. The interface is in Arabic.

**Background.** On Android the system schedules the reminders, so the app need not stay open; grant the notification, exact alarm, overlay and battery permissions it asks for. Some vendors still kill background apps. On Windows and Linux, closing the window hides the app in the tray; quit from the tray menu. It can start hidden at login.

**Install from [Releases](https://github.com/K7alid/dhakkir/releases).** Android: open the APK. Linux: extract the tarball and run `dhakkir`; sound needs `pw-play`, `paplay`, `gst-play-1.0` or `ffplay`, and GNOME needs the AppIndicator extension for the tray icon. On Debian and Ubuntu, install the `.deb`. Windows has no ready build yet.

**Build from source** with Flutter 3.35.7: `flutter pub get`, then `flutter build apk --release`, `flutter build linux --release` or `flutter build windows --release`. Linux needs `clang cmake ninja-build pkg-config libgtk-3-dev`.

**Known limits.** Windows is on hold: the code is there but untested. The APK is signed with the debug key. No iOS or macOS version.

**Licence.** Code: GPL-3.0-or-later. The Hisn al-Muslim text and recordings are not covered; see [NOTICE.md](NOTICE.md).
