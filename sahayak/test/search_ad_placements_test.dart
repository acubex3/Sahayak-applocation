import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/features/search/search_ad_placements.dart';

void main() {
  test('search ads are inserted only after complete groups with workers after',
      () {
    expect(searchResultAdInsertions(1), isEmpty);
    expect(searchResultAdInsertions(3), isEmpty);
    expect(searchResultAdInsertions(4), [3]);
    expect(searchResultAdInsertions(6), [3]);
    expect(searchResultAdInsertions(7), [3, 6]);
    expect(searchResultAdInsertions(9), [3, 6]);
    expect(searchResultAdInsertions(10), [3, 6, 9]);
  });
}
