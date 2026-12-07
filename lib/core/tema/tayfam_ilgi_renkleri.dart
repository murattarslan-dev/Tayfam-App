import 'package:flutter/material.dart';

/// İlgi alanı paletinin anahtarları (ADR-0038). Katalogdaki her ilgi alanı
/// bunlardan birini taşır (`CatalogInterest.color`); etkinliğin rengi
/// türünün ana ilgi alanının rengidir. Sunucu yalnızca anahtarı bilir; ton
/// ve üzerindeki metin rengi burada, iki temada ayrı tanımlıdır.
///
/// Yeni anahtar: önce bu enum ve iki temada birer çift (kontrast testi
/// eşiği denetler), sonra Tayfam-Api'de `InterestColor` enum'u, CHECK ve
/// panel listesi. Sunucunun bilip istemcinin bilmediği anahtar [genel]
/// rengiyle çizilir.
enum IlgiRengi {
  mango,
  orman,
  deniz,
  nar,
  mor,
  turkuaz,
  fistik,
  tarcin,
  bordo,
  fusya,
  limon,
  mandalina,
  civit,
  petrol,
  lavanta;

  /// Genel ilgi alanının rengi ve bilinmeyen anahtarın yedeği.
  static const IlgiRengi genel = lavanta;
}

/// Bir rengin dolgusu ve üzerindeki metin/ikon rengi.
@immutable
final class IlgiRenkCifti {
  const IlgiRenkCifti({required this.dolgu, required this.ustu});

  /// Çip, hap, avatar ve şerit zemini (kart zemininde en az 3:1).
  final Color dolgu;

  /// [dolgu] üzerindeki metin ve ikon (en az 4.5:1).
  final Color ustu;

