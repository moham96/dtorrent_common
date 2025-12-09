/// Extension methods for [int] type.
extension IntExtension on int {
  /// Converts this integer to a two-digit hexadecimal string.
  ///
  /// Values less than 16 are padded with a leading zero.
  /// The result is always lowercase.
  ///
  /// Example:
  /// ```dart
  /// 0.toHexString();   // '00'
  /// 15.toHexString();  // '0f'
  /// 255.toHexString(); // 'ff'
  /// ```
  String toHexString() {
    return toRadixString(16).padLeft(2, '0');
  }
}

/// Extension methods for [Iterable<int>] type.
extension IterableExtensions on Iterable<int> {
  /// Converts this iterable of integers to a hexadecimal string.
  ///
  /// Each integer is converted to a two-digit hex string using [IntExtension.toHexString].
  ///
  /// [empty] is returned if the iterable is empty.
  /// [separator] is inserted between each hex string (default: no separator).
  ///
  /// Example:
  /// ```dart
  /// [1, 2, 255].toHexString();              // '0102ff'
  /// [1, 2, 255].toHexString(separator: ':'); // '01:02:ff'
  /// [].toHexString(empty: 'none');          // 'none'
  /// ```
  String toHexString({String empty = '', String separator = ''}) {
    return isEmpty ? empty : map((e) => e.toHexString()).join(separator);
  }
}
