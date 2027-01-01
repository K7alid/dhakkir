import 'package:flutter/material.dart';

import '../core/app_controller.dart';

class DhakkirApp extends StatelessWidget {
  const DhakkirApp({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    return MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: ListView(children: [
            TextButton(
                onPressed: c.finishOnboarding, child: const Text('start')),
            TextButton(
                onPressed: () => c.engine.fireNow(), child: const Text('fire')),
            for (final r in c.repo.reminders)
              ListTile(title: Text(r.text), onTap: () => c.audio.play(r.audio)),
          ]),
        ),
      ),
    );
  }
}
