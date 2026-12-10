import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/e2e/signal/signal_motoru.dart';
import 'package:tayfam/core/tani/tani_bayragi.dart';
import 'package:tayfam/core/tani/tani_kaydi.dart';

import '../e2e/sahte_e2e_istemcisi.dart';
import '../e2e/sahte_e2e_sunucu.dart';

const String _ali = '5e6f7081-0000-4000-8000-0000000000a1';
const String _ayse = '5e6f7081-0000-4000-8000-0000000000a2';

/// Tanı derlemesinin kancaları (istemci ADR-0039). Yalnızca
/// `flutter test --dart-define=TAYFAM_TANI=true` ile çalışır; bayraksız
/// koşuda (üretim davranışı) atlanır.
void main() {
  tearDown(TaniKaydi.temizle);

  test(
    'birebir gönderim adımları ve paketIsle hatasının aşaması kaydedilir',
    () async {
      final s = SahteE2eSunucu();
      final a = SahteE2eIstemcisi(s, _ali, tohum: 1);
      final b = SahteE2eIstemcisi(s, _ayse, tohum: 50);
      await a.hazirla();
      await b.hazirla();
      a.motor.sonrakiHata = SignalHatasiTuru.gecersizAnahtar;
      await expectLater(a.gonder(_ayse, 'Merhaba'), throwsA(anything));
      final adimlar = TaniKaydi.satirlar(TaniTuru.adim);
      final adlar = adimlar.map((x) => x.etiket).toList();
      expect(adlar, contains('dm.gonder'));
      expect(adlar, contains('e2e.ListDevices'));
      expect(adlar, contains('e2e.paketCek'));
      final hata = adimlar.firstWhere(
        (x) => x.etiket.startsWith('e2e.paketIsle.motor'),
      );
      expect(hata.seviye, TaniSeviyesi.hata);
      expect(hata.metin, contains('SignalHatasi'));
      expect(TaniKaydi.disaAktar(), isNot(contains('Merhaba')));

      // Hata geçince gönderim tamamlanır; POST adımı görünür.
      await a.gonder(_ayse, 'İkinci');
      final son = TaniKaydi.satirlar(TaniTuru.adim).map((x) => x.metin);
      expect(son, contains('POST tamam'));
    },
    skip: !taniEtkin,
  );
}
