/// A common library for Dart torrent client development.
///
/// This package provides utilities and classes commonly used in BitTorrent
/// client implementations, including:
///
/// - [CompactAddress]: Represents an IP address and port in compact format
/// - Utility functions for random bytes, hex encoding, and tracker discovery
/// - Extensions for integer and iterable types
///
/// ## Usage
///
/// ```dart
/// import 'package:dtorrent_common/dtorrent_common.dart';
///
/// // Create a compact address
/// final address = CompactAddress(
///   InternetAddress('127.0.0.1'),
///   6881,
/// );
///
/// // Convert to bytes
/// final bytes = address.toBytes();
///
/// // Parse from bytes
/// final parsed = CompactAddress.parseIPv4Address(bytes);
/// ```
library dtorrent_common;

export 'src/dtorrent_common_base.dart';
export 'src/extensions.dart';
