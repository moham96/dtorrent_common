import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'dart:typed_data';

import 'package:logging/logging.dart';

final _log = Logger('CompactAddress');

/// Represents an IP address and port in compact format.
///
/// Compact format is used in BitTorrent protocol to efficiently encode
/// IP addresses and ports. IPv4 addresses use 6 bytes (4 for IP + 2 for port),
/// while IPv6 addresses use 18 bytes (16 for IP + 2 for port).
///
/// Example:
/// ```dart
/// final address = CompactAddress(
///   InternetAddress('192.168.1.1'),
///   6881,
/// );
/// final bytes = address.toBytes(); // [192, 168, 1, 1, 26, 225]
/// ```
class CompactAddress {
  final InternetAddress address;
  final int port;
  String? _contactEncodingStr;

  /// Creates a [CompactAddress] with the given [address] and [port].
  ///
  /// Throws an [AssertionError] if [port] is not in the valid range [0, 65535].
  CompactAddress(this.address, this.port) {
    if (port < 0 || port > 65535) {
      throw ArgumentError.value(
        port,
        'port',
        'Port must be between 0 and 65535, got $port',
      );
    }
  }

  /// Converts this address to compact format bytes.
  ///
  /// The bytes format is: [`ip-bytes`][`port bytes`]
  /// - IPv4: 4 bytes (IP) + 2 bytes (port) = 6 bytes total
  /// - IPv6: 16 bytes (IP) + 2 bytes (port) = 18 bytes total
  ///
  /// [growable] determines the return type:
  /// - `true` (default): Returns a growable `List<int>`
  /// - `false`: Returns a fixed-length `Uint8List`
  ///
  /// Example:
  /// ```dart
  /// final address = CompactAddress(InternetAddress('127.0.0.1'), 6881);
  /// final bytes = address.toBytes(); // [127, 0, 0, 1, 26, 225]
  /// ```
  List<int> toBytes([bool growable = true]) {
    final addressBytes = address.rawAddress;
    final portBytes = Uint8List(2);
    ByteData.view(portBytes.buffer).setUint16(0, port, Endian.big);

    if (growable) {
      final result = <int>[];
      result.addAll(addressBytes);
      result.addAll(portBytes);
      return result;
    } else {
      final result = Uint8List(addressBytes.length + 2);
      result.setRange(0, addressBytes.length, addressBytes);
      result.setRange(
        addressBytes.length,
        addressBytes.length + 2,
        portBytes,
      );
      return result;
    }
  }

  /// Creates a copy of this [CompactAddress].
  CompactAddress clone() {
    return CompactAddress(address, port);
  }

  /// Returns the string representation of the IP address.
  String get addressString => address.address;

  /// Converts this address to a contact encoding string.
  ///
  /// The string is created by interpreting the compact bytes as character codes.
  /// This is used in some BitTorrent protocols for peer identification.
  ///
  /// The result is cached for performance.
  String toContactEncodingString() {
    _contactEncodingStr ??= String.fromCharCodes(toBytes());
    return _contactEncodingStr!;
  }

  @override
  String toString() {
    return '${address.address}:$port';
  }

  @override
  int get hashCode => toContactEncodingString().hashCode;

  @override
  bool operator ==(other) {
    if (other is CompactAddress) {
      return other.address == address && port == other.port;
    }
    return false;
  }

  /// Converts a list of [CompactAddress]es to compact format bytes.
  ///
  /// All addresses in [addresses] must be of the same IP type (all IPv4 or all IPv6).
  /// If addresses of different types are mixed, the behavior is undefined.
  ///
  /// [growable] determines the return type:
  /// - `true` (default): Returns a growable `List<int>`
  /// - `false`: Returns a fixed-length `Uint8List`
  ///
  /// Returns an empty list if [addresses] is empty.
  ///
  /// Example:
  /// ```dart
  /// final addresses = [
  ///   CompactAddress(InternetAddress('127.0.0.1'), 6881),
  ///   CompactAddress(InternetAddress('127.0.0.2'), 6882),
  /// ];
  /// final bytes = CompactAddress.multipleAddressBytes(addresses);
  /// ```
  static List<int> multipleAddressBytes(
    List<CompactAddress> addresses, [
    bool growable = true,
  ]) {
    if (addresses.isEmpty) return <int>[];

    if (growable) {
      final result = <int>[];
      for (final address in addresses) {
        result.addAll(address.toBytes(false));
      }
      return result;
    } else {
      final firstAddress = addresses[0];
      final addressLength = firstAddress.address.rawAddress.length + 2;
      final result = Uint8List(addresses.length * addressLength);
      final view = ByteData.view(result.buffer);

      for (var i = 0; i < addresses.length; i++) {
        final addr = addresses[i];
        final offset = i * addressLength;
        result.setRange(
          offset,
          offset + addr.address.rawAddress.length,
          addr.address.rawAddress,
        );
        view.setUint16(
          offset + addr.address.rawAddress.length,
          addr.port,
          Endian.big,
        );
      }
      return result;
    }
  }

