import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum WalletDisplayCurrency { ngn, usd }

const _storageKey = 'xlive_wallet_display_currency';
const fixedUsdToNgnRate = 1500.0;

class WalletCurrencyStore extends ChangeNotifier {
  WalletCurrencyStore._();
  static final WalletCurrencyStore instance = WalletCurrencyStore._();

  final _storage = const FlutterSecureStorage();
  WalletDisplayCurrency _currency = WalletDisplayCurrency.ngn;
  bool _loaded = false;

  WalletDisplayCurrency get currency => _currency;
  double get usdToNgn => fixedUsdToNgnRate;
  bool get isNgn => _currency == WalletDisplayCurrency.ngn;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw == 'USD') {
        _currency = WalletDisplayCurrency.usd;
      } else {
        _currency = WalletDisplayCurrency.ngn;
      }
    } catch (_) {
      _currency = WalletDisplayCurrency.ngn;
    }
    notifyListeners();
  }

  Future<void> setCurrency(WalletDisplayCurrency next) async {
    if (_currency == next) return;
    _currency = next;
    notifyListeners();
    try {
      await _storage.write(key: _storageKey, value: next == WalletDisplayCurrency.usd ? 'USD' : 'NGN');
    } catch (_) {}
  }

  Future<void> toggleCurrency() async {
    await setCurrency(isNgn ? WalletDisplayCurrency.usd : WalletDisplayCurrency.ngn);
  }

  Future<void> refreshRateIfStale({bool force = false}) async {}
}

Future<double> fetchUsdToNgnRate() async => fixedUsdToNgnRate;

String formatWalletMoney(double amountUsd, WalletDisplayCurrency currency, double usdToNgn) {
  if (currency == WalletDisplayCurrency.usd) {
    final whole = amountUsd == amountUsd.roundToDouble();
    return '\$${whole ? amountUsd.toStringAsFixed(0) : amountUsd.toStringAsFixed(2)}';
  }
  final naira = (amountUsd * usdToNgn).round();
  return '₦${_withCommas(naira)}';
}

double ngnToUsd(double amountNgn, double usdToNgn) {
  if (usdToNgn <= 0) return 0;
  return amountNgn / usdToNgn;
}

String _withCommas(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write(',');
  }
  return buf.toString();
}
