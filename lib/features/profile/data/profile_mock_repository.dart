import '../../../core/api/api_exception.dart';
import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import 'profile_repository.dart';

/// Bellekte sahte profil verisi. Adres listesi oturum boyunca değişir (ekle/düzenle/sil).
class MockProfileRepository implements ProfileRepository {
  MockProfileRepository({this.delay = const Duration(milliseconds: 400)});
  final Duration delay;

  final List<Address> _store = [
    const Address(
      id: '01MOCKADDRESS0000000000001',
      label: LabeledValue('home', 'Ev'),
      title: 'Ev',
      lat: 40.9925,
      lng: 28.7120,
      addressText: 'Denizköşkler Mah. Gümüş Sk. No: 7, Avcılar',
    ),
    const Address(
      id: '01MOCKADDRESS0000000000002',
      label: LabeledValue('work', 'İş'),
      title: 'İş',
      lat: 41.0040,
      lng: 28.7270,
      addressText: 'İAÜ Avcılar Kampüsü, Cihangir Mah. Firuzköy Blv.',
    ),
  ];
  int _seq = 3;

  Future<void> _wait() => Future<void>.delayed(delay);

  @override
  Future<List<Address>> addresses() async {
    await _wait();
    return List.unmodifiable(_store);
  }

  Address _build(String id, AddressInput i, {String? keepTitle}) => Address(
    id: id,
    label: LabeledValue(i.label, AddressLabels.name(i.label)),
    title: (i.title == null || i.title!.isEmpty) ? (keepTitle ?? AddressLabels.name(i.label)) : i.title!,
    lat: i.lat,
    lng: i.lng,
    addressText: i.addressText,
  );

  @override
  Future<Address> addAddress(AddressInput input) async {
    await _wait();
    if (input.label != AddressLabels.other && _store.any((a) => a.label.value == input.label)) {
      throw ApiException(
        message: '${AddressLabels.name(input.label)} adresin zaten kayıtlı. Düzenleyebilirsin.',
        code: 'address_exists',
        statusCode: 409,
      );
    }
    final a = _build('01MOCKADDRESS${(_seq++).toString().padLeft(13, '0')}', input);
    _store.add(a);
    return a;
  }

  @override
  Future<Address> updateAddress(String id, AddressInput input) async {
    await _wait();
    final i = _store.indexWhere((a) => a.id == id);
    if (i < 0) throw const ApiException(message: 'Aradığınız kayıt bulunamadı.', code: 'not_found', statusCode: 404);
    final a = _build(id, input, keepTitle: _store[i].title); // PATCH: gönderilmeyen başlık korunur
    _store[i] = a;
    return a;
  }

  @override
  Future<void> deleteAddress(String id) async {
    await _wait();
    _store.removeWhere((a) => a.id == id);
  }

  @override
  Future<Savings> savings() async {
    await _wait();
    return const Savings(
      month: SavingsTotals(savedAmount: 740, savedKg: 6, containers: 4, ordersCount: 7, totalSpent: 820),
      allTime: SavingsTotals(savedAmount: 2000, savedKg: 15.5, containers: 9, ordersCount: 18, totalSpent: 2310),
    );
  }

  @override
  Future<MyAnalytics> analytics(AnalyticsPeriod period) async {
    await _wait();
    final now = DateTime.now();
    String ym(int back) {
      final d = DateTime(now.year, now.month - back);
      return '${d.year}-${d.month.toString().padLeft(2, '0')}';
    }

    const amounts = [120.0, 210.0, 95.0, 380.0, 455.0, 740.0];
    final months = switch (period) {
      AnalyticsPeriod.month => 1,
      AnalyticsPeriod.threeMonths => 3,
      _ => 6,
    };
    final monthly = [
      for (var b = months - 1; b >= 0; b--)
        MonthlySaving(month: ym(b), savedAmount: amounts[5 - b], savedKg: amounts[5 - b] / 120),
    ];
    final saved = monthly.fold<double>(0, (s, m) => s + m.savedAmount);
    final orders = months == 1 ? 9 : months * 4;
    return MyAnalytics(
      period: LabeledValue(period.value, period.label),
      from: DateTime(now.year, now.month - months + 1),
      totals: SavingsTotals(
        savedAmount: saved,
        savedKg: months == 1 ? 6 : (saved / 120).roundToDouble(),
        containers: months == 1 ? 4 : months * 2,
        ordersCount: orders,
        totalSpent: months == 1 ? 1135 : saved * 1.4,
      ),
      monthly: monthly,
      topCategories: const [
        TopCategory(name: 'Pastane/tatlı', count: 4, percent: 45),
        TopCategory(name: 'Fırın/ekmek-poğaça', count: 3, percent: 33),
        TopCategory(name: 'Ev yemeği/lokanta', count: 2, percent: 22),
      ],
      topBusinesses: const [
        TopBusiness(business: MockData.lale, count: 4),
        TopBusiness(business: MockData.firuzkoy, count: 3),
        TopBusiness(business: MockData.haciUsta, count: 2),
      ],
    );
  }
}
