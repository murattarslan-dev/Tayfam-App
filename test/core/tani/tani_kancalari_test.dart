import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:tayfam/core/api/http_tasima.dart';
import 'package:tayfam/core/realtime/tani_soketi.dart';
import 'package:tayfam/core/tani/tani_kaydi.dart';

import '../realtime/sahte_soket.dart';

/// Tanı kancalarının kendisi (bayrak kapalıyken de çağrılabilen kısımları).
/// Bayrağa bağlı kancalar `tani_derlemesi_test.dart`'tadır.
void main() {
  setUp(() => TaniKaydi.testteEtkin = true);
  tearDown(() {
    TaniKaydi.testteEtkin = false;
    TaniKaydi.temizle();
  });

  group('REST kaydı (HttpTasima.taniIstegi)', () {
    test('yöntem, şablon, durum, request id, problem type; gövde redakte', () {
      final yanit = http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'type': 'https://tayfam.app/problems/e2e-devices-changed',
            'request_id': 'req-123',
            'missing_device_ids': ['d1'],
          }),
        ),
        409,
        headers: {'content-type': 'application/problem+json'},
      );
      HttpTasima.taniIstegi(
        'POST',
        '/v1/direct-messages',
        {
          'recipient_user_id': 'u1',
          'envelopes': [
            {'device_id': 'd1', 'content': 'GIZLI-ZARF'},
          ],
        },
        yanit,
        Stopwatch(),
        null,
      );
      final s = TaniKaydi.satirlar(TaniTuru.rest).single;
      expect(s.etiket, 'POST');
      expect(s.metin, contains('/v1/direct-messages → 409'));
      expect(s.metin, contains('req=req-123'));
      expect(s.metin, contains('e2e-devices-changed'));
      expect(s.seviye, TaniSeviyesi.uyari);
      expect(s.ayrinti, isNot(contains('GIZLI-ZARF')));
      expect(s.ayrinti, contains('recipient_user_id'));
    });

    test('X-Request-Id başlığı; token yanıtı redakte', () {
      final yanit = http.Response(
        jsonEncode({'access_token': 'AT-GIZLI', 'refresh_token': 'RT-GIZLI'}),
        200,
        headers: {'content-type': 'application/json', 'x-request-id': 'abc-1'},
      );
      HttpTasima.taniIstegi(
        'POST',
        '/v1/auth/refresh',
        {'refresh_token': 'RT-ESKI'},
        yanit,
        null,
        null,
      );
      final s = TaniKaydi.satirlar(TaniTuru.rest).single;
      expect(s.metin, contains('req=abc-1'));
      expect(s.ayrinti, isNot(contains('GIZLI')));
      expect(s.ayrinti, isNot(contains('RT-ESKI')));
    });

    test('bağlantı hatası uyarı olarak yazılır', () {
      HttpTasima.taniIstegi('GET', '/v1/me', null, null, null, 'bağlantı yok');
      final s = TaniKaydi.satirlar(TaniTuru.rest).single;
      expect(s.metin, contains('bağlantı yok'));
      expect(s.seviye, TaniSeviyesi.uyari);
    });
  });

  group('soket kaydı (TaniSoketi)', () {
    test('bağlan, hazır, gelen/giden tür ve boyut, kapanış kodu', () async {
      late SahteSoket ic;
      final baglayici = taniBaglayici((a, b) => ic = SahteSoket(a, b));
      final soket = baglayici(
        Uri.parse('wss://api.ornek.test/v1/realtime?x=1'),
        const {'Authorization': 'Bearer GIZLI'},
      );
      final gelen = <String>[];
      soket.gelen.listen(gelen.add);
      await ic.ac();
      soket.gonder(
        jsonEncode({
          'type': 'message.send',
          'data': {'text': 'GIZLI-METIN'},
        }),
      );
      await ic.sunucuKapatti(4003);
      final satirlar = TaniKaydi.satirlar(TaniTuru.soket);
      final metinler = satirlar.map((s) => '${s.etiket} ${s.metin}').toList();
      expect(metinler.first, 'baglan /v1/realtime');
      expect(metinler, contains('hazir el sıkışma tamam'));
      expect(metinler.any((m) => m.startsWith('gelen ready (')), isTrue);
      expect(metinler.any((m) => m.startsWith('giden message.send (')), isTrue);
      expect(metinler.last, 'kapandi kod 4003');
      final hepsi = TaniKaydi.disaAktar();
      expect(hepsi, isNot(contains('GIZLI')));
      expect(gelen, hasLength(1));
    });
  });
}
