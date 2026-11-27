import '../../../../core/utils/formatters.dart';

/// Saatlere Türkçe ek: "20:00'de başlıyor", "21:00'e kadar", "19:00'a kadar".
abstract final class TrTime {
  static String _lastWord(int n) {
    const ones = ['', 'bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi', 'sekiz', 'dokuz'];
    const tens = ['sıfır', 'on', 'yirmi', 'otuz', 'kırk', 'elli'];
    if (n == 0) return 'sıfır';
    if (n % 10 != 0) return ones[n % 10];
    return tens[n ~/ 10];
  }

  static (bool back, bool endsVowel, bool voiceless) _info(DateTime t) {
    final l = t.toLocal();
    final w = _lastWord(l.minute == 0 ? l.hour : l.minute);
    const vowels = 'aıoueiöü';
    final lastVowel = w.split('').lastWhere(vowels.contains);
    final last = w[w.length - 1];
    return ('aıou'.contains(lastVowel), vowels.contains(last), 'çfhkpsşt'.contains(last));
  }

  /// Yönelme: `21:00'e`, `20:00'ye`, `19:00'a`.
  static String dative(DateTime t) {
    final (back, vowel, _) = _info(t);
    return "${Fmt.time(t)}'${vowel ? 'y' : ''}${back ? 'a' : 'e'}";
  }

  /// Bulunma: `20:00'de`, `21:30'da`, `20:40'ta`.
  static String locative(DateTime t) {
    final (back, _, voiceless) = _info(t);
    return "${Fmt.time(t)}'${voiceless ? 't' : 'd'}${back ? 'a' : 'e'}";
  }

  /// "1 sa 25 dk", "19 dk".
  static String duration(Duration d) {
    final mins = d.inMinutes.clamp(0, 100000);
    final h = mins ~/ 60;
    final m = mins % 60;
    if (h == 0) return '${m < 1 ? 1 : m} dk';
    return m == 0 ? '$h sa' : '$h sa $m dk';
  }
}
