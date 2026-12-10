import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/tani/tani_bayragi.dart';
import 'package:tayfam/core/tani/tani_kaydi.dart';

void main() {
  tearDown(() {
    TaniKaydi.testteEtkin = false;
    TaniKaydi.temizle();
  });

  test('tanı kapalıyken hiçbir şey kaydedilmez', () {
    TaniKaydi.adim('x', 'y');
    TaniKaydi.durumYaz('a', 'b');
    expect(TaniKaydi.satirlar(TaniTuru.adim), isEmpty);
    expect(TaniKaydi.durum, isEmpty);
  });

  test('halka tampon tür başına kapasiteyi aşmaz, en eskisi düşer', () {
    TaniKaydi.testteEtkin = true;
    for (var i = 0; i < TaniKaydi.kapasite + 5; i++) {
      TaniKaydi.gunluk('t', 'satır $i');
    }
    final s = TaniKaydi.satirlar(TaniTuru.gunluk);
    expect(s, hasLength(TaniKaydi.kapasite));
    expect(s.first.metin, 'satır 5');
    expect(TaniKaydi.satirlar(TaniTuru.rest), isEmpty);
  });

  test('kayda giren metin redakte edilir; hata adımı tür taşır', () {
    TaniKaydi.testteEtkin = true;
    TaniKaydi.gunluk('t', 'Bearer gizli.token.degeri ali@ornek.com');
    TaniKaydi.adimHatasi('e2e.paketIsle', StateError('bozuk'));
    final g = TaniKaydi.satirlar(TaniTuru.gunluk).single.metin;
    expect(g, isNot(contains('gizli.token')));
    expect(g, isNot(contains('ali@ornek.com')));
    final a = TaniKaydi.satirlar(TaniTuru.adim).single;
    expect(a.seviye, TaniSeviyesi.hata);
    expect(a.metin, startsWith('StateError'));
  });

  test('dışa aktarım izi, durumu ve bütün türleri taşır', () {
    TaniKaydi.testteEtkin = true;
    TaniKaydi.durumYaz('push.sonKayit', 'tamam');
    TaniKaydi.ekle(TaniTuru.rest, 'GET', '/v1/me → 200');
    final metin = TaniKaydi.disaAktar(ekDurum: {'oturum': 'token=abc123'});
    expect(metin, contains(taniIzi));
    expect(metin, contains('push.sonKayit: tamam'));
    expect(metin, contains('/v1/me → 200'));
    expect(metin, isNot(contains('abc123')));
  });
}
