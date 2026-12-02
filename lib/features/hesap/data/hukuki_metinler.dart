import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

/// Onaylanan hukuki metinler (ADR-0012 §4).
enum HukukiMetin {
  /// KVKK aydınlatma metni.
  aydinlatma('aydinlatma-metni'),

  /// Kullanım koşulları.
  kosullar('kullanim-kosullari');

  const HukukiMetin(this._yol);

  final String _yol;
}

/// Sunucudan gelen metin sürümünün kabul edilen biçimi (ADR-0012 §4).
final RegExp hukukiSurumBicimi = RegExp(r'^[A-Za-z0-9._-]{1,32}$');

/// Sürüm geçerliyse metnin tayfam.app'teki sürümlü sayfası:
/// `https://tayfam.app/yasal/<metin>/<sürüm>`; değilse `null`.
///
/// Sürüm sunucudan gelir ve girdi kabul edilir (CLAUDE.md, Doğrula);
/// `.` ve `..` yolu değiştirebileceği için reddedilir.
Uri? hukukiMetinAdresi(HukukiMetin metin, String surum) {
  if (!hukukiSurumBicimi.hasMatch(surum) || surum == '.' || surum == '..') {
    return null;
  }
  return Uri(
    scheme: 'https',
    host: _siteAlanAdi,
    pathSegments: ['yasal', metin._yol, surum],
  );
}

/// Onaylanacak metinlerin sunucudaki güncel sürümleri. Yalnızca
/// [olustur] ile, ikisi de doğrulanmış olarak kurulur.
@immutable
final class OnaySurumleri {
  const OnaySurumleri._(this.aydinlatma, this.kosullar);

  /// Aydınlatma metni sürümü.
  final String aydinlatma;

  /// Kullanım koşulları sürümü.
  final String kosullar;

  /// İki sürüm de [hukukiSurumBicimi]'ne uyuyorsa örnek; değilse
  /// [FormatException] (mesajda değer yoktur).
  static OnaySurumleri olustur({
    required String aydinlatma,
    required String kosullar,
  }) {
    if (hukukiMetinAdresi(HukukiMetin.aydinlatma, aydinlatma) == null ||
        hukukiMetinAdresi(HukukiMetin.kosullar, kosullar) == null) {
      throw const FormatException('Geçersiz metin sürümü');
    }
    return OnaySurumleri._(aydinlatma, kosullar);
  }

  /// [metin]'in sürümlü sayfası.
  Uri adres(HukukiMetin metin) => hukukiMetinAdresi(metin, surum(metin))!;

  /// [metin]'in sürümü.
  String surum(HukukiMetin metin) => switch (metin) {
    HukukiMetin.aydinlatma => aydinlatma,
    HukukiMetin.kosullar => kosullar,
  };

  @override
  bool operator ==(Object other) =>
      other is OnaySurumleri &&
      other.aydinlatma == aydinlatma &&
      other.kosullar == kosullar;

  @override
  int get hashCode => Object.hash(aydinlatma, kosullar);
}

/// Metnin tayfam.app'teki **güncel** sürümüne yönlenen sabit adres.
///
/// Giriş ekranında oturum olmadığı için sunucunun istediği sürüm henüz
/// bilinmez (`GET /v1/registration/requirements` oturum ister); kullanıcı
/// metni okuyabilsin diye güncel sürüme yönlendiren sabit adres açılır.
/// Onay, sürümlü sayfayla kayıt adımında alınır (ADR-0012 §3–§4).
///
/// - Aydınlatma metni: `https://tayfam.app/gizlilik` (sitedeki
///   `_redirects` güncel sürüme yönlendirir).
/// - Kullanım koşulları: `https://tayfam.app/kullanim-kosullari`; metin
///   yayımlanınca sitenin `_redirects`'ine aynı biçimde eklenmelidir.
///
/// İngilizce arayüzde karşılığı [dildekiSiteAdresi] ile seçilir.
Uri guncelHukukiMetinAdresi(HukukiMetin metin) => switch (metin) {
  HukukiMetin.aydinlatma => Uri.https(_siteAlanAdi, '/gizlilik'),
  HukukiMetin.kosullar => Uri.https(_siteAlanAdi, '/kullanim-kosullari'),
};

/// tayfam.app'in dilleri (ADR-0036): Türkçe sayfalar kökte, İngilizce
/// karşılıkları `/en/` altındadır.
enum SiteDili {
  /// Türkçe (bağlayıcı metin).
  tr,

  /// İngilizce (yasal metinlerde kolaylık için çeviri).
  en;

  /// Etkin arayüz diline karşılık gelen site dili: İngilizce arayüzde
  /// [en], diğer her durumda [tr] (ADR-0035 §1, ADR-0036 §5).
  static SiteDili of(Locale dil) => dil.languageCode == 'en' ? en : tr;
}

/// tayfam.app'teki Türkçe [adres]'in [dil]'deki karşılığı (ADR-0036 §5).
///
/// Uygulamanın sitede açtığı sayfaların (yasal metinler, hesap silme,
/// çocuk güvenliği) dile göre seçildiği tek yer. Adresler uygulamada
/// Türkçe kurulur; İngilizce arayüzde dışarıda açılmadan hemen önce buradan
/// geçer:
///
/// - `/yasal/<metin>/<sürüm>` → `/en/yasal/<metin>/<sürüm>` (çevirisi
///   olmayan eski sürümü site `_redirects` ile Türkçe aslına gönderir),
/// - `/gizlilik` → `/en/privacy`, `/kullanim-kosullari` ve `/kosullar` →
///   `/en/terms`, `/hesap-silme` → `/en/account-deletion`,
///   `/cocuk-guvenligi` → `/en/child-safety`.
///
/// Başka alan adı, şema ya da yol (davet, referans, QR linkleri vb.)
/// olduğu gibi döner.
Uri dildekiSiteAdresi(Uri adres, SiteDili dil) {
  if (dil == SiteDili.tr ||
      adres.scheme != 'https' ||
      adres.host != _siteAlanAdi ||
      adres.hasPort) {
    return adres;
  }
  final yol = adres.path;
  final kisa = _ingilizceKisaAdresler[_sondakiEgikCizgisiz(yol)];
  if (kisa != null) return adres.replace(path: kisa);
  if (yol.startsWith('/yasal/')) return adres.replace(path: '/en$yol');
  return adres;
}

const String _siteAlanAdi = 'tayfam.app';

/// Türkçe sabit adres → İngilizce kısa adres (sitenin `_redirects`'i ile
/// aynı; `test/site/` denetler).
const Map<String, String> _ingilizceKisaAdresler = {
  '/gizlilik': '/en/privacy',
  '/kullanim-kosullari': '/en/terms',
  '/kosullar': '/en/terms',
  '/hesap-silme': '/en/account-deletion',
  '/cocuk-guvenligi': '/en/child-safety',
};

String _sondakiEgikCizgisiz(String yol) => yol.length > 1 && yol.endsWith('/')
    ? yol.substring(0, yol.length - 1)
    : yol;
