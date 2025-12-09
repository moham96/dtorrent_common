import 'package:dtorrent_common/dtorrent_common.dart';
import 'package:test/test.dart';
import 'dart:io';
import 'dart:typed_data';

void main() {
  group('CompactAddress IPv6', () {
    test('parseIPv6Address and toBytes', () {
      var address = InternetAddress('2001:db8::1');
      var port = 6881;
      var compact = CompactAddress(address, port);
      var bytes = compact.toBytes();
      var parsed = CompactAddress.parseIPv6Address(bytes);
      expect(parsed, isNotNull);
      expect(parsed!.address, address);
      expect(parsed.port, port);
      expect(parsed, equals(compact));
      expect(parsed.hashCode, equals(compact.hashCode));
    });

    test('parseIPv6Addresses', () {
      var address1 = CompactAddress(InternetAddress('2001:db8::1'), 6881);
      var address2 = CompactAddress(InternetAddress('2001:db8::2'), 6882);
      var bytes = <int>[];
      bytes.addAll(address1.toBytes(false));
      bytes.addAll(address2.toBytes(false));
      var list = CompactAddress.parseIPv6Addresses(bytes);
      expect(list.length, 2);
      expect(list[0], equals(address1));
      expect(list[1], equals(address2));
    });

    test('parseIPv6Address with invalid length returns null', () {
      var bytes = List<int>.filled(10, 0);
      expect(CompactAddress.parseIPv6Address(bytes), isNull);
    });

    test('parseIPv6Address with insufficient bytes at offset', () {
      var bytes = List<int>.filled(10, 0);
      var parsed = CompactAddress.parseIPv6Address(bytes, 0);
      expect(parsed, isNull);
    });

    test('parseIPv6Address with offset beyond available bytes', () {
      var addr = CompactAddress(InternetAddress('2001:db8::1'), 6881);
      var bytes = addr.toBytes(false);
      var parsed = CompactAddress.parseIPv6Address(bytes, 20);
      expect(parsed, isNull);
    });

    test('parseIPv6Addresses with partial address at end', () {
      var addr1 = CompactAddress(InternetAddress('2001:db8::1'), 6881);
      var bytes = <int>[];
      bytes.addAll(addr1.toBytes(false));
      bytes.addAll([1, 2, 3, 4, 5]); // Partial address

      var parsed = CompactAddress.parseIPv6Addresses(bytes);
      expect(parsed.length, equals(1));
    });

    test('parseIPv6Addresses with offset and end', () {
      var addr1 = CompactAddress(InternetAddress('2001:db8::1'), 6881);
      var addr2 = CompactAddress(InternetAddress('2001:db8::2'), 6882);
      var bytes = <int>[];
      bytes.addAll([0, 0]); // Offset
      bytes.addAll(addr1.toBytes(false));
      bytes.addAll(addr2.toBytes(false));
      bytes.addAll([0, 0, 0, 0]); // Extra data

      var parsed = CompactAddress.parseIPv6Addresses(bytes, 2, 38);
      expect(parsed.length, equals(2));
    });
  });

  group('CompactAddress equality and hashCode', () {
    test('equality and hashCode', () {
      var a1 = CompactAddress(InternetAddress('127.0.0.1'), 8080);
      var a2 = CompactAddress(InternetAddress('127.0.0.1'), 8080);
      var a3 = CompactAddress(InternetAddress('127.0.0.1'), 8081);
      expect(a1, equals(a2));
      expect(a1.hashCode, equals(a2.hashCode));
      expect(a1 == a3, isFalse);
    });
  });

  group('CompactAddress edge cases', () {
    test('parseIPv4Address with invalid length returns null', () {
      var bytes = List<int>.filled(3, 0);
      expect(CompactAddress.parseIPv4Address(bytes), isNull);
    });

    test('parseIPv4Address with insufficient bytes at offset', () {
      var bytes = [192, 168, 1, 1, 26]; // Only 5 bytes
      var parsed = CompactAddress.parseIPv4Address(bytes, 0);
      expect(parsed, isNull);
    });

    test('parseIPv4Address with offset beyond available bytes', () {
      var bytes = [192, 168, 1, 1, 26, 225];
      var parsed = CompactAddress.parseIPv4Address(bytes, 10);
      expect(parsed, isNull);
    });

    test('parseIPv4Addresses with end parameter', () {
      var addr1 = CompactAddress(InternetAddress('192.168.1.1'), 6881);
      var addr2 = CompactAddress(InternetAddress('192.168.1.2'), 6882);
      var bytes = <int>[];
      bytes.addAll([0, 0]); // Offset
      bytes.addAll(addr1.toBytes(false));
      bytes.addAll(addr2.toBytes(false));
      bytes.addAll([1, 2, 3, 4, 5, 6]); // Extra data

      var parsed = CompactAddress.parseIPv4Addresses(bytes, 2, 14);
      expect(parsed.length, equals(2));
    });

    test('multipleAddressBytes with IPv6 addresses', () {
      var addresses = [
        CompactAddress(InternetAddress('2001:db8::1'), 6881),
        CompactAddress(InternetAddress('2001:db8::2'), 6882),
      ];
      var bytes = CompactAddress.multipleAddressBytes(addresses, true);
      expect(bytes.length, equals(36)); // 2 addresses * 18 bytes each

      var bytesNonGrowable =
          CompactAddress.multipleAddressBytes(addresses, false);
      expect(bytesNonGrowable.length, equals(36));
      expect(bytesNonGrowable, isA<Uint8List>());
    });
  });
}
