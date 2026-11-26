import 'package:flutter_test/flutter_test.dart';
import 'package:meal_explorer/services/area_mapper.dart';

void main() {
  const areas = ['American', 'British', 'Malaysian', 'Thai', 'Unknown'];

  test('negara yang areanya ada -> cocok langsung', () {
    final r = AreaMapper.resolve(
        countryCode: 'US', countryName: 'United States', availableAreas: areas);
    expect(r.area, 'American');
    expect(r.exact, isTrue);
  });

  test('Indonesia tanpa area Indonesian -> negara terdekat', () {
    final r = AreaMapper.resolve(
        countryCode: 'ID', countryName: 'Indonesia', availableAreas: areas);
    expect(r.area, 'Malaysian');
    expect(r.exact, isFalse);
  });

  test('Indonesia dengan area Indonesian -> cocok langsung (tidak peka huruf besar)',
      () {
    final r = AreaMapper.resolve(
        countryCode: 'id',
        countryName: 'Indonesia',
        availableAreas: ['indonesian', 'Thai']);
    expect(r.area, 'indonesian');
    expect(r.exact, isTrue);
  });

  test('negara tak dikenal -> area pertama selain Unknown', () {
    final r = AreaMapper.resolve(
        countryCode: 'BR',
        countryName: 'Brazil',
        availableAreas: ['Unknown', 'British']);
    expect(r.area, 'British');
    expect(r.exact, isFalse);
  });
}