  /// Parses compact bytes to a list of IPv4 addresses.
  ///
  /// Parses addresses from [message] starting at [offset] until [end] (or end of message).
  /// Each IPv4 address requires 6 bytes (4 for IP + 2 for port).
  ///
  /// Invalid addresses are skipped with a warning logged.
  ///
  /// Example:
  /// ```dart
  /// final bytes = [192, 168, 1, 1, 26, 225, 192, 168, 1, 2, 26, 226];
  /// final addresses = CompactAddress.parseIPv4Addresses(bytes);
  /// // Returns 2 addresses
  /// ```
  static List<CompactAddress> parseIPv4Addresses(
    List<int> message, [
    int offset = 0,
    int? end,
  ]) {
    final actualEnd = end ?? message.length;
    final result = <CompactAddress>[];

    for (var i = offset; i < actualEnd; i += 6) {
      try {
        final address = parseIPv4Address(message, i);
        if (address != null) {
          result.add(address);
        } else {
          // Not enough bytes for a complete address, stop parsing
          break;
        }
      } catch (e) {
        _log.warning('Parse IPv4 error at offset $i:', e);
      }
    }
    return result;
  }

  /// Parses compact bytes to a single IPv4 address.
  ///
  /// Requires 6 bytes starting at [offset]: 4 bytes for IP address + 2 bytes for port.
  ///
  /// Returns `null` if there are not enough bytes available.
  ///
  /// Example:
  /// ```dart
  /// final bytes = [192, 168, 1, 1, 26, 225];
  /// final address = CompactAddress.parseIPv4Address(bytes);
  /// // Returns CompactAddress for 192.168.1.1:6881
  /// ```
  static CompactAddress? parseIPv4Address(
    List<int> message, [
    int offset = 0,
  ]) {
    if (message.length - offset < 6) {
      return null;
    }

    final ipBytes = Uint8List(4);
    for (var i = 0; i < 4; i++) {
      ipBytes[i] = message[offset + i];
    }

    final portBytes = Uint8List(2);
    portBytes[0] = message[offset + 4];
    portBytes[1] = message[offset + 5];
    final port = ByteData.view(portBytes.buffer).getUint16(0, Endian.big);

    return CompactAddress(
      InternetAddress.fromRawAddress(ipBytes, type: InternetAddressType.IPv4),
      port,
    );
  }

  /// Parses compact bytes to a single IPv6 address.
  ///
  /// Requires 18 bytes starting at [offset]: 16 bytes for IP address + 2 bytes for port.
  ///
  /// Returns `null` if there are not enough bytes available.
  ///
  /// Example:
  /// ```dart
  /// final bytes = [/* 18 bytes for IPv6 address and port */];
  /// final address = CompactAddress.parseIPv6Address(bytes);
  /// ```
  static CompactAddress? parseIPv6Address(
    List<int> message, [
    int offset = 0,
  ]) {
    if (message.length - offset < 18) {
      return null;
    }

    final ipBytes = Uint8List(16);
    for (var i = 0; i < 16; i++) {
      ipBytes[i] = message[offset + i];
    }

    final portBytes = Uint8List(2);
    portBytes[0] = message[offset + 16];
    portBytes[1] = message[offset + 17];
    final port = ByteData.view(portBytes.buffer).getUint16(0, Endian.big);

    return CompactAddress(
      InternetAddress.fromRawAddress(ipBytes, type: InternetAddressType.IPv6),
      port,
    );
  }

  /// Parses compact bytes to a list of IPv6 addresses.
  ///
  /// Parses addresses from [message] starting at [offset] until [end] (or end of message).
  /// Each IPv6 address requires 18 bytes (16 for IP + 2 for port).
  ///
  /// Invalid addresses are skipped with a warning logged.
  ///
  /// Example:
  /// ```dart
  /// final bytes = [/* 36 bytes for 2 IPv6 addresses */];
  /// final addresses = CompactAddress.parseIPv6Addresses(bytes);
  /// ```
  static List<CompactAddress> parseIPv6Addresses(
    List<int> message, [
    int offset = 0,
    int? end,
  ]) {
    final actualEnd = end ?? message.length;
    final result = <CompactAddress>[];

    for (var i = offset; i < actualEnd; i += 18) {
      try {
        final address = parseIPv6Address(message, i);
        if (address != null) {
          result.add(address);
        } else {
          // Not enough bytes for a complete address, stop parsing
          break;
        }
      } catch (e) {
        _log.warning('Parse IPv6 error at offset $i:', e);
      }
    }
    return result;
  }
}

