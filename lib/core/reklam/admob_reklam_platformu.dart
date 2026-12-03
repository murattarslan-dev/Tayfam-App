import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:tayfam/core/reklam/reklam_ayarlari.dart';
import 'package:tayfam/core/reklam/reklam_platformu.dart';

/// Reklam yüklemesinin üst süresi; dolarsa kart gösterilmez.
const Duration _yuklemeSuresi = Duration(seconds: 30);

/// SDK'ya bir kez uygulanan istek yapılandırması (ADR-0037 §4): en yüksek
/// içerik derecesi **T** (genç, 13+). G envanteri gereksiz daraltır; MA
/// (yetişkin) 16–17 yaş kullanıcılar ve Play reklam uygunluğu politikası
/// nedeniyle seçilmez. Hassas kategoriler AdMob konsolunda engellenir.
RequestConfiguration reklamIstekYapilandirmasi() =>
    RequestConfiguration(maxAdContentRating: MaxAdContentRating.t);

/// Google AdMob native reklamları (ADR-0037). Yalnızca Android ve iOS'ta
/// `main.dart` tarafından kurulur.
///
/// - İstek **kişiselleştirilmemiştir** (`npa=1`); reklam kimliği
///   manifestte kaldırılmıştır, iOS'ta ATT istenmez.
/// - Bütün isteklerde en yüksek içerik derecesi **T** (genç, 13+)'dir;
///   MA (yetişkin) hiçbir zaman (bkz. [reklamIstekYapilandirmasi]).
/// - Bağlam yalnızca [ReklamIstegi.anahtarKelimeler]'dir (katalogdaki
///   tür ve ilgi alanı adları); `contentUrl` ve komşu adresler gönderilmez.
/// - Görünüm yerel fabrikayla ([reklamFabrikasiKimligi]) çizilir.
/// - Hata ayrıntısı loglanmaz; yüklenemeyen reklam `null` döner.
final class AdMobReklamPlatformu implements ReklamPlatformu {
  AdMobReklamPlatformu();

  Future<void>? _baslatma;

  @override
  bool get etkin => true;

  @override
  Future<void> baslat() => _baslatma ??= _baslat();

  Future<void> _baslat() async {
    try {
      await MobileAds.instance.updateRequestConfiguration(
        reklamIstekYapilandirmasi(),
      );
      await MobileAds.instance.initialize();
    } on Object {
      // SDK başlatılamazsa reklam istekleri yüklenemez ve kart çizilmez.
    }
  }

  @override
  Future<YuklenenReklam?> yukle(ReklamIstegi istek) async {
    final birim = reklamBirimi(istek.yer, defaultTargetPlatform);
    if (birim == null) return null;
    await baslat();
    final sonuc = Completer<YuklenenReklam?>();
    final reklam = NativeAd(
      adUnitId: birim,
      factoryId: reklamFabrikasiKimligi,
      request: AdRequest(
        keywords: istek.anahtarKelimeler.isEmpty
            ? null
            : istek.anahtarKelimeler,
        nonPersonalizedAds: true,
      ),
      nativeAdOptions: NativeAdOptions(
        adChoicesPlacement: AdChoicesPlacement.topRightCorner,
        mediaAspectRatio: MediaAspectRatio.landscape,
        videoOptions: VideoOptions(startMuted: true),
      ),
      customOptions: istek.gorunum.platformVerisi,
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (!sonuc.isCompleted) {
            sonuc.complete(_AdMobReklami(ad as NativeAd));
          } else {
            unawaited(ad.dispose());
          }
        },
        onAdFailedToLoad: (ad, _) {
          unawaited(ad.dispose());
          if (!sonuc.isCompleted) sonuc.complete(null);
        },
      ),
    );
    try {
      await reklam.load();
    } on Object {
      unawaited(reklam.dispose());
      return null;
    }
    return sonuc.future.timeout(
      _yuklemeSuresi,
      onTimeout: () {
        unawaited(reklam.dispose());
        return null;
      },
    );
  }
}

final class _AdMobReklami implements YuklenenReklam {
  _AdMobReklami(this._reklam);

  final NativeAd _reklam;
  bool _birakildi = false;

  @override
  Widget gorunum() => AdWidget(ad: _reklam);

  @override
  void birak() {
    if (_birakildi) return;
    _birakildi = true;
    unawaited(_reklam.dispose());
  }
}
