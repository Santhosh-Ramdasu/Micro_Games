import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter/foundation.dart';

class AdManager {
  BannerAd? bannerAd;
  bool isAdLoaded = false;
  final VoidCallback onAdLoadedCallback;

  AdManager({required this.onAdLoadedCallback});

  void loadBannerAd() {
    bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', // Test ID
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint('Ad loaded successfully');
          isAdLoaded = true;
          onAdLoadedCallback();
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Ad failed to load: $error');
          ad.dispose();
          isAdLoaded = false;
          // Retry loading after 5 seconds
          Timer(const Duration(seconds: 5), () => loadBannerAd());
        },
      ),
    )..load();
  }

  void dispose() {
    bannerAd?.dispose();
  }
}
