// Push bildirimlerinin Android string kaynakları (istemci ADR-0019 §4).
//
// FCM bildirimi uygulama kapalıyken Android gösterir; başlık ve gövde
// sunucunun gönderdiği `title_loc_key` / `body_loc_key` adlarıyla
// (`push_<tür>_title`, `push_<tür>_body`) uygulamanın string
// kaynaklarından okunur (Tayfam-Api ADR-0019 §4). Metinlerin tek kaynağı
// ARB'dir: bu anahtarlar her dilin ARB'sinden o dilin string kaynağına
// buradaki üreticiyle yazılır ve kural betiği dosyaların güncel olduğunu
// denetler. Varsayılan dil İngilizcedir (ADR-0035): `values/` İngilizce,
// `values-tr/` Türkçe; cihaz dili Türkçe değilse Android `values/`'u okur.
//
//   dart run tool/kurallar/bin/android_metinleri.dart

import 'dart:convert';

import 'arb_pubspec_kurallari.dart';
import 'bulgu.dart';

/// [dil] için üretilen Android string kaynağı: varsayılan dil `values/`,
/// diğerleri `values-<dil>/`.
String androidMetinDosyasi(String dil) =>
    'android/app/src/main/res/values${dil == varsayilanDil ? '' : '-$dil'}'
    '/strings.xml';

/// ARB'de Android'e giden anahtarlar: `push_<tür>_title|body`.
final RegExp androidMetinAnahtari = RegExp(r'^push_[a-z0-9_]+_(?:title|body)$');

/// [arbMetni]'ndeki ([kaynak] ARB'si) push anahtarlarından `strings.xml`'i
/// üretir. Anahtarlar ada göre sıralıdır; metinler Android kaynak
/// biçimine göre kaçırılır.
String androidMetinleriniUret(String arbMetni, {String kaynak = sablonArb}) {
  final metinler = androidMetinleri(arbMetni);
  final adlar = metinler.keys.toList()..sort();
  final b = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="utf-8"?>')
    ..writeln(
      '<!-- ÜRETİLMİŞ: $kaynak\'den '
      'tool/kurallar/bin/android_metinleri.dart yazar; elle düzenleme. -->',
    )
    ..writeln(
      '<!-- Push bildirimi metinleri (Tayfam-Api ADR-0019 §4): FCM, '
      'title_loc_key / body_loc_key ile bu adları okur. -->',
    )
    ..writeln('<resources>');
  for (final ad in adlar) {
    final metin = androidKacir(metinler[ad]!);
    b.writeln('    <string name="$ad">$metin</string>');
  }
  b.writeln('</resources>');
  return b.toString();
}

/// [arbMetni]'ndeki Android'e giden anahtarlar ve metinleri. ARB
/// okunamazsa boş.
Map<String, String> androidMetinleri(String arbMetni) {
  final Object? belge;
  try {
    belge = jsonDecode(arbMetni);
  } on FormatException {
    return const {};
  }
  return {
    if (belge is Map<String, Object?>)
      for (final MapEntry(:key, :value) in belge.entries)
        if (androidMetinAnahtari.hasMatch(key) && value is String) key: value,
  };
}

/// Android string kaynağı kaçırması: XML karakterleri, tırnaklar, ters
/// eğik çizgi ve baştaki `@` / `?`.
String androidKacir(String metin) {
  final b = StringBuffer();
  for (var i = 0; i < metin.length; i++) {
    final c = metin[i];
    b.write(switch (c) {
      '&' => '&amp;',
      '<' => '&lt;',
      '>' => '&gt;',
      '\\' => r'\\',
      "'" => r"\'",
      '"' => r'\"',
      '\n' => r'\n',
      '@' || '?' when i == 0 => '\\$c',
      _ => c,
    });
  }
  return b.toString();
}

/// Her dilin `strings.xml`'i o dilin ARB'sinden üretilenle aynı mı.
/// [arbDosyalari] yol → ARB içeriği, [mevcut] yol → var olan string
/// kaynağının içeriğidir.
List<Bulgu> androidMetinKurallari({
  required Map<String, String> arbDosyalari,
  required Map<String, String> mevcut,
}) => platformMetinKurallari(
  arbDosyalari: arbDosyalari,
  mevcut: mevcut,
  kural: Kurallar.androidMetinleri,
  dosya: androidMetinDosyasi,
  uret: androidMetinleriniUret,
  betik: 'android_metinleri.dart',
);

/// Android ve iOS push metin kurallarının ortak gövdesi.
List<Bulgu> platformMetinKurallari({
  required Map<String, String> arbDosyalari,
  required Map<String, String> mevcut,
  required KuralTanimi kural,
  required String Function(String dil) dosya,
  required String Function(String arbMetni, {String kaynak}) uret,
  required String betik,
}) {
  final bulgular = <Bulgu>[];
  final yollar = arbDosyalari.keys.toList()..sort();
  for (final yol in yollar) {
    final dil = arbDili(yol);
    if (dil == null) continue;
    final arbMetni = arbDosyalari[yol]!;
    final hedef = dosya(dil);
    final varOlan = mevcut[hedef];
    if (varOlan == null && androidMetinleri(arbMetni).isEmpty) continue;
    if (varOlan == uret(arbMetni, kaynak: yol)) continue;
    bulgular.add(
      Bulgu(
        kural: kural,
        yol: hedef,
        satir: 1,
        mesaj: varOlan == null
            ? 'Dosya yok; "dart run tool/kurallar/bin/$betik" ile üret.'
            : '$yol\'deki push metinleriyle aynı değil; '
                  '"dart run tool/kurallar/bin/$betik" ile yeniden üret.',
      ),
    );
  }
  return bulgular;
}
