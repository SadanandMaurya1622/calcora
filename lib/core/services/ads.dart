import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Only Google's sample IDs. No production ad request can be made by this build.
class AdConfig {
  static const enabled = bool.fromEnvironment('ENABLE_ADS', defaultValue: true);
  static const interstitials = bool.fromEnvironment(
    'ENABLE_INTERSTITIALS',
    defaultValue: false,
  );
  static String get banner => Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/9214589741'
      : 'ca-app-pub-3940256099942544/2435281174';
  static String get native => Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/2247696110'
      : 'ca-app-pub-3940256099942544/3986624511';
  static String get interstitial => Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/1033173712'
      : 'ca-app-pub-3940256099942544/4411468910';
  static String get rewarded => Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/5224354917'
      : 'ca-app-pub-3940256099942544/1712485313';
}

class AdService {
  AdService._();
  static final instance = AdService._();
  final ready = ValueNotifier(false);
  final privacyRequired = ValueNotifier(false);

  /// An entitlement integration can set this after purchase verification.
  final removed = ValueNotifier(false);
  bool _started = false;
  DateTime? _lastInterstitial;
  int _breaks = 0;
  InterstitialAd? _interstitial;
  Future<void> initialize() async {
    if (_started ||
        !AdConfig.enabled ||
        (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }
    _started = true;
    try {
      final done = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          await ConsentForm.loadAndShowConsentFormIfRequired((error) {
            if (!done.isCompleted) done.complete();
          });
        },
        (error) {
          if (!done.isCompleted) done.complete();
        },
      );
      await done.future.timeout(const Duration(seconds: 15));
      privacyRequired.value =
          await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      if (await ConsentInformation.instance.canRequestAds()) {
        await MobileAds.instance.initialize();
        ready.value = true;
        _loadInterstitial();
      }
    } catch (_) {
      ready.value = false;
    }
  }

  Future<void> privacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((error) {});
    ready.value = await ConsentInformation.instance.canRequestAds();
  }

  void _loadInterstitial() {
    if (!AdConfig.interstitials || !ready.value || removed.value) return;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (error) {},
      ),
    );
  }

  /// Called only after returning from a calculator, never while entering values.
  void naturalBreak() {
    _breaks++;
    if (!ready.value ||
        removed.value ||
        _breaks < 5 ||
        _interstitial == null ||
        (_lastInterstitial != null &&
            DateTime.now().difference(_lastInterstitial!).inMinutes < 10)) {
      return;
    }
    final ad = _interstitial!;
    _interstitial = null;
    _breaks = 0;
    _lastInterstitial = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
      },
    );
    ad.show();
  }

  Future<bool> rewardedBreak() async {
    if (!ready.value || removed.value) return false;
    final completer = Completer<bool>();
    RewardedAd.load(
      adUnitId: AdConfig.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          var earned = false;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (a) {
              a.dispose();
              if (!completer.isCompleted) completer.complete(earned);
            },
            onAdFailedToShowFullScreenContent: (a, e) {
              a.dispose();
              if (!completer.isCompleted) completer.complete(false);
            },
          );
          ad.show(
            onUserEarnedReward: (a, reward) {
              earned = true;
            },
          );
        },
        onAdFailedToLoad: (e) {
          if (!completer.isCompleted) completer.complete(false);
        },
      ),
    );
    return completer.future.timeout(
      const Duration(seconds: 60),
      onTimeout: () => false,
    );
  }
}

class AdPlacement extends StatelessWidget {
  const AdPlacement({super.key, this.native = false});
  final bool native;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: AdService.instance.ready,
    builder: (c, ready, _) => ValueListenableBuilder(
      valueListenable: AdService.instance.removed,
      builder: (c, removed, _) =>
          ready && !removed ? _AdView(native: native) : const SizedBox.shrink(),
    ),
  );
}

class _AdView extends StatefulWidget {
  const _AdView({required this.native});
  final bool native;
  @override
  State<_AdView> createState() => _AdViewState();
}

class _AdViewState extends State<_AdView> {
  AdWithView? ad;
  bool loaded = false;
  double height = 60;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ad == null) _load();
  }

  Future<void> _load() async {
    if (widget.native) {
      height = 140;
      ad = NativeAd(
        adUnitId: AdConfig.native,
        request: const AdRequest(),
        nativeTemplateStyle: NativeTemplateStyle(
          templateType: TemplateType.small,
        ),
        listener: NativeAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => loaded = true);
          },
          onAdFailedToLoad: (a, e) {
            a.dispose();
          },
        ),
      );
    } else {
      final width = (MediaQuery.sizeOf(context).width - 40).toInt().clamp(
        200,
        1080,
      );
      final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
      if (!mounted || size == null) return;
      height = size.height.toDouble();
      ad = BannerAd(
        adUnitId: AdConfig.banner,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => loaded = true);
          },
          onAdFailedToLoad: (a, e) {
            a.dispose();
          },
        ),
      );
    }
    await ad?.load();
  }

  @override
  void dispose() {
    ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => loaded
      ? Padding(
          padding: const EdgeInsets.only(top: 24),
          child: SizedBox(
            height: height,
            child: AdWidget(ad: ad!),
          ),
        )
      : const SizedBox.shrink();
}
