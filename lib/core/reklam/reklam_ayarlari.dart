import 'package:flutter/foundation.dart';

/// Native reklam kartının gösterilebildiği yerler (ADR-0037 §5). Başka
/// ekranda reklam yoktur: sohbet, birebir mesaj, kayıt/giriş, ayarlar,
/// yasal ekranlar ve hesap silme bu listeye hiçbir zaman girmez.
enum ReklamYeri {
  /// Tayfa ana sayfası akışı; sayfada en çok bir kart.
  anaSayfa,

  /// Etkinlik detayının alt kısmı; sayfada en çok bir kart.
  etkinlikDetayi,
}

/// Google'ın resmî **test** native reklam birimleri (developers.google.com/
/// admob/android/test-ads ve /ios/test-ads). Derleme ortamında gerçek
/// birim tanımlı değilse bunlar kullanılır; tıklanması ve gösterimi
/// hesaba sayılmaz. Public değerlerdir.
abstract final class TestReklamBirimleri {
  /// Android native test birimi.
  static const String android = 'ca-app-pub-3940256099942544/2247696110';

  /// iOS native test birimi.
  static const String ios = 'ca-app-pub-3940256099942544/3986624511';
}

// Gerçek birimler derleme ortamından gelir (`--dart-define`; yayın iş
// akışlarında GitHub değişkenleri, ADR-0037 §6). Repoya yazılmaz.
const String _anaSayfaAndroid = String.fromEnvironment(
  'TAYFAM_ADMOB_NATIVE_HOME_ANDROID',
);
const String _anaSayfaIos = String.fromEnvironment(
  'TAYFAM_ADMOB_NATIVE_HOME_IOS',
);
const String _etkinlikAndroid = String.fromEnvironment(
  'TAYFAM_ADMOB_NATIVE_EVENT_ANDROID',
);
const String _etkinlikIos = String.fromEnvironment(
  'TAYFAM_ADMOB_NATIVE_EVENT_IOS',
);

/// AdMob reklam birimi kimliğinin biçimi (`ca-app-pub-<16 hane>/<10 hane>`).
final RegExp _birimBicimi = RegExp(r'^ca-app-pub-\d{16}/\d{10}$');

/// [tanimli] boşsa [test] birimi; biçimi geçerliyse [tanimli]; biçimi
/// bozuksa `null` (reklam yok). Derleme ortamından gelen değer girdidir:
/// bozuk bir değer reklam isteğine gitmez.
String? reklamBirimiSec({required String tanimli, required String test}) {
  final deger = tanimli.trim();
  if (deger.isEmpty) return test;
  return _birimBicimi.hasMatch(deger) ? deger : null;
}

/// [yer] ve [platform] için reklam birimi; reklamın olmadığı platformda
/// (web geliştirme derlemesi, masaüstü) ya da bozuk yapılandırmada `null`.
String? reklamBirimi(ReklamYeri yer, TargetPlatform platform) {
  return switch ((yer, platform)) {
    (ReklamYeri.anaSayfa, TargetPlatform.android) => reklamBirimiSec(
      tanimli: _anaSayfaAndroid,
      test: TestReklamBirimleri.android,
    ),
    (ReklamYeri.anaSayfa, TargetPlatform.iOS) => reklamBirimiSec(
      tanimli: _anaSayfaIos,
      test: TestReklamBirimleri.ios,
    ),
    (ReklamYeri.etkinlikDetayi, TargetPlatform.android) => reklamBirimiSec(
      tanimli: _etkinlikAndroid,
      test: TestReklamBirimleri.android,
    ),
    (ReklamYeri.etkinlikDetayi, TargetPlatform.iOS) => reklamBirimiSec(
      tanimli: _etkinlikIos,
      test: TestReklamBirimleri.ios,
    ),
    _ => null,
  };
}

/// Platform tarafındaki native reklam fabrikasının kimliği (Android
/// `ReklamKartiFabrikasi`, iOS `ReklamKartiFabrikasi`; ADR-0037 §3).
const String reklamFabrikasiKimligi = 'tayfamReklamKarti';
