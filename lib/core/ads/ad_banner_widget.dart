import 'dart:io'; // Platform kontrolü için
import 'package:bibliotheca/core/constants/ad_constants.dart';
import 'package:bibliotheca/core/pro_status/pro_status_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdBannerWidget extends ConsumerStatefulWidget {
  const AdBannerWidget({super.key});

  @override
  ConsumerState<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends ConsumerState<AdBannerWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    // Windows'ta çalışıyorsak hiç yüklemeye çalışma
    if (Platform.isAndroid || Platform.isIOS) {
      _loadBannerAd();
    }
  }

  void _loadBannerAd() {
    // Reklamı yüklemeden önce Pro durumunu kontrol et
    if (ref.read(proStatusProvider)) return;

    _bannerAd = BannerAd(
      adUnitId: AdConstants.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() => _isAdLoaded = true);
          }
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          debugPrint('Banner yüklenemedi: $error');
        },
      ),
    );
    _bannerAd!.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Windows ise veya Pro ise boş döndür
    if (!(Platform.isAndroid || Platform.isIOS)) return const SizedBox.shrink();

    final isPro = ref.watch(proStatusProvider);
    if (isPro) return const SizedBox.shrink();

    if (_isAdLoaded && _bannerAd != null) {
      return Container(
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }

    // Reklam yüklenene kadar boş yer kapla (veya loading göster)
    return const SizedBox.shrink();
  }
}