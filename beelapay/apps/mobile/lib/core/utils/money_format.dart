/// Formats a decimal-minor-units string (e.g. "123456" at precision 2)
/// as a display string ("1234.56"), using BigInt arithmetic throughout so
/// no amount is ever routed through a double — mirrors
/// apps/web/src/features/wallet/WalletDetailPage.jsx's minorToDisplay.
String minorToDisplay(String? minor, {int precision = 2}) {
  if (minor == null) return '0.00';
  final value = BigInt.parse(minor);
  final factor = BigInt.from(10).pow(precision);
  final whole = value ~/ factor;
  final frac = (value % factor).abs().toString().padLeft(precision, '0');
  return '$whole.$frac';
}
