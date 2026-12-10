import 'package:tayfam/core/api/api_hatalari.dart';
import 'package:tayfam/core/api/gen/apis/direct_messages_api.dart';
import 'package:tayfam/core/api/gen/models.dart';
import 'package:tayfam/core/api/gen/problem_type.dart';
import 'package:tayfam/core/api/gen/transport.dart';
import 'package:tayfam/core/e2e/mesaj/birebir_icerik.dart';
import 'package:tayfam/core/e2e/mesaj/dolgu.dart';
import 'package:tayfam/core/e2e/mesaj/e2e_oturumlari.dart';
import 'package:tayfam/core/tani/tani_bayragi.dart';
import 'package:tayfam/core/tani/tani_kaydi.dart';

/// Uçtan uca şifreli birebir mesaj gönderimi (ADR-0020 "Gönderim").
///
/// 1. Alıcının ve kendi diğer cihazlarımızın listesi (bellek önbelleği).
/// 2. Oturumu olmayan cihazlar için ön anahtar paketi çekilir.
/// 3. Her cihaz için adres kilidi altında şifrelenir, oturum depoya yazılır.
/// 4. `POST /v1/direct-messages` (`envelopes`), yalnızca REST.
/// 5. `e2e-devices-changed`: listeler tazelenir (eskimiş cihazların
///    oturumu silinir, eksikler için paket çekilir) ve **aynı**
///    `client_request_id` ile en çok [enCokTekrar] kez yeniden denenir.
///
/// Düz metin yalnızca bellektedir; şifreleme gönderim anında yapılır
/// (çevrimdışı kuyruk düz metni bellekte tutar).
final class E2eGonderici {
  E2eGonderici({
    required this.oturumlar,
    required ApiTransport api,
    required this.kullaniciKimligi,
    required this.cihazKimligi,
    this.yayin,
  }) : _api = DirectMessagesApi(api);

  /// `e2e-devices-changed` sonrası en çok yeniden deneme.
  static const int enCokTekrar = 3;

  final E2eOturumlari oturumlar;
  final DirectMessagesApi _api;

  /// Oturumun kullanıcı kimliği.
  final Future<String> Function() kullaniciKimligi;

  /// Bu cihazın sunucudaki kimliği; kayıtlı değilse `null`.
  final String? Function() cihazKimligi;

  /// Gönderilen mesajın geçmiş arşivine yazılması için yayın (E3).
  final E2eMesajYayini? yayin;

  /// [aliciId]'ye [icerik]'i şifreli gönderir. Fotoğrafta [ekUploadId]
  /// şifreli ekin hazır `dm_attachment` yüklemesidir (zarftaki kimlikle
  /// aynı; ADR-0028 §4). Başarıda sunucunun yazdığı mesaj ve gönderilen
  /// içerik döner.
  Future<(DirectMessageSent, CozulmusBirebirMesaj)> gonder({
    required String aliciId,
    required BirebirIcerik icerik,
    required String istekKimligi,
  }) async {
    if (!taniEtkin) {
      return _gonder(
        aliciId: aliciId,
        icerik: icerik,
        istekKimligi: istekKimligi,
      );
    }
    TaniKaydi.adim('dm.gonder', 'başladı (${icerik.runtimeType})');
    try {
      final sonuc = await _gonder(
        aliciId: aliciId,
        icerik: icerik,
        istekKimligi: istekKimligi,
      );
      TaniKaydi.adim('dm.gonder', 'POST tamam');
      return sonuc;
    } catch (h, y) {
      TaniKaydi.adimHatasi('dm.gonder', h, y);
      rethrow;
    }
  }

  Future<(DirectMessageSent, CozulmusBirebirMesaj)> _gonder({
    required String aliciId,
    required BirebirIcerik icerik,
    required String istekKimligi,
  }) async {
    final benId = await kullaniciKimligi();
    final kendi = cihazKimligi();
    if (kendi == null) throw const E2eHazirDegil();
    final ekUploadId = switch (icerik) {
      FotografIcerigi(:final ek) => ek.uploadId,
      _ => null,
    };
    final duz = zarfIcerigiKodla(icerik);
    var tazele = false;
    for (var deneme = 0; ; deneme++) {
      var alicilar = await oturumlar.cihazlar(aliciId, tazele: tazele);
      if (alicilar.isEmpty && !tazele) {
        // Önbellekteki boş liste eskimiş olabilir: alıcı cihazını sonradan
        // kaydetmiş olabilir (ör. uygulamayı yeni kurdu). Hata vermeden önce
        // sunucudan bir kez tazelenir; yoksa "Tekrar dene" uygulama yeniden
        // açılana kadar hep aynı hatayı verir (T-73).
        alicilar = await oturumlar.cihazlar(aliciId, tazele: true);
      }
      if (alicilar.isEmpty) {
        throw const ApiProblem(
          type: ProblemType.e2eRecipientUnavailable,
          status: 409,
        );
      }
      final benimkiler = await oturumlar.cihazlar(benId, tazele: tazele);
      final hedefler = <ZarfHedefi>[
        for (final c in alicilar) (kullaniciId: aliciId, cihaz: c),
        for (final c in benimkiler)
          if (c.id != kendi) (kullaniciId: benId, cihaz: c),
      ];
      if (taniEtkin) {
        TaniKaydi.adim(
          'dm.hedefler',
          'deneme $deneme: ${alicilar.length} alıcı, '
              '${hedefler.length - alicilar.length} kendi cihazı',
        );
      }
      await oturumlar.oturumlariKur(hedefler);
      final zarflar = <OutgoingEnvelope>[
        for (final h in hedefler) await oturumlar.sifrele(h, duz),
      ];
      if (taniEtkin) TaniKaydi.adim('dm.POST', '${zarflar.length} zarf');
      try {
        final sonuc = await _api.sendDirectMessage(
          body: DirectMessageCreateRequest(
            recipientUserId: aliciId,
            envelopes: zarflar,
            clientRequestId: istekKimligi,
            attachmentUploadId: ekUploadId,
          ),
        );
        final gonderilen = CozulmusBirebirMesaj(
          mesajId: sonuc.message.id,
          konusmaId: sonuc.message.conversationId,
          gonderenKullaniciId: benId,
          icerik: icerik,
          olusturma: sonuc.message.createdAt,
          kaynak: CozulmusMesajKaynagi.gonderildi,
        );
        yayin?.yay(gonderilen);
        return (sonuc, gonderilen);
      } on ApiProblem catch (hata) {
        if (taniEtkin) TaniKaydi.adimHatasi('dm.POST', hata);
        if (hata.type != ProblemType.e2eDevicesChanged ||
            deneme >= enCokTekrar) {
          rethrow;
        }
        tazele = true;
      }
    }
  }
}
