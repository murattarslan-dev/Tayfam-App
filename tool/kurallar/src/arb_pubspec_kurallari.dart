// ARB (ADR-0008) ve pubspec.yaml (ADR-0001, 0004, 0005, 0006, 0008)
// kuralları.

import 'dart:convert';

import 'package:yaml/yaml.dart';

import 'android_metinleri.dart';
import 'bulgu.dart';
import 'icu.dart';

/// Kaynak (şablon) ARB dosyası (l10n.yaml: template-arb-file).
const String sablonArb = 'lib/l10n/app_tr.arb';

/// Şablonun dili.
const String sablonDili = 'tr';

/// Uygulamanın varsayılan (cihaz dili desteklenmiyorsa kullanılan) dili
/// (ADR-0035).
const String varsayilanDil = 'en';

final RegExp _arbYolu = RegExp(
  r'^lib/l10n/app_([a-z]{2,3}(?:_[A-Z]{2})?)\.arb$',
);

/// [yol] bir dil ARB'siyse dili (`app_en.arb` → `en`); değilse `null`.
String? arbDili(String yol) => _arbYolu.firstMatch(yol)?.group(1);

/// [dil]'in ARB yolu.
String arbYolu(String dil) => 'lib/l10n/app_$dil.arb';

final RegExp _snakeCase = RegExp(r'^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$');

/// ARB kuralları. [kullanilanAdlar], lib/ altındaki koddaki (üretilmiş
/// dahil) `.ad` erişimlerindeki adlardır.
List<Bulgu> arbKurallari({
  required Map<String, String> arbDosyalari,
  required Set<String> kullanilanAdlar,
}) {
  final bulgular = <Bulgu>[];
  final yollar = arbDosyalari.keys.toList()..sort();
  for (final yol in yollar) {
    final metin = arbDosyalari[yol]!;
    final Object? belge;
    try {
      belge = jsonDecode(metin);
    } on FormatException catch (e) {
      bulgular.add(
        Bulgu(
          kural: Kurallar.arbAciklama,
          yol: yol,
          satir: 1,
          mesaj: 'ARB JSON olarak okunamadı: ${e.message}',
        ),
      );
      continue;
    }
    if (belge is! Map<String, Object?>) {
      continue;
    }
    for (final anahtar in belge.keys) {
      if (anahtar.startsWith('@')) {
        continue;
      }
      final satir = _anahtarSatiri(metin, anahtar);
      if (!_snakeCase.hasMatch(anahtar)) {
        bulgular.add(
          Bulgu(
            kural: Kurallar.arbAnahtarAdi,
            yol: yol,
            satir: satir,
            mesaj: "'$anahtar' snake_case değil (ör. etkinlik_katilim_sayisi).",
          ),
        );
      }
      if (yol != sablonArb) {
        continue;
      }
      final ek = belge['@$anahtar'];
      final aciklama = ek is Map<String, Object?> ? ek['description'] : null;
      if (aciklama is! String || aciklama.trim().isEmpty) {
        bulgular.add(
          Bulgu(
            kural: Kurallar.arbAciklama,
            yol: yol,
            satir: satir,
            mesaj:
                "'$anahtar' için @$anahtar.description yok; çevirmen için "
                'metnin ne zaman ve nerede görüldüğünü yaz.',
          ),
        );
      }
      // Push metinleri kodda değil Android string kaynağında kullanılır;
      // güncelliğini android-metinleri kuralı denetler.
      if (!kullanilanAdlar.contains(anahtar) &&
          !androidMetinAnahtari.hasMatch(anahtar)) {
        bulgular.add(
          Bulgu(
            kural: Kurallar.arbKullanilmayan,
            yol: yol,
            satir: satir,
            mesaj: "'$anahtar' kodda kullanılmıyor.",
          ),
        );
      }
    }
  }
  return bulgular;
}

