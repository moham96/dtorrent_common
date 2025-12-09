import 'dart:typed_data';

import 'package:dtorrent_common/dtorrent_common.dart';
import 'package:test/test.dart';

void main() {
  group('randomBytes', () {
    test('returns correct length (typedList=false)', () {
      var bytes = randomBytes(10);
      expect(bytes.length, 10);
      expect(bytes, isA<List<int>>());
    });
    test('returns correct length (typedList=true)', () {
      var bytes = randomBytes(10, true);
      expect(bytes.length, 10);
      expect(bytes, isA<Uint8List>());
    });
    test('returns empty for zero length', () {
      expect(randomBytes(0), isEmpty);
      expect(randomBytes(0, true), isEmpty);
    });
    test('values are in 0-255', () {
      var bytes = randomBytes(100);
      expect(bytes.every((b) => b >= 0 && b <= 255), isTrue);
    });
    test('throws ArgumentError for negative count', () {
      expect(
        () => randomBytes(-1),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => randomBytes(-10, true),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('randomInt', () {
    test('returns value in range', () {
      for (var i = 1; i < 100; i++) {
        var value = randomInt(i);
        expect(value, inInclusiveRange(0, i - 1));
      }
    });
    test('throws for max=0', () {
      expect(() => randomInt(0), throwsA(isA<RangeError>()));
    });
    test('throws for negative max', () {
      expect(() => randomInt(-1), throwsA(isA<RangeError>()));
      expect(() => randomInt(-100), throwsA(isA<RangeError>()));
    });
  });

  group('transformBufferToHexString', () {
    test('empty buffer returns empty string', () {
      expect(transformBufferToHexString([]), '');
    });
    test('single byte', () {
      expect(transformBufferToHexString([15]), '0f');
      expect(transformBufferToHexString([255]), 'ff');
      expect(transformBufferToHexString([0]), '00');
      expect(transformBufferToHexString([16]), '10');
    });
    test('multiple bytes', () {
      expect(transformBufferToHexString([1, 2, 3, 255]), '010203ff');
      expect(transformBufferToHexString([0, 15, 255]), '000fff');
    });
    test('large buffer', () {
      final buffer = List.generate(256, (i) => i);
      final hex = transformBufferToHexString(buffer);
      expect(hex.length, equals(512)); // 256 bytes * 2 hex chars
      expect(hex.substring(0, 4), equals('0001'));
      expect(hex.substring(510, 512), equals('ff'));
    });
    test('works with Uint8List', () {
      final buffer = Uint8List.fromList([1, 2, 3]);
      expect(transformBufferToHexString(buffer), '010203');
    });
  });
}
