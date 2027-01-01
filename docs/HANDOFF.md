# تسليم العمل

كُتب للمرة الأولى ٣:٥٥ ص، ١ يناير ٢٠٢٧. آخر تحديث في نهاية الملف.

## المطلوب من صاحب المشروع
1. تطبيق إسلامي لأندرويد وويندوز ولينكس، أول أجزائه مذكّر الأذكار: صوت وكارت منبثق كل فترة أو في أوقات محددة، في الخلفية، من أول فتح ومع تشغيل الجهاز.
2. مقاطع التذكير تقول الذكر فقط، بلا «مائة مرة» ولا «عشر مرات». التسجيلات الكاملة تبقى داخل القراءة.
3. مقطع مباشر «صلِّ على النبي» أو «صلِّ على محمد».
4. واجهة استثنائية.
5. Clean Architecture بالـ features، وCubit، ومكونات مشتركة على مستوى التطبيق وعلى مستوى الشاشة، وSOLID. انظر `docs/ARCHITECTURE.md`.
6. مستودع عام مفتوح المصدر على GitHub.

## القرارات
- المستودع https://github.com/K7alid/dhakkir **خاص مؤقتًا**. يُحوَّل عامًا بعد نجاح البناء والتجربة: `gh repo edit K7alid/dhakkir --visibility public --accept-visibility-change-consequences`
- الترخيص GPL-3.0 لأن مقاطع التذكير القصيرة من مشروع rn0x/altaqwaa-android وهو GPL-3.0.
- هوية الـ commits عنوان noreply حتى لا يظهر البريد الشخصي.
- لا توجد رخصة صريحة لنصوص وتسجيلات حصن المسلم (hisnmuslim.com). مذكور في `NOTICE.md`.

## نقل الكود إلى البنية الجديدة
جاهز ويجتاز `flutter analyze`: طبقات domain وdata وcubit في `lib/features/{reminders,adhkar,settings}` و`AudioCubit` و`AppVisibility`.
الباقي:
1. `lib/app/dependencies.dart`: ينشئ المستودعات والمحرك والـ cubits حسب المنصة، ثم `MultiBlocProvider`. استدعِ `RemindersCubit.start()` و`LibraryCubit.load()` قبل `runApp`.
2. انقل `lib/core/models/reminder_config.dart` و`services/reminder_engine.dart` وفئة `Reminder` إلى `features/reminders/domain`، وباقي `models/adhkar.dart` إلى `features/adhkar/domain`، و`services/audio_service.dart` إلى `core/audio`.
3. انقل `lib/platform/*/..._engine.dart` والـ popup إلى `features/reminders/data/engine/{android,desktop}`، وملفات الصوت إلى `core/audio`، و`desktop_host` و`tray` و`autostart` إلى `app/desktop`.
4. انقل `lib/ui/*` إلى شاشات الـ features، وبدّل `AppScope` (نحو ٦٠ موضعًا) بـ `context.watch/read` للـ cubits، ثم احذف `core/app_controller.dart` و`core/data/adhkar_repository.dart`.
5. أضف `test/architecture_test.dart` يفحص الـ imports ويمنع كسر القواعد.