/// Generates a random byte array.
///
/// [count] specifies the number of bytes to generate.
/// [typedList] determines the return type:
/// - `false` (default): Returns a growable `List<int>`
/// - `true`: Returns a fixed-length `Uint8List`
///
/// Each byte will be a random value between 0 and 255 (inclusive).
///
/// Example:
/// ```dart
/// final bytes = randomBytes(20); // Returns List<int> with 20 random bytes
/// final typed = randomBytes(20, true); // Returns Uint8List with 20 random bytes
/// ```
List<int> randomBytes(int count, [bool typedList = false]) {
  if (count < 0) {
    throw ArgumentError.value(count, 'count', 'Count must be non-negative');
  }

  final random = math.Random();

  if (typedList) {
    final bytes = Uint8List(count);
    for (var i = 0; i < count; i++) {
      bytes[i] = random.nextInt(256);
    }
    return bytes;
  } else {
    final bytes = <int>[];
    for (var i = 0; i < count; i++) {
      bytes.add(random.nextInt(256));
    }
    return bytes;
  }
}

/// Returns a random integer in the range [0, max).
///
/// [max] must be greater than 0 and less than or equal to 2^32.
///
/// Throws a [RangeError] if [max] is 0 or negative.
///
/// Example:
/// ```dart
/// final value = randomInt(100); // Returns 0-99
/// ```
int randomInt(int max) {
  if (max <= 0) {
    throw RangeError('max must be greater than 0, got $max');
  }
  return math.Random().nextInt(max);
}

/// Converts a buffer to a hexadecimal string representation.
///
/// Each byte is converted to a two-digit hexadecimal string (lowercase).
/// Bytes less than 16 are padded with a leading zero.
///
/// Example:
/// ```dart
/// final hex = transformBufferToHexString([1, 15, 255]);
/// // Returns '010fff'
/// ```
String transformBufferToHexString(List<int> buffer) {
  return buffer.fold<String>('', (previousValue, byte) {
    final hex = byte.toRadixString(16).padLeft(2, '0');
    return previousValue + hex;
  });
}

/// Fetches tracker URLs from a remote source.
///
/// [trackerUrlStr] is the URL to fetch tracker list from.
/// [retryTime] is the current retry attempt (used internally for retries).
///
/// Returns an empty list if fetching fails after retries.
Future<List<Uri>> _getTrackerFrom(
  String trackerUrlStr, [
  int retryTime = 0,
]) async {
  if (retryTime >= 3) return [];

  final client = HttpClient();

  Future<List<Uri>> access() async {
    final result = <Uri>[];
    final url = Uri.parse(trackerUrlStr);
    final request = await client.getUrl(url);
    final response = await request.close();

    if (response.statusCode != 200) {
      return result;
    }

    final stream = utf8.decoder.bind(response);
    await stream.forEach((element) {
      final lines = element.split('\n');
      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isNotEmpty) {
          try {
            final uri = Uri.parse(trimmed);
            result.add(uri);
          } catch (e) {
            // Skip invalid URLs
            _log.fine('Invalid tracker URL: $trimmed', e);
          }
        }
      }
    });
    return result;
  }

  try {
    final result = await access();
    client.close();
    return result;
  } catch (e) {
    client.close();
    final delaySeconds = 15 * math.pow(2, retryTime).toInt();
    await Future.delayed(Duration(seconds: delaySeconds));
    return _getTrackerFrom(trackerUrlStr, retryTime + 1);
  }
}

/// Fetches public BitTorrent tracker URLs from multiple sources.
///
/// Returns a stream that emits lists of tracker URIs as they become available
/// from different sources. Each source is fetched asynchronously, and results
/// are emitted as they complete.
///
/// Example:
/// ```dart
/// findPublicTrackers().listen((trackers) {
///   print('Found ${trackers.length} trackers');
/// });
/// ```
Stream<List<Uri>> findPublicTrackers() {
  final futures = <Future<List<Uri>>>[
    _getTrackerFrom('https://newtrackon.com/api/stable'),
    _getTrackerFrom('https://trackerslist.com/all.txt'),
    _getTrackerFrom(
      'https://cdn.jsdelivr.net/gh/ngosang/trackerslist/trackers_all.txt',
    ),
    _getTrackerFrom('https://at.raxianch.moe/?type=AT-all'),
  ];
  return Stream.fromFutures(futures);
}
