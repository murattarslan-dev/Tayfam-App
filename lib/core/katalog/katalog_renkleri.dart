import 'package:tayfam/core/api/gen/models.dart';
import 'package:tayfam/core/katalog/katalog.dart';
import 'package:tayfam/core/tema/tayfam_ilgi_renkleri.dart';

/// Sözleşmedeki renk anahtarı → paletteki renk (ADR-0038). Sunucunun
/// eklediği, bu sürümün bilmediği anahtar ([InterestColor.unknown]) Genel
/// rengini alır.
IlgiRengi ilgiRengi(InterestColor renk) => switch (renk) {
  InterestColor.mango => IlgiRengi.mango,
  InterestColor.orman => IlgiRengi.orman,
  InterestColor.deniz => IlgiRengi.deniz,
  InterestColor.nar => IlgiRengi.nar,
  InterestColor.mor => IlgiRengi.mor,
  InterestColor.turkuaz => IlgiRengi.turkuaz,
  InterestColor.fistik => IlgiRengi.fistik,
  InterestColor.tarcin => IlgiRengi.tarcin,
  InterestColor.bordo => IlgiRengi.bordo,
  InterestColor.fusya => IlgiRengi.fusya,
  InterestColor.limon => IlgiRengi.limon,
  InterestColor.mandalina => IlgiRengi.mandalina,
  InterestColor.civit => IlgiRengi.civit,
  InterestColor.petrol => IlgiRengi.petrol,
  InterestColor.lavanta => IlgiRengi.lavanta,
  InterestColor.unknown => IlgiRengi.genel,
};

/// [anahtar] ilgi alanının rengi: katalogdaki `color` anahtarından.
/// Katalog gelmediyse ya da ilgi alanı katalogda yoksa Genel.
IlgiRengi ilgiAlaniRengi(Katalog? katalog, String anahtar) {
  final ilgi = katalog?.ilgiAlani(anahtar);
  return ilgi == null ? IlgiRengi.genel : ilgiRengi(ilgi.color);
}

/// Bir etkinlik türünün rengi: ana ilgi alanının (ilk ilgi alanı) rengi
/// (ADR-0038; PS kararı 2026-12-07). Türün kendi rengi yoktur. İlgi alanı
/// bilinmiyorsa Genel.
IlgiRengi turRengi(Katalog? katalog, Iterable<String> ilgiAlanlari) {
  final ana = ilgiAlanlari.firstOrNull;
  return ana == null ? IlgiRengi.genel : ilgiAlaniRengi(katalog, ana);
}
