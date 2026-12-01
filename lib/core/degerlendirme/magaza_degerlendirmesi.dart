import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';

/// App Store'daki uygulama kimliği (App Store Connect → Uygulama Bilgileri
/// → Apple Kimliği; herkese açık bir sayıdır). Boşken iOS'ta profildeki
/// "Bizi değerlendir" satırı görünmez (ADR-0016 ek, 2026-12-01).
const String appStoreKimligi = '6838638908';

/// Mağazanın uygulama içi değerlendirme penceresi (ADR-0016 §4): Android'de
/// Play In-App Review, iOS'ta `SKStoreReviewController`.
///
/// Pencerenin gösterilip gösterilmeyeceğine mağaza karar verir, kota
/// uygular ve sonucu bildirmez; bu yüzden [iste] bir sonuç döndürmez.
/// Otomatik pencerenin önünde kendi ön sorumuz yoktur. Kullanıcının kendi
/// isteğiyle profilden açtığı mağaza sayfası ayrıdır ([sayfayiAc]).
abstract interface class MagazaDegerlendirmesi {
  /// Pencere bu cihazda istenebilir mi (ör. Play hizmetleri var mı).
  Future<bool> kullanilabilirMi();

  /// Mağazadan pencereyi ister.
  Future<void> iste();

  /// Uygulamanın mağaza sayfası bu platformda açılabilir mi.
  bool get sayfaAcilabilir;

  /// Uygulamanın mağaza sayfasını (değerlendirme ve yorum) açar.
  Future<void> sayfayiAc();
}

/// `in_app_review` paketiyle mağaza penceresi.
final class PaketMagazaDegerlendirmesi implements MagazaDegerlendirmesi {
  PaketMagazaDegerlendirmesi([InAppReview? paket])
    : _paket = paket ?? InAppReview.instance;

  final InAppReview _paket;

  @override
  Future<bool> kullanilabilirMi() => _paket.isAvailable();

  @override
  Future<void> iste() => _paket.requestReview();

  @override
  bool get sayfaAcilabilir => switch (defaultTargetPlatform) {
    TargetPlatform.android => true,
    TargetPlatform.iOS => appStoreKimligi.isNotEmpty,
    _ => false,
  };

  @override
  Future<void> sayfayiAc() => _paket.openStoreListing(
    appStoreId: appStoreKimligi.isEmpty ? null : appStoreKimligi,
  );
}

/// Web geliştirme derlemesi: mağaza yoktur, hiçbir şey istenmez
/// (ADR-0011).
final class OlmayanMagazaDegerlendirmesi implements MagazaDegerlendirmesi {
  const OlmayanMagazaDegerlendirmesi();

  @override
  Future<bool> kullanilabilirMi() async => false;

  @override
  Future<void> iste() async {}

  @override
  bool get sayfaAcilabilir => false;

  @override
  Future<void> sayfayiAc() async {}
}

/// Platforma göre mağaza penceresi: web'de yok, mobilde paket.
final magazaDegerlendirmesiProvider = Provider<MagazaDegerlendirmesi>(
  _platformMagazasi,
  name: 'magazaDegerlendirmesiProvider',
);

MagazaDegerlendirmesi _platformMagazasi(Ref ref) {
  if (kIsWeb) return const OlmayanMagazaDegerlendirmesi();
  return PaketMagazaDegerlendirmesi();
}
