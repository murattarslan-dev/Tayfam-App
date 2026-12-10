import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import 'package:tayfam/core/tani/redaksiyon.dart';
import 'package:tayfam/core/tani/tani_bayragi.dart';

/// Tanı kaydının türü (tanı ekranının sekmeleri; istemci ADR-0039 §3).
enum TaniTuru {
  /// Dart günlükleri (`developer.log` altyapısı, `debugPrint`, yakalanmamış
  /// hatalar) ve logcat dökümü dışındaki satırlar.
  gunluk,

  /// REST istekleri (`HttpTasima`).
  rest,

  /// WebSocket olayları (`core/realtime/`).
  soket,

  /// E2E ve push adım günlüğü.
  adim,
}

/// Satırın önemi.
enum TaniSeviyesi { bilgi, uyari, hata }

/// Tek bir tanı satırı. [metin] ve [ayrinti] kayda girmeden önce redakte
/// edilmiştir.
@immutable
final class TaniSatiri {
  const TaniSatiri({
    required this.zaman,
    required this.tur,
    required this.seviye,
    required this.etiket,
    required this.metin,
    this.ayrinti,
  });

  final DateTime zaman;
  final TaniTuru tur;
  final TaniSeviyesi seviye;

  /// Kaynak (ör. `tayfam.api`, `e2e.paketIsle`).
  final String etiket;

  /// Tek satırlık özet.
  final String metin;

  /// Çok satırlı ayrıntı (redakte istek/yanıt gövdesi); yoksa `null`.
  final String? ayrinti;

  /// Dışa aktarılan biçim.
  String disaAktar() {
    final s = zaman.toIso8601String();
    final seviye = switch (this.seviye) {
      TaniSeviyesi.bilgi => 'I',
      TaniSeviyesi.uyari => 'W',
      TaniSeviyesi.hata => 'E',
    };
    final a = ayrinti;
    return a == null || a.isEmpty
        ? '$s $seviye [$etiket] $metin'
        : '$s $seviye [$etiket] $metin\n    $a';
  }
}

/// Tanı kayıtlarının bellekteki halka tamponu (istemci ADR-0039 §5).
///
/// - Yalnızca bellektedir; diske, analitiğe, hata raporuna gitmez.
/// - Tür başına en çok [kapasite] satır; dolunca en eskisi düşer.
/// - Bütün yazma yöntemleri [taniEtkin] `false` iken hiçbir şey yapmaz;
///   çağıranlar da çağrıyı `if (taniEtkin)` arkasına koyar ki üretim
///   derlemesinde kod ve metinler ağaçtan atılsın.
/// - Kayda giren her metin önce [Redaksiyon]'dan geçer.
///
/// Uygulamanın her yerinden (provider'ı olmayan `HttpTasima`, Signal
/// oturumları) yazılabilmesi için statiktir; testler [temizle] çağırır.
abstract final class TaniKaydi {
  /// Tür başına en çok satır.
  static const int kapasite = 2000;

  static final Map<TaniTuru, ListQueue<TaniSatiri>> _tamponlar = {
    for (final t in TaniTuru.values) t: ListQueue<TaniSatiri>(),
  };

  /// Durum sekmesinin anahtar → değer alanları (ör. son push kaydı
  /// sonucu). Değerler redaktedir.
  static final SplayTreeMap<String, String> _durum =
      SplayTreeMap<String, String>();

  static final StreamController<TaniTuru?> _degisti =
      StreamController<TaniTuru?>.broadcast(sync: true);

  /// Testlerde yazma bayraktan bağımsız açılabilir.
  @visibleForTesting
  static bool testteEtkin = false;

  static bool get _etkin => taniEtkin || testteEtkin;

  /// Saat (testler değiştirir).
  @visibleForTesting
  static DateTime Function() saat = DateTime.now;

  /// Bir tür değiştikçe o tür; durum değiştikçe `null`.
  static Stream<TaniTuru?> get degisti => _degisti.stream;

  /// [tur]'ün satırları, eskiden yeniye.
  static List<TaniSatiri> satirlar(TaniTuru tur) =>
      List.unmodifiable(_tamponlar[tur]!);

  /// Durum alanları, anahtara göre sıralı.
  static Map<String, String> get durum => Map.unmodifiable(_durum);

  /// Bir satır ekler. [metin] ve [ayrinti] burada da serbest metin
  /// redaksiyonundan geçer (çağıran zaten redakte etmiş olsa bile).
  static void ekle(
    TaniTuru tur,
    String etiket,
    String metin, {
    TaniSeviyesi seviye = TaniSeviyesi.bilgi,
    String? ayrinti,
  }) {
    if (!_etkin) return;
    final tampon = _tamponlar[tur]!;
    tampon.addLast(
      TaniSatiri(
        zaman: saat(),
        tur: tur,
        seviye: seviye,
        etiket: etiket,
        metin: Redaksiyon.metinRedakte(metin),
        ayrinti: ayrinti,
      ),
    );
    while (tampon.length > kapasite) {
      tampon.removeFirst();
    }
    if (_degisti.hasListener) _degisti.add(tur);
  }

  /// Dart günlüğü satırı.
  static void gunluk(
    String etiket,
    String metin, {
    TaniSeviyesi seviye = TaniSeviyesi.bilgi,
  }) => ekle(TaniTuru.gunluk, etiket, metin, seviye: seviye);

  /// Adım günlüğü: başarılı adım.
  static void adim(String ad, [String ayrinti = '']) =>
      ekle(TaniTuru.adim, ad, ayrinti.isEmpty ? 'tamam' : ayrinti);

  /// Adım günlüğü: başarısız adım; hata türü ve redakte mesajı.
  static void adimHatasi(String ad, Object hata, [StackTrace? yigin]) => ekle(
    TaniTuru.adim,
    ad,
    Redaksiyon.hataOzeti(hata),
    seviye: TaniSeviyesi.hata,
    ayrinti: yigin == null ? null : _yiginOzeti(yigin),
  );

  /// Durum alanını yazar.
  static void durumYaz(String anahtar, String deger) {
    if (!_etkin) return;
    _durum[anahtar] = Redaksiyon.metinRedakte(deger);
    if (_degisti.hasListener) _degisti.add(null);
  }

  /// Yığının ilk 8 çerçevesi (dosya ve satır; değer içermez).
  static String _yiginOzeti(StackTrace yigin) {
    final satirlar = yigin.toString().split('\n');
    return satirlar.take(8).join('\n    ');
  }

  /// Bütün kayıtları ve durumu siler.
  static void temizle() {
    for (final t in _tamponlar.values) {
      t.clear();
    }
    _durum.clear();
    if (_degisti.hasListener) _degisti.add(null);
  }

  /// Bütün türlerin ve durumun redakte dışa aktarımı.
  /// [ekDurum] ekranda anlık hesaplanan durum alanlarıdır (redakte
  /// edilerek yazılır).
  static String disaAktar({Map<String, String> ekDurum = const {}}) {
    final b = StringBuffer()
      ..writeln('# $taniIzi')
      ..writeln('# ${saat().toIso8601String()}')
      ..writeln('## durum');
    final hepsi = {...ekDurum, ..._durum};
    for (final MapEntry(:key, :value) in hepsi.entries) {
      b.writeln('$key: ${Redaksiyon.metinRedakte(value)}');
    }
    for (final t in TaniTuru.values) {
      b.writeln('## ${t.name}');
      for (final s in _tamponlar[t]!) {
        b.writeln(s.disaAktar());
      }
    }
    return b.toString();
  }
}
