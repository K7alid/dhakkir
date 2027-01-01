/// Arabic formatting helpers shared by every screen.
String arDigits(Object value) => value
    .toString()
    .replaceAllMapped(RegExp('[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

/// `٩:٠٥ ص`
String arTime(int minutesFromMidnight) {
  final h = minutesFromMidnight ~/ 60 % 24, m = minutesFromMidnight % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '${arDigits('$h12:${m.toString().padLeft(2, '0')}')} ${h < 12 ? 'ص' : 'م'}';
}

/// Arabic number agreement: ١ دقيقة، دقيقتان، ٣ دقائق، ١١ دقيقة.
String arCount(int n,
    {required String one,
    required String two,
    required String few,
    required String many}) {
  if (n == 1) return one;
  if (n == 2) return two;
  final r = n % 100;
  return '${arDigits(n)} ${r >= 3 && r <= 10 ? few : many}';
}

String arMinutes(int n) => n % 60 == 0 && n > 0
    ? arCount(n ~/ 60,
        one: 'ساعة', two: 'ساعتين', few: 'ساعات', many: 'ساعة')
    : arCount(n,
        one: 'دقيقة', two: 'دقيقتين', few: 'دقائق', many: 'دقيقة');

/// Strips tashkeel and unifies letter variants, for search.
String arNormalize(String s) => s
    .replaceAll(RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه');
