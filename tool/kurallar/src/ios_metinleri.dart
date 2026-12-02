// Push bildirimlerinin iOS metin tablosu (istemci ADR-0019, iOS notu).
//
// Uygulama kapalıyken bildirimi iOS gösterir; başlık ve gövde sunucunun
// APNs yükündeki `title-loc-key` / `loc-key` adlarıyla (`push_<tür>_title`,
// `push_<tür>_body`) uygulama paketindeki `Localizable.strings`'ten okunur
// (Tayfam-Api ADR-0019 §4). Metinlerin tek kaynağı ARB'dir: Android'deki
// gibi (`android_metinleri.dart`) bu anahtarlar her dilin ARB'sinden
// `ios/Runner/<dil>.lproj/Localizable.strings`'e buradaki üreticiyle
// yazılır ve kural betiği dosyaların güncel olduğunu denetler (ADR-0035).
//
//   dart run tool/kurallar/bin/ios_metinleri.dart

import 'android_metinleri.dart';
import 'arb_pubspec_kurallari.dart';
import 'bulgu.dart';

/// [dil] için üretilen iOS metin tablosu.
String iosMetinDosyasi(String dil) =>
    'ios/Runner/$dil.lproj/Localizable.strings';

/// [arbMetni]'ndeki ([kaynak] ARB'si) push anahtarlarından
/// `Localizable.strings`'i üretir. Anahtarlar Android'dekilerle aynıdır
/// ([androidMetinleri]) ve ada göre sıralıdır; metinler `.strings`
/// biçimine göre kaçırılır.
String iosMetinleriniUret(String arbMetni, {String kaynak = sablonArb}) {
  final metinler = androidMetinleri(arbMetni);
  final adlar = metinler.keys.toList()..sort();
  final b = StringBuffer()
    ..writeln(
      '/* ÜRETİLMİŞ: $kaynak\'den '
      'tool/kurallar/bin/ios_metinleri.dart yazar; elle düzenleme. */',
    )
    ..writeln(
      '/* Push bildirimi metinleri (Tayfam-Api ADR-0019 §4): APNs, '
      'title-loc-key / loc-key ile bu adları okur. */',
    );
  for (final ad in adlar) {
    b.writeln('"$ad" = "${iosKacir(metinler[ad]!)}";');
  }
  return b.toString();
}

/// `.strings` kaçırması: ters eğik çizgi, çift tırnak ve satır sonu.
String iosKacir(String metin) {
  final b = StringBuffer();
  for (var i = 0; i < metin.length; i++) {
    final c = metin[i];
    b.write(switch (c) {
      '\\' => r'\\',
      '"' => r'\"',
      '\n' => r'\n',
      _ => c,
    });
  }
  return b.toString();
}

/// Her dilin `Localizable.strings`'i o dilin ARB'sinden üretilenle aynı
/// mı. [arbDosyalari] yol → ARB içeriği, [mevcut] yol → var olan tablonun
/// içeriğidir.
List<Bulgu> iosMetinKurallari({
  required Map<String, String> arbDosyalari,
  required Map<String, String> mevcut,
}) => platformMetinKurallari(
  arbDosyalari: arbDosyalari,
  mevcut: mevcut,
  kural: Kurallar.iosMetinleri,
  dosya: iosMetinDosyasi,
  uret: iosMetinleriniUret,
  betik: 'ios_metinleri.dart',
);