/// Dil dosyalarının şablonla eşleşmesi (ADR-0035 "Denetim"): her anahtar
/// her dilde var, fazlası yok, çeviride @açıklama yok; yer tutucular,
/// plural/select argümanları ve select durumları aynı. Plural durumları
/// dile göre değişebilir (İngilizcede `one`), ama `other` zorunludur.
List<Bulgu> arbEslesmeKurallari(Map<String, String> arbDosyalari) {
  final sablonMetni = arbDosyalari[sablonArb];
  if (sablonMetni == null) {
    return const [];
  }
  final sablon = _arbOku(sablonMetni);
  if (sablon == null) {
    return const [];
  }
  final bulgular = <Bulgu>[];
  final yollar = arbDosyalari.keys.toList()..sort();
  for (final yol in yollar) {
    if (yol == sablonArb || arbDili(yol) == null) {
      continue;
    }
    final metin = arbDosyalari[yol]!;
    final ceviri = _arbOku(metin);
    if (ceviri == null) {
      continue; // JSON hatasını arb-aciklama zaten bildirir.
    }
    void ekle(String anahtar, String mesaj) => bulgular.add(
      Bulgu(
        kural: Kurallar.arbEslesme,
        yol: yol,
        satir: _anahtarSatiri(metin, anahtar),
        mesaj: mesaj,
      ),
    );
    for (final MapEntry(key: anahtar, value: deger) in sablon.entries) {
      if (anahtar.startsWith('@')) {
        continue;
      }
      final karsilik = ceviri[anahtar];
      if (karsilik is! String) {
        bulgular.add(
          Bulgu(
            kural: Kurallar.arbEslesme,
            yol: yol,
            satir: 1,
            mesaj:
                "'$anahtar' bu dilde yok; her yeni anahtar iki dosyaya "
                'birden eklenir.',
          ),
        );
        continue;
      }
      if (deger is! String) {
        continue;
      }
      final fark = _icuFarki(deger, karsilik);
      if (fark != null) {
        ekle(anahtar, "'$anahtar': $fark");
      }
    }
    for (final anahtar in ceviri.keys) {
      if (anahtar.startsWith('@@')) {
        continue;
      }
      if (anahtar.startsWith('@')) {
        ekle(
          anahtar,
          "'$anahtar': açıklama yalnızca şablonda ($sablonArb) yazılır.",
        );
      } else if (!sablon.containsKey(anahtar)) {
        ekle(anahtar, "'$anahtar' şablonda yok; önce $sablonArb'a ekle.");
      }
    }
  }
  return bulgular;
}

Map<String, Object?>? _arbOku(String metin) {
  try {
    final belge = jsonDecode(metin);
    return belge is Map<String, Object?> ? belge : null;
  } on FormatException {
    return null;
  }
}

/// İki metnin ICU yapısı arasındaki ilk fark; aynıysa `null`.
String? _icuFarki(String sablon, String ceviri) {
  final IcuOzeti a;
  final IcuOzeti b;
  try {
    a = IcuOzeti.oku(sablon);
  } on FormatException {
    return null; // Şablon hatasını gen_l10n bildirir.
  }
  try {
    b = IcuOzeti.oku(ceviri);
  } on FormatException catch (e) {
    return e.message;
  }
  final eksik = a.yerTutucular.difference(b.yerTutucular);
  final fazla = b.yerTutucular.difference(a.yerTutucular);
  if (eksik.isNotEmpty || fazla.isNotEmpty) {
    return 'yer tutucular şablonla aynı değil (eksik: '
        '${eksik.join(', ')}; fazla: ${fazla.join(', ')}).';
  }
  for (final MapEntry(key: ad, value: (tur, durumlar)) in a.secimler.entries) {
    final karsi = b.secimler[ad];
    if (karsi == null || karsi.$1 != tur) {
      return '"$ad" şablonda $tur; çeviride de $tur olmalı.';
    }
    if (tur == 'select' &&
        (durumlar.length != karsi.$2.length ||
            !durumlar.containsAll(karsi.$2))) {
      return '"$ad" select durumları şablonla aynı olmalı '
          '(${durumlar.join(', ')}).';
    }
    if (tur == 'plural' && !karsi.$2.contains('other')) {
      return '"$ad" plural\'ında other durumu yok.';
    }
  }
  for (final ad in b.secimler.keys) {
    if (!a.secimler.containsKey(ad)) {
      return '"$ad" şablonda düz yer tutucu; çeviride de öyle olmalı.';
    }
  }
  return null;
}

