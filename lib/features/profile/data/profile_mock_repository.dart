import '../../../core/models/domain.dart';
import 'profile_repository.dart';

class MockProfileRepository implements ProfileRepository {
  @override
  Future<List<Address>> addresses() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return const [
      Address(
        id: '01MOCKADDRESS0000000000001',
        label: LabeledValue('home', 'Ev'),
        title: 'Ev',
        lat: 40.9925,
        lng: 28.7120,
        addressText: 'Denizköşkler Mah., Avcılar/İstanbul',
      ),
      Address(
        id: '01MOCKADDRESS0000000000002',
        label: LabeledValue('work', 'İş'),
        title: 'Okul',
        lat: 41.0040,
        lng: 28.7270,
        addressText: 'İAÜ Avcılar Kampüsü',
      ),
    ];
  }
}
