import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/utils/formatters.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  test('para', () {
    expect(Fmt.money(500), '500 TL');
    expect(Fmt.money(1000), '1.000 TL');
    expect(Fmt.money(23.75), '23,75 TL');
  });

  test('uzaklık', () {
    expect(Fmt.distance(850), '850 m');
    expect(Fmt.distance(1200), '1,2 km');
    expect(Fmt.distance(null), '—');
  });

  test('saat aralığı ve geri sayım', () {
    final now = DateTime(2026, 11, 28, 18);
    expect(Fmt.pickupWindow(DateTime(2026, 11, 28, 20), DateTime(2026, 11, 28, 21), now: now), 'Bugün 20:00–21:00');
    expect(Fmt.countdown(45), '0:45');
  });
}