int _anahtarSatiri(String metin, String anahtar) {
  final i = metin.indexOf('"$anahtar"');
  if (i < 0) {
    return 1;
  }
  return '\n'.allMatches(metin.substring(0, i)).length + 1;
}

/// pubspec.yaml'da bulunmaması gereken paketler.
const Map<String, (KuralTanimi, String)> yasakPaketler = {
  'google_fonts': (Kurallar.googleFonts, 'ADR-0004 §1: font gömülüdür'),
  'shared_preferences': (Kurallar.diskeYazma, 'ADR-0006: diske içerik yok'),
  'path_provider': (Kurallar.diskeYazma, 'ADR-0006: diske içerik yok'),
  'sqflite': (Kurallar.diskeYazma, 'ADR-0006: disk önbelleği yok'),
  'hive': (Kurallar.diskeYazma, 'ADR-0006: disk önbelleği yok'),
  'hive_flutter': (Kurallar.diskeYazma, 'ADR-0006: disk önbelleği yok'),
  'isar': (Kurallar.diskeYazma, 'ADR-0006: disk önbelleği yok'),
  'drift': (Kurallar.diskeYazma, 'ADR-0006: disk önbelleği yok'),
  'sembast': (Kurallar.diskeYazma, 'ADR-0006: disk önbelleği yok'),
  'get_storage': (Kurallar.diskeYazma, 'ADR-0006: disk önbelleği yok'),
  'riverpod_generator': (Kurallar.kodUretimi, 'ADR-0001 kural 2'),
  'riverpod_annotation': (Kurallar.kodUretimi, 'ADR-0001 kural 2'),
  'build_runner': (Kurallar.kodUretimi, 'ADR-0005 §1'),
  'freezed': (Kurallar.kodUretimi, 'ADR-0005 §1'),
  'freezed_annotation': (Kurallar.kodUretimi, 'ADR-0005 §1'),
  'json_serializable': (Kurallar.kodUretimi, 'ADR-0005 §1'),
  'json_annotation': (Kurallar.kodUretimi, 'ADR-0005 §1'),
  'get_it': (Kurallar.yasakPaket, 'ADR-0001: DI Riverpod ile'),
  'provider': (Kurallar.yasakPaket, 'ADR-0001: durum Riverpod ile'),
  'bloc': (Kurallar.yasakPaket, 'ADR-0001: durum Riverpod ile'),
  'flutter_bloc': (Kurallar.yasakPaket, 'ADR-0001: durum Riverpod ile'),
  'dio': (Kurallar.yasakPaket, 'ADR-0005 §2: http paketi seçildi'),
  'easy_localization': (Kurallar.yasakPaket, 'ADR-0008: gen_l10n seçildi'),
};

const List<String> _bolumler = [
  'dependencies',
  'dev_dependencies',
  'dependency_overrides',
];

/// pubspec.yaml kuralları.
List<Bulgu> pubspecKurallari(String metin, {String yol = 'pubspec.yaml'}) {
  final bulgular = <Bulgu>[];
  final Object? belge;
  try {
    belge = loadYaml(metin);
  } on YamlException {
    return bulgular;
  }
  if (belge is! Map<Object?, Object?>) {
    return bulgular;
  }
  for (final bolum in _bolumler) {
    final paketler = belge[bolum];
    if (paketler is! Map<Object?, Object?>) {
      continue;
    }
    for (final ad in paketler.keys.whereType<String>()) {
      final yasak = yasakPaketler[ad];
      if (yasak == null) {
        continue;
      }
      final (kural, gerekce) = yasak;
      bulgular.add(
        Bulgu(
          kural: kural,
          yol: yol,
          satir: _paketSatiri(metin, ad),
          mesaj: "'$ad' ($bolum) kullanılmaz: $gerekce.",
        ),
      );
    }
  }
  return bulgular;
}

int _paketSatiri(String metin, String ad) {
  final satirlar = metin.split('\n');
  final kalip = RegExp('^\\s+${RegExp.escape(ad)}\\s*:');
  for (var i = 0; i < satirlar.length; i++) {
    if (kalip.hasMatch(satirlar[i])) {
      return i + 1;
    }
  }
  return 1;
}
