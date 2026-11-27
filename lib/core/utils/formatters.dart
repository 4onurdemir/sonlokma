import 'package:intl/intl.dart';

/// Şartname biçimleri: `500 TL`, `23,75 TL`, `850 m`, `1,2 km`, `20:00–21:00`.
abstract final class Fmt {
  static final _int = NumberFormat.decimalPattern('tr_TR');
  static final _dec = NumberFormat('#,##0.00', 'tr_TR');
  static final _hm = DateFormat('HH:mm', 'tr_TR');
  static final _dayMonth = DateFormat('d MMMM', 'tr_TR');
  static final _dayMonthYear = DateFormat('d MMMM y', 'tr_TR');

  /// `500 TL`, `1.000 TL`, `23,75 TL`.
  static String money(num value) {
    final isWhole = value == value.roundToDouble();
    return '${isWhole ? _int.format(value.round()) : _dec.format(value)} TL';
  }

  /// `850 m`, `1,2 km`. `null` → `—` (konumsuz mod).
  static String distance(int? meters) {
    if (meters == null) return '—';
    if (meters < 1000) return '$meters m';
    final km = meters / 1000;
    return '${km.toStringAsFixed(km < 10 ? 1 : 0).replaceAll('.', ',')} km';
  }

  static String time(DateTime t) => _hm.format(t.toLocal());

  /// `20:00–21:00`.
  static String timeRange(DateTime start, DateTime end) => '${time(start)}–${time(end)}';

  /// `Bugün 20:00–21:00` / `Yarın …` / `28 Kasım …`.
  static String pickupWindow(DateTime start, DateTime end, {DateTime? now}) {
    final n = (now ?? DateTime.now()).toLocal();
    final s = start.toLocal();
    final today = DateTime(n.year, n.month, n.day);
    final day = DateTime(s.year, s.month, s.day);
    final diff = day.difference(today).inDays;
    final prefix = switch (diff) {
      0 => 'Bugün',
      1 => 'Yarın',
      -1 => 'Dün',
      _ => _dayMonth.format(s),
    };
    return '$prefix ${timeRange(start, end)}';
  }

  static String date(DateTime d) => _dayMonthYear.format(d.toLocal());

  /// `4,6`
  static String rating(num value) => value.toStringAsFixed(1).replaceAll('.', ',');

  /// `%50`
  static String percent(num value) => '%${value.round()}';

  /// `0:45` (geri sayım).
  static String countdown(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// `1,2 kg`
  static String kg(num value) =>
      '${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1).replaceAll('.', ',')} kg';
}
