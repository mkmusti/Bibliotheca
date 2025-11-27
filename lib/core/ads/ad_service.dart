import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:bibliotheca/core/constants/ad_constants.dart';

class AdService {
  InterstitialAd? _interstitialAd;
  bool _isInterstitialAdReady = false;

  // 1. AdMob'u Başlat (main.dart'ta zaten çağırdık)
  static Future<void> initialize() async {
    if (!kIsWeb) {
      await MobileAds.instance.initialize();
    }
  }

  // 2. Interstitial Reklamını Önceden Yükle
  void loadInterstitialAd() {
    if (_isInterstitialAdReady) return;

    InterstitialAd.load(
      adUnitId: AdConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialAdReady = true;
          debugPrint("Interstitial reklam hazır.");
          _interstitialAd?.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              _isInterstitialAdReady = false;
              ad.dispose();
              loadInterstitialAd(); // Kapanınca hemen yeni reklam yükle
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              _isInterstitialAdReady = false;
              ad.dispose();
              loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          _isInterstitialAdReady = false;
          debugPrint('Interstitial yüklenemedi: $error');
        },
      ),
    );
  }

  // 3. Reklamı Göster
  bool showInterstitialAd() {
    if (_isInterstitialAdReady && _interstitialAd != null) {
      _interstitialAd!.show();
      return true;
    }
    return false;
  }

  // --- HATA ÇÖZÜMÜ: BELLEK TEMİZLEME METODU ---
  void dispose() {
    _interstitialAd?.dispose(); // Yüklenen reklam nesnesini temizle
    _interstitialAd = null;
    _isInterstitialAdReady = false;
  }
}