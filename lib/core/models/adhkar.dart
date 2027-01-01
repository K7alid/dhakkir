/// One short, spoken reminder. [text] is exactly what the clip says.
class Reminder {
  const Reminder({
    required this.id,
    required this.prompt,
    required this.text,
    required this.audio,
  });

  final String id;

  /// Short nudge shown above the dhikr, e.g. «صلِّ على النبي ﷺ».
  final String prompt;
  final String text;

  /// Flutter asset key, e.g. `assets/audio/reminders/salawat.mp3`.
  final String audio;

  factory Reminder.fromJson(Map<String, Object?> j) => Reminder(
        id: j['id'] as String,
        prompt: j['prompt'] as String,
        text: j['text'] as String,
        audio: j['audio'] as String,
      );

  Map<String, Object?> toJson() =>
      {'id': id, 'prompt': prompt, 'text': text, 'audio': audio};
}

class Dhikr {
  const Dhikr({
    required this.id,
    required this.text,
    required this.count,
    required this.audio,
    this.note,
  });

  final int id;
  final String text;

  /// How many times it is said; at least 1.
  final int count;

  /// Flutter asset key, or null when there is no recording.
  final String? audio;
  final String? note;

  factory Dhikr.fromJson(Map<String, Object?> j) => Dhikr(
        id: j['id'] as int,
        text: j['text'] as String,
        count: j['count'] as int? ?? 1,
        audio: j['audio'] as String?,
        note: j['note'] as String?,
      );
}

class AdhkarCategory {
  const AdhkarCategory({
    required this.id,
    required this.title,
    required this.group,
    required this.items,
  });

  final int id;
  final String title;

  /// Id of the [AdhkarGroup] it is shelved under.
  final String group;
  final List<Dhikr> items;

  factory AdhkarCategory.fromJson(Map<String, Object?> j) => AdhkarCategory(
        id: j['id'] as int,
        title: j['title'] as String,
        group: j['group'] as String,
        items: [
          for (final i in j['items'] as List)
            Dhikr.fromJson((i as Map).cast<String, Object?>()),
        ],
      );
}

class AdhkarGroup {
  const AdhkarGroup({required this.id, required this.title});

  final String id;
  final String title;

  factory AdhkarGroup.fromJson(Map<String, Object?> j) =>
      AdhkarGroup(id: j['id'] as String, title: j['title'] as String);
}
