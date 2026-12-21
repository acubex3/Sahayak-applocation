import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/utils/city_label.dart';

void main() {
  test('cityFromAddress keeps only the city for the Live Work header', () {
    expect(
      cityFromAddress('12 MG Road, Indiranagar, Bengaluru, Karnataka, 560038'),
      'Bengaluru',
    );
  });
}
