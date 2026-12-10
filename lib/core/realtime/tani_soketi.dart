import 'dart:async';
import 'dart:convert';

import 'package:tayfam/core/realtime/realtime_soketi.dart';
import 'package:tayfam/core/tani/redaksiyon.dart';
import 'package:tayfam/core/tani/tani_kaydi.dart';

/// Tanı derlemesinde (istemci ADR-0039 §3) bağlantıları soket kaydına
/// yazan bağlayıcı: bağlanma denemesi, el sıkışma sonucu, giden/gelen
/// çerçevenin türü (`type`), boyutu ve redakte gövdesi, kapanma kodu.
///
/// Yalnızca `if (taniEtkin)` arkasından kurulur; adres yalnızca yol
/// olarak yazılır (sorgu yok), başlıklar yazılmaz.
RealtimeBaglayici taniBaglayici(RealtimeBaglayici ic) => (adres, basliklar) {
  TaniKaydi.ekle(TaniTuru.soket, 'baglan', adres.path);
  return TaniSoketi(ic(adres, basliklar));
};

/// Bir [RealtimeSoketi]'ni saran ve olaylarını kaydeden soket.
final class TaniSoketi implements RealtimeSoketi {
  TaniSoketi(this._ic) {
    unawaited(
      _ic.hazir.then(
        (_) => TaniKaydi.ekle(TaniTuru.soket, 'hazir', 'el sıkışma tamam'),
        onError: (Object h) => TaniKaydi.ekle(
          TaniTuru.soket,
          'hazir',
          Redaksiyon.hataOzeti(h),
          seviye: TaniSeviyesi.hata,
        ),
      ),
    );
  }

  final RealtimeSoketi _ic;

  @override
  Future<void> get hazir => _ic.hazir;

  @override
  Stream<String> get gelen => _ic.gelen.transform(
    StreamTransformer<String, String>.fromHandlers(
      handleData: (c, sink) {
        cerceveKaydet('gelen', c);
        sink.add(c);
      },
      handleError: (Object h, StackTrace y, sink) {
        TaniKaydi.ekle(
          TaniTuru.soket,
          'hata',
          Redaksiyon.hataOzeti(h),
          seviye: TaniSeviyesi.hata,
        );
        sink.addError(h, y);
      },
      handleDone: (sink) {
        TaniKaydi.ekle(
          TaniTuru.soket,
          'kapandi',
          'kod ${_ic.kapanmaKodu ?? '-'}',
          seviye: TaniSeviyesi.uyari,
        );
        sink.close();
      },
    ),
  );

  @override
  void gonder(String metin) {
    cerceveKaydet('giden', metin);
    _ic.gonder(metin);
  }

  @override
  int? get kapanmaKodu => _ic.kapanmaKodu;

  @override
  Future<void> kapat(int kod) {
    TaniKaydi.ekle(TaniTuru.soket, 'kapat', 'kod $kod');
    return _ic.kapat(kod);
  }

  /// Çerçevenin türü, boyutu ve redakte gövdesi.
  static void cerceveKaydet(String yon, String cerceve) {
    var tur = '?';
    try {
      final json = jsonDecode(cerceve);
      if (json is Map<String, Object?> && json['type'] is String) {
        tur = json['type']! as String;
      }
    } on FormatException {
      tur = 'json değil';
    }
    TaniKaydi.ekle(
      TaniTuru.soket,
      yon,
      '$tur (${utf8.encode(cerceve).length} bayt)',
      ayrinti: Redaksiyon.govdeRedakte(cerceve),
    );
  }
}
