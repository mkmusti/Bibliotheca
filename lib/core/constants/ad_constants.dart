import 'package:flutter/foundation.dart';

class AdConstants {
  // --- TEST/DEBUG REKLAM KİMLİKLERİ (Google'ın test ID'leri - Dokunmuyoruz) ---
  static const String testBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';

  // --- GERÇEK REKLAM KİMLİKLERİ (SİZİN VERDİKLERİNİZ) ---
  static const String productionBannerId = 'ca-app-pub-6890807918605748/5943453207';
  static const String productionInterstitialId = 'ca-app-pub-6890807918605748/2084099249';

  // --- KULLANILACAK BANNER ID ---
  // Release modda gerçek, Debug modda test ID'si döner.
  static String get bannerAdUnitId {
    return kReleaseMode ? productionBannerId : testBannerId;
  }

  // --- KULLANILACAK INTERSTITIAL ID ---
  static String get interstitialAdUnitId {
    return kReleaseMode ? productionInterstitialId : testInterstitialId;
  }
}