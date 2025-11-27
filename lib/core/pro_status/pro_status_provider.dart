import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Ana şalter: Reklam ve limitleri kontrol eder.
final proStatusProvider = StateNotifierProvider<ProStatusNotifier, bool>((ref) {
  return ProStatusNotifier();
});

class ProStatusNotifier extends StateNotifier<bool> {
  // Varsayılan olarak kullanıcı Free (Ücretsiz)
  ProStatusNotifier() : super(false) {
    _loadStatus();
  }

  static const _keyIsPro = 'is_pro_user';

  // Kayıtlı durumu yükle
  Future<void> _loadStatus() async {
    final prefs = await SharedPreferences.getInstance();
    // Kayıtlı Pro durumu varsa, state'i ona eşitle
    state = prefs.getBool(_keyIsPro) ?? false;
  }

  // Satın alma sonrası çağrılacak fonksiyon
  Future<void> upgradeToPro(bool isPro) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsPro, isPro);
    state = isPro;
    // Reklam sayacını sıfırlama veya kaldırma mantığı burada çalışır
  }
}