  IlgiRenkCifti _lerp(IlgiRenkCifti diger, double t) => IlgiRenkCifti(
    dolgu: Color.lerp(dolgu, diger.dolgu, t)!,
    ustu: Color.lerp(ustu, diger.ustu, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is IlgiRenkCifti && other.dolgu == dolgu && other.ustu == ustu;

  @override
  int get hashCode => Object.hash(dolgu, ustu);
}

/// İlgi alanı paleti (ADR-0038; PS kararı, sohbet 2026-12-07 14:28).
/// Ekranlar rengi yalnızca bu uzantıdan alır (`context.ilgiRenkleri`); ham
/// hex yalnızca bu dosyadadır. Değerler `tool/renk/ilgi_paleti.py` ile
/// seçildi; kontrastları `kontrast_test.dart` korur.
///
/// Renk tek başına bilgi taşımaz: ilgi alanı ve tür her zaman adıyla (ve
/// ikonuyla) gösterilir.
@immutable
class TayfamIlgiRenkleri extends ThemeExtension<TayfamIlgiRenkleri> {
  const TayfamIlgiRenkleri(this._ciftler);

  final Map<IlgiRengi, IlgiRenkCifti> _ciftler;

  /// [renk] anahtarının dolgu/metin çifti.
  IlgiRenkCifti cift(IlgiRengi renk) => _ciftler[renk]!;

  /// Açık tema: dolgu beyaz kartta en az 3:1 olacak kadar koyu. Parlak
  /// tonlar (mango, turkuaz, fıstık, limon, mandalina) bu yüzden bir ton
  /// koyulaştırıldı; koyu tonlar (orman, mor, tarçın, bordo, çivit,
  /// petrol) beyaz yazı taşır.
  static const TayfamIlgiRenkleri acik = TayfamIlgiRenkleri({
    IlgiRengi.mango: IlgiRenkCifti(dolgu: _Palet.mangoAcik, ustu: _Palet.ink),
    IlgiRengi.orman: IlgiRenkCifti(dolgu: _Palet.ormanAcik, ustu: _Palet.beyaz),
    IlgiRengi.deniz: IlgiRenkCifti(dolgu: _Palet.deniz, ustu: _Palet.ink),
    IlgiRengi.nar: IlgiRenkCifti(dolgu: _Palet.nar, ustu: _Palet.ink),
    IlgiRengi.mor: IlgiRenkCifti(dolgu: _Palet.brand, ustu: _Palet.beyaz),
    IlgiRengi.turkuaz: IlgiRenkCifti(
      dolgu: _Palet.turkuazAcik,
      ustu: _Palet.ink,
    ),
    IlgiRengi.fistik: IlgiRenkCifti(dolgu: _Palet.fistikAcik, ustu: _Palet.ink),
    IlgiRengi.tarcin: IlgiRenkCifti(
      dolgu: _Palet.tarcinAcik,
      ustu: _Palet.beyaz,
    ),
    IlgiRengi.bordo: IlgiRenkCifti(dolgu: _Palet.bordo, ustu: _Palet.beyaz),
    IlgiRengi.fusya: IlgiRenkCifti(dolgu: _Palet.fusya, ustu: _Palet.ink),
    IlgiRengi.limon: IlgiRenkCifti(dolgu: _Palet.limonAcik, ustu: _Palet.ink),
    IlgiRengi.mandalina: IlgiRenkCifti(
      dolgu: _Palet.mandalinaAcik,
      ustu: _Palet.ink,
    ),
    IlgiRengi.civit: IlgiRenkCifti(dolgu: _Palet.civit, ustu: _Palet.beyaz),
    IlgiRengi.petrol: IlgiRenkCifti(
      dolgu: _Palet.petrolAcik,
      ustu: _Palet.beyaz,
    ),
    IlgiRengi.lavanta: IlgiRenkCifti(dolgu: _Palet.lavanta, ustu: _Palet.ink),
  });

  /// Koyu tema: dolgu koyu kartta (#261A47) en az 3:1; parlak tonlar
  /// olduğu gibi, koyu tonlar açıldı (mor brand-dark). Yazı ink, bordo ve
  /// çivitte beyaz.
  static const TayfamIlgiRenkleri koyu = TayfamIlgiRenkleri({
    IlgiRengi.mango: IlgiRenkCifti(dolgu: _Palet.mango, ustu: _Palet.ink),
    IlgiRengi.orman: IlgiRenkCifti(dolgu: _Palet.orman, ustu: _Palet.ink),
    IlgiRengi.deniz: IlgiRenkCifti(dolgu: _Palet.deniz, ustu: _Palet.ink),
    IlgiRengi.nar: IlgiRenkCifti(dolgu: _Palet.nar, ustu: _Palet.ink),
    IlgiRengi.mor: IlgiRenkCifti(dolgu: _Palet.brandDark, ustu: _Palet.ink),
    IlgiRengi.turkuaz: IlgiRenkCifti(dolgu: _Palet.turkuaz, ustu: _Palet.ink),
    IlgiRengi.fistik: IlgiRenkCifti(dolgu: _Palet.fistik, ustu: _Palet.ink),
    IlgiRengi.tarcin: IlgiRenkCifti(dolgu: _Palet.tarcin, ustu: _Palet.ink),
    IlgiRengi.bordo: IlgiRenkCifti(dolgu: _Palet.bordoKoyu, ustu: _Palet.beyaz),
    IlgiRengi.fusya: IlgiRenkCifti(dolgu: _Palet.fusya, ustu: _Palet.ink),
    IlgiRengi.limon: IlgiRenkCifti(dolgu: _Palet.limon, ustu: _Palet.ink),
    IlgiRengi.mandalina: IlgiRenkCifti(
      dolgu: _Palet.mandalina,
      ustu: _Palet.ink,
    ),
    IlgiRengi.civit: IlgiRenkCifti(dolgu: _Palet.civitKoyu, ustu: _Palet.beyaz),
    IlgiRengi.petrol: IlgiRenkCifti(dolgu: _Palet.petrol, ustu: _Palet.ink),
    IlgiRengi.lavanta: IlgiRenkCifti(dolgu: _Palet.lavanta, ustu: _Palet.ink),
  });

  @override
  TayfamIlgiRenkleri copyWith({Map<IlgiRengi, IlgiRenkCifti>? ciftler}) =>
      TayfamIlgiRenkleri(ciftler ?? _ciftler);

  @override
  TayfamIlgiRenkleri lerp(covariant TayfamIlgiRenkleri? other, double t) {
    if (other == null) {
      return this;
    }
    return TayfamIlgiRenkleri({
      for (final renk in IlgiRengi.values)
        renk: cift(renk)._lerp(other.cift(renk), t),
    });
  }
}

/// Ham palet. Yalnızca bu dosyada kullanılır.
abstract final class _Palet {
  // Marka ve önceki tür renkleri (ADR-0004).
  static const Color mango = Color(0xFFFFB000);
  static const Color orman = Color(0xFF2F9E5B);
  static const Color turkuaz = Color(0xFF00C2A8);
  static const Color deniz = Color(0xFF3D8BEA);
  static const Color brand = Color(0xFF5B2BE0);
  static const Color brandDark = Color(0xFFA98BFF);
  static const Color nar = Color(0xFFFF3D68);
  static const Color lavanta = Color(0xFF8A7FA8);
  // Yeni tonlar (ADR-0038).
  static const Color fistik = Color(0xFF6CC24A);
  static const Color tarcin = Color(0xFFB5764A);
  static const Color bordo = Color(0xFFA3264B);
  static const Color fusya = Color(0xFFD44CB5);
  static const Color limon = Color(0xFFD8D200);
  static const Color mandalina = Color(0xFFFF7A2F);
  static const Color civit = Color(0xFF3949AB);
  static const Color petrol = Color(0xFF2BB0E8);
  // Açık temanın koyulaştırılmış tonları (beyaz kartta ≥ 3:1).
  static const Color mangoAcik = Color(0xFFC48806);
  static const Color ormanAcik = Color(0xFF1F7A45);
  static const Color turkuazAcik = Color(0xFF009E94);
  static const Color fistikAcik = Color(0xFF51A71E);
  static const Color tarcinAcik = Color(0xFF8C5530);
  static const Color limonAcik = Color(0xFF9B9701);
  static const Color mandalinaAcik = Color(0xFFEF6C08);
  static const Color petrolAcik = Color(0xFF0B6E99);
  // Koyu temanın açılmış tonları (koyu kartta ≥ 3:1, beyaz yazı).
  static const Color bordoKoyu = Color(0xFFC23A60);
  static const Color civitKoyu = Color(0xFF5566D6);
  // Metin.
  static const Color ink = Color(0xFF1B1036);
  static const Color beyaz = Color(0xFFFFFFFF);
}
