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

  Map<String, Object?> toJson() => {
    'id': id,
    'prompt': prompt,
    'text': text,
    'audio': audio,
  };
}
