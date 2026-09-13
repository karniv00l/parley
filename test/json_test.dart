import 'package:flutter_test/flutter_test.dart';
import 'package:parley/core/json.dart';

void main() {
  test('asInt reads ints, nums, and numeric strings', () {
    expect(asInt(4), 4);
    expect(asInt(4.8), 4);
    expect(asInt('12'), 12);
    expect(asInt(null), 0);
    expect(asInt('nope', 3), 3);
  });

  test('asBool accepts common truthy wire values', () {
    expect(asBool(true), isTrue);
    expect(asBool('true'), isTrue);
    expect(asBool(1), isTrue);
    expect(asBool('1'), isTrue);
    expect(asBool(false), isFalse);
    expect(asBool('false'), isFalse);
    expect(asBool(null), isFalse);
  });

  test('asStringMap copies maps and falls back to empty', () {
    expect(asStringMap({'a': 1}), {'a': 1});
    expect(asStringMap(<dynamic, dynamic>{'a': 1}), {'a': 1});
    expect(asStringMap(null), isEmpty);
    expect(asStringMap('x'), isEmpty);
  });
}
