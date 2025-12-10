import 'dart:io';
import 'dart:typed_data';

import 'package:dtorrent_common/dtorrent_common.dart';
import 'package:test/test.dart';

void main() {
  group('Compact Address Test ', () {
    test('IPv4 create/clone', () {
      var bytes = randomBytes(8);
      var c = CompactAddress.parseIPv4Address(bytes, 2);
      if (c != null) {
        expect(c, isNotNull);
        var a = c.address;

        for (var i = 0; i < a.rawAddress.length; i++) {
          assert(bytes[i + 2] == a.rawAddress[i]);
        }

        print(c.toString());
        var b = c.toBytes();
        var b1 = c.toBytes(false);
        for (var i = 0; i < b.length; i++) {
          assert(bytes[i + 2] == b[i] && b1[i] == b[i]);
        }

        var c1 = c.clone();
        assert(c1 == c);
        assert(c1.toString() == c.toString());

        bytes = randomBytes(17, true);
        var l = CompactAddress.parseIPv4Addresses(bytes, 3, 15);
        assert(l.length == 2);
        var bb = CompactAddress.multipleAddressBytes(l);
        for (var i = 0; i < bb.length; i++) {
          assert(bb[i] == bytes[i + 3]);
        }

        print(bb);
      }
    });

    test('CompactAddress throws ArgumentError for invalid port', () {
      final address = InternetAddress('127.0.0.1');
      expect(
        () => CompactAddress(address, -1),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => CompactAddress(address, 65536),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('CompactAddress toBytes with growable and non-growable', () {
      final addr = CompactAddress(InternetAddress('192.168.1.1'), 6881);
      final growable = addr.toBytes(true);
      final nonGrowable = addr.toBytes(false);

      expect(growable, isA<List<int>>());
      expect(nonGrowable, isA<Uint8List>());
      expect(growable.length, equals(6));
      expect(nonGrowable.length, equals(6));
      expect(growable, equals(nonGrowable));
    });

    test('CompactAddress addressString getter', () {
      final addr = CompactAddress(InternetAddress('10.0.0.1'), 8080);
      expect(addr.addressString, equals('10.0.0.1'));
    });

    test('CompactAddress toContactEncodingString caches result', () {
      final addr = CompactAddress(InternetAddress('127.0.0.1'), 6881);
      final str1 = addr.toContactEncodingString();
      final str2 = addr.toContactEncodingString();
      expect(str1, equals(str2));
      expect(identical(str1, str2), isTrue);
    });

    test('multipleAddressBytes with empty list', () {
      expect(CompactAddress.multipleAddressBytes([]), isEmpty);
    });

    test('multipleAddressBytes with mixed IPv4 addresses', () {
      final addresses = [
        CompactAddress(InternetAddress('192.168.1.1'), 6881),
        CompactAddress(InternetAddress('192.168.1.2'), 6882),
        CompactAddress(InternetAddress('192.168.1.3'), 6883),
      ];
      final bytes = CompactAddress.multipleAddressBytes(addresses, false);
      expect(bytes.length, equals(18)); // 3 addresses * 6 bytes each

      final parsed = CompactAddress.parseIPv4Addresses(bytes);
      expect(parsed.length, equals(3));
      expect(parsed[0], equals(addresses[0]));
      expect(parsed[1], equals(addresses[1]));
      expect(parsed[2], equals(addresses[2]));
    });

    test('multipleAddressBytes with IPv6 addresses', () {
      final addresses = [
        CompactAddress(InternetAddress('2001:db8::1'), 6881),
        CompactAddress(InternetAddress('2001:db8::2'), 6882),
      ];
      final bytes = CompactAddress.multipleAddressBytes(addresses, true);
      expect(bytes.length, equals(36)); // 2 addresses * 18 bytes each

      final bytesNonGrowable =
          CompactAddress.multipleAddressBytes(addresses, false);
      expect(bytesNonGrowable.length, equals(36));
      expect(bytesNonGrowable, isA<Uint8List>());
    });

    test('parseIPv4Address with exact 6 bytes', () {
      final addr = CompactAddress(InternetAddress('192.168.1.1'), 6881);
      final bytes = addr.toBytes(false);
      final parsed = CompactAddress.parseIPv4Address(bytes);
      expect(parsed, isNotNull);
      expect(parsed!.address.address, equals('192.168.1.1'));
      expect(parsed.port, equals(6881));
    });

    test('parseIPv4Address with offset', () {
      final addr = CompactAddress(InternetAddress('10.0.0.1'), 8080);
      final addrBytes = addr.toBytes(false);
      final buffer = [0, 0, ...addrBytes, 0, 0];
      final parsed = CompactAddress.parseIPv4Address(buffer, 2);
      expect(parsed, isNotNull);
      expect(parsed!.address.address, equals('10.0.0.1'));
      expect(parsed.port, equals(8080));
    });

    test('parseIPv4Addresses with partial address at end', () {
      final addr1 = CompactAddress(InternetAddress('192.168.1.1'), 6881);
      final addr2 = CompactAddress(InternetAddress('192.168.1.2'), 6882);
      final bytes = <int>[];
      bytes.addAll(addr1.toBytes(false));
      bytes.addAll(addr2.toBytes(false));
      bytes.addAll([1, 2, 3]); // Partial address

      final parsed = CompactAddress.parseIPv4Addresses(bytes);
      expect(parsed.length, equals(2));
    });

    test('parseIPv4Addresses with end parameter', () {
      final addr1 = CompactAddress(InternetAddress('192.168.1.1'), 6881);
      final addr2 = CompactAddress(InternetAddress('192.168.1.2'), 6882);
      final bytes = <int>[];
      bytes.addAll([0, 0]); // Offset
      bytes.addAll(addr1.toBytes(false));
      bytes.addAll(addr2.toBytes(false));
      bytes.addAll([1, 2, 3, 4, 5, 6]); // Extra data

      final parsed = CompactAddress.parseIPv4Addresses(bytes, 2, 14);
      expect(parsed.length, equals(2));
    });

    test('parseIPv4Addresses ignores trailing invalid/incomplete addresses',
        () {
      // Compose an array with a valid address followed by incomplete/invalid bytes
      final good = [192, 168, 1, 1, 26, 225]; // valid: 192.168.1.1:6881
      final incomplete = [
        192,
        168,
        1,
        2,
        15
      ]; // only 5 bytes, not enough for a complete address
      final bytes = [...good, ...incomplete];

      final parsed = CompactAddress.parseIPv4Addresses(bytes);
      // Should parse only the first valid address and ignore/truncate rest
      expect(parsed.length, equals(1));
      expect(parsed[0].address.address, equals('192.168.1.1'));
      expect(parsed[0].port, equals(6881));
    });

    test('parseIPv4Addresses skips completely invalid address bytes', () {
      // Bytes that are out of range as IP octets, but Dart InternetAddress will wrap or throw
      // Safest is to check parseIPv4Addresses handles when parseIPv4Address returns null:
      // Only 5 bytes for second address: should only return one
      final bytes = [
        127,
        0,
        0,
        1,
        1,
        1,
        2,
        3,
        4,
        5,
        6
      ]; // one good, one incomplete
      final parsed = CompactAddress.parseIPv4Addresses(bytes);
      expect(parsed.length, equals(1));
      expect(parsed[0].address.address, equals('127.0.0.1'));
      expect(parsed[0].port, equals(257)); // 1*256 + 1
    });

    test('parseIPv4Address with insufficient bytes at offset', () {
      final bytes = [192, 168, 1, 1, 26]; // Only 5 bytes
      final parsed = CompactAddress.parseIPv4Address(bytes, 0);
      expect(parsed, isNull);
    });

    test('parseIPv4Address with offset beyond available bytes', () {
      final bytes = [192, 168, 1, 1, 26, 225];
      final parsed = CompactAddress.parseIPv4Address(bytes, 10);
      expect(parsed, isNull);
    });

    test('parseIPv6Address with exact 18 bytes', () {
      final addr = CompactAddress(
        InternetAddress('2001:db8::1'),
        6881,
      );
      final bytes = addr.toBytes(false);
      final parsed = CompactAddress.parseIPv6Address(bytes);
      expect(parsed, isNotNull);
      expect(parsed!.port, equals(6881));
    });

    test('parseIPv6Addresses with multiple addresses', () {
      final addresses = [
        CompactAddress(InternetAddress('2001:db8::1'), 6881),
        CompactAddress(InternetAddress('2001:db8::2'), 6882),
      ];
      final bytes = <int>[];
      bytes.addAll(addresses[0].toBytes(false));
      bytes.addAll(addresses[1].toBytes(false));

      final parsed = CompactAddress.parseIPv6Addresses(bytes);
      expect(parsed.length, equals(2));
      expect(parsed[0], equals(addresses[0]));
      expect(parsed[1], equals(addresses[1]));
    });

    test('parseIPv6Addresses with offset and end', () {
      final addr1 = CompactAddress(InternetAddress('2001:db8::1'), 6881);
      final addr2 = CompactAddress(InternetAddress('2001:db8::2'), 6882);
      final bytes = <int>[];
      bytes.addAll([0, 0]); // Offset
      bytes.addAll(addr1.toBytes(false));
      bytes.addAll(addr2.toBytes(false));
      bytes.addAll([0, 0]); // Trailing

      final parsed = CompactAddress.parseIPv6Addresses(bytes, 2, 38);
      expect(parsed.length, equals(2));
    });
  });
}
