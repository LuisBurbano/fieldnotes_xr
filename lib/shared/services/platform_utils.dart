import 'dart:io' show Platform;
bool get isAndroid => _isAndroid();
bool _isAndroid() {
  try { return Platform.isAndroid; } catch (_) { return false; }
}
bool get isWeb => identical(0, 0.0);
