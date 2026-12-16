import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/api/gen/problem_type.dart';
import 'package:tayfam/core/ceviri/dil_tercihi.dart';
import 'package:tayfam/core/medya/jpeg.dart';
import 'package:tayfam/core/surum/guncelleme.dart';
import 'package:tayfam/core/surum/yeni_surum_karti.dart';
import 'package:tayfam/core/tema/tema_tercihi.dart';
import 'package:tayfam/features/profil/presentation/gorunurluk_satiri.dart';
import 'package:tayfam/features/profil/presentation/hesabi_sil_ekrani.dart';
import 'package:tayfam/features/profil/presentation/oturumlar_ekrani.dart';
import 'package:tayfam/features/profil/presentation/profil_ekrani.dart';

import '../../core/medya/sahteler.dart';
import '../../yardimcilar.dart';
import '../arkadas/sahteler.dart' show arkadasTasimasi;
import '../tayfa/sahteler.dart' show SahteTayfaTasima;
import 'sahteler.dart';

/// Ekran testinin sahte bağımlılıkları.
final class _Ortam {
  _Ortam([Map<String, Object? Function()> yanitlar = const {}, this.arkadas])
    : tasima = SahteTasima(profilYanitlari(yanitlar));

  final SahteTasima tasima;

  /// Arkadaşlık uçlarının (kendi kişi profilin dahil) sahte taşıması.
  final SahteTayfaTasima? arkadas;
  final SahteOturum sahteOturum = SahteOturum();
  final SahteGoogle google = SahteGoogle(sonuc: ornekKimlik);
  final SahteAcici acici = SahteAcici();
  final SahtePaylasici paylasici = SahtePaylasici();
  SahteProfilMagazasi magaza = SahteProfilMagazasi();
  final BellekTemaTercihiDeposu tema = BellekTemaTercihiDeposu();
  final BellekDilTercihiDeposu dil = BellekDilTercihiDeposu();

  Future<void> ac(
    WidgetTester tester,
    Widget ekran, {
    ThemeMode themeMode = ThemeMode.light,
    List<Override> ek = const [],
    Locale locale = testDili,
  }) async {
    await sahteOturum.store.oturumAc(oturum());
    await widgetAc(
      tester,
      ekran,
      themeMode: themeMode,
      locale: locale,
      tayfa: [
        ...tayfaOverridelari(paylasici: paylasici),
        ...profilOverridelari(
          tasima: tasima,
          oturum: sahteOturum,
          arkadas: arkadas,
          google: google,
          acici: acici,
          tema: tema,
          dil: dil,
          magaza: magaza,
        ),
        ...ek,
      ],
    );
  }
}

Finder _metin(String anahtar) => find.text(arbMetni(anahtar));

final Finder _avatarDugmesi = find.byKey(
  const ValueKey('profil-avatar-dugmesi'),
);

Future<void> _kaydirVeDokun(WidgetTester tester, Finder hedef) async {
  await tester.scrollUntilVisible(
    hedef,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(hedef);
  await tester.pumpAndSettle();
  await tester.tap(hedef);
  await tester.pumpAndSettle();
}

void main() {
  for (final mod in [ThemeMode.light, ThemeMode.dark]) {
    group('İngilizce, ${mod.name} tema, 2× yazı, 320 dp (ADR-0035)', () {
      Finder en(String anahtar) => find.text(arbMetni(anahtar, dil: 'en'));

      testWidgets('profil ekranı taşmıyor, dil seçici İngilizce', (
        tester,
      ) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam().ac(
          tester,
          const ProfilEkrani(),
          themeMode: mod,
          locale: const Locale('en'),
        );

        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          en('profil_dil_sistem'),
          200,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 100,
        );
        expect(en('profil_dil_baslik'), findsOneWidget);
        expect(en('profil_dil_en'), findsOneWidget);
        await tester.scrollUntilVisible(
          en('profil_hesabi_sil'),
          200,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 100,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('hesap silme ekranı taşmıyor', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam().ac(
          tester,
          const HesabiSilEkrani(),
          themeMode: mod,
          locale: const Locale('en'),
        );
        expect(tester.takeException(), isNull);
        expect(en('profil_sil_baslik'), findsWidgets);
      });
    });

    group('${mod.name} tema, 2× yazı, 320 dp', () {
      testWidgets('profil ekranı taşmıyor', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam().ac(tester, const ProfilEkrani(), themeMode: mod);

        expect(tester.takeException(), isNull);
        expect(find.text(ornekKod), findsOneWidget);
        // 2× yazıda sayfa uzun (Gizlilik'te üç anahtar, ADR-0027).
        await tester.scrollUntilVisible(
          _metin('profil_hesabi_sil'),
          200,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 100,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('fotoğraf alttan sayfası taşmıyor', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        final o = _Ortam({
          hesapYolu: () => {...hesapJson(), 'avatar_upload_id': ornekUploadId},
        });
        await o.ac(
          tester,
          const ProfilEkrani(),
          themeMode: mod,
          ek: medyaOverridelari(
            tasima: o.tasima,
            linkIsteyici: (idler) async => [],
          ),
        );

        await tester.tap(_avatarDugmesi);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_metin('medya_fotograf_kaldir'), findsOneWidget);
      });

      testWidgets('görünürlük alttan sayfası taşmıyor', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam().ac(tester, const ProfilEkrani(), themeMode: mod);

        await _kaydirVeDokun(tester, _metin('profil_gorunurluk_tayfa'));
        expect(tester.takeException(), isNull);
        expect(_metin('profil_gorunurluk_soru'), findsOneWidget);
      });

      testWidgets('veri indirme kısayolu ve hesap silme düğmesi taşmıyor', (
        tester,
      ) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam().ac(tester, const HesabiSilEkrani(), themeMode: mod);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          _metin('profil_sil_verileri_indir'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
        expect(_metin('profil_sil_verileri_indir'), findsOneWidget);
        expect(_metin('profil_sil_dugme'), findsOneWidget);
      });

      testWidgets('uzun kendi adı taşmıyor', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam({
          hesapYolu: () => hesapJson(ad: 'Deniz Örnekoğlu Uzunsoyadlıgiller'),
        }).ac(tester, const ProfilEkrani(), themeMode: mod);

        expect(tester.takeException(), isNull);
        expect(find.text('Deniz Örnekoğlu Uzunsoyadlıgiller'), findsOneWidget);
      });

      testWidgets('oturumlar ekranı taşmıyor', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam().ac(tester, const OturumlarEkrani(), themeMode: mod);

        expect(tester.takeException(), isNull);
        expect(_metin('profil_oturum_bu_cihaz'), findsOneWidget);
        await tester.scrollUntilVisible(
          _metin('profil_diger_cihazlardan_cik'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('hesap silme ekranı taşmıyor', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam().ac(tester, const HesabiSilEkrani(), themeMode: mod);

        expect(tester.takeException(), isNull);
        expect(_metin('profil_sil_madde_icerik'), findsOneWidget);
      });
    });
  }

  group('avatar (ADR-0021)', () {
    testWidgets('fotoğraf seçilince yüklenip avatar yapılıyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam({
        'PUT /v1/me/avatar': () => {'avatar_upload_id': ornekUploadId},
      });
      yuklemeYanitlariEkle(o.tasima);
      final k = ornekJpeg();
      await o.ac(
        tester,
        const ProfilEkrani(),
        ek: medyaOverridelari(
          tasima: o.tasima,
          secici: SahteSecici([k]),
          kodlayici: SahteKodlayici(
            kaynak: k,
            kaynakOlcusu: const JpegOlculeri(3024, 4032),
          ),
          linkIsteyici: (idler) async => [],
        ),
      );

      // Fotoğraf yokken sayfada "Fotoğrafı kaldır" yok.
      await tester.tap(_avatarDugmesi);
      await tester.pumpAndSettle();
      expect(_metin('medya_fotograf_kaldir'), findsNothing);
      await tester.tap(_metin('medya_kaynak_kamera'));
      await tester.pumpAndSettle();

      expect(o.tasima.sayi('POST', '/v1/uploads'), 1);
      expect(o.tasima.sayi('PUT', '/v1/me/avatar'), 1);
      expect(_metin('profil_avatar_kaydedildi'), findsOneWidget);

      // Artık fotoğraf var: sayfada "Fotoğrafı kaldır" görünür.
      await tester.tap(_avatarDugmesi);
      await tester.pumpAndSettle();
      expect(_metin('medya_fotograf_kaldir'), findsOneWidget);
    });

    testWidgets('avatar kaldırılıyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam({
        hesapYolu: () => {...hesapJson(), 'avatar_upload_id': ornekUploadId},
        'DELETE /v1/me/avatar': () => null,
      });
      await o.ac(
        tester,
        const ProfilEkrani(),
        ek: medyaOverridelari(
          tasima: o.tasima,
          linkIsteyici: (idler) async => [],
        ),
      );

      await tester.tap(_avatarDugmesi);
      await tester.pumpAndSettle();
      await tester.tap(_metin('medya_fotograf_kaldir'));
      await tester.pumpAndSettle();
      expect(o.tasima.sayi('DELETE', '/v1/me/avatar'), 1);
      expect(_metin('profil_avatar_kaldirildi'), findsOneWidget);
    });
  });

  group('profil ekranı', () {
    testWidgets('mağazada yeni sürüm varsa kart en üstte, kapatılabilir '
        '(T-67)', (tester) async {
      final depo = BellekYeniSurumKartiDeposu();
      await _Ortam().ac(
        tester,
        const ProfilEkrani(),
        ek: [
          surumDenetleyiciProvider.overrideWithValue(
            SahteSurumDenetleyici(yeniSurum: '0.9.0'),
          ),
          yeniSurumKartiDeposuProvider.overrideWithValue(depo),
        ],
      );

      final baslik = _metin('hesap_yeni_surum_baslik');
      expect(baslik, findsOneWidget);
      // Kart referans kodu kartının üstünde.
      expect(
        tester.getTopLeft(baslik).dy,
        lessThan(tester.getTopLeft(find.text(ornekKod)).dy),
      );
      await tester.tap(_metin('hesap_yeni_surum_simdi_degil'));
      await tester.pumpAndSettle();
      expect(baslik, findsNothing);
      expect(depo.kayit, '0.9.0');
    });

    testWidgets('yeni sürüm yoksa kart yok', (tester) async {
      await _Ortam().ac(tester, const ProfilEkrani());
      expect(_metin('hesap_yeni_surum_baslik'), findsNothing);
    });

    testWidgets('kendi adın hesaptan (`GET /v1/me/account`) gösteriliyor', (
      tester,
    ) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      expect(find.byKey(const ValueKey('profil-kendi-adi')), findsOneWidget);
      expect(find.text('Deniz Örnek'), findsOneWidget);
      // Ad profil ucundan (`self`) değil, hesaptan gelir.
      expect(o.tasima.sayi('GET', '/v1/users/{user_id}/profile'), 0);
    });

    testWidgets('kod kopyalanıyor ve link paylaşılıyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      await tester.ensureVisible(_metin('profil_referans_kopyala'));
      await tester.pumpAndSettle();
      await tester.tap(_metin('profil_referans_kopyala'));
      await tester.pumpAndSettle();
      expect(o.paylasici.kopyalanan, [ornekKod]);
      expect(_metin('profil_referans_kopyalandi'), findsOneWidget);

      await tester.ensureVisible(_metin('profil_referans_paylas'));
      await tester.pumpAndSettle();
      await tester.tap(_metin('profil_referans_paylas'));
      await tester.pumpAndSettle();
      expect(o.paylasici.paylasilan.single, contains('https://tayfam.app/r/'));
    });

    testWidgets('uygulamaya davet referans linkiyle paylaşılıyor', (
      tester,
    ) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_uygulama_davet'));
      final metin = o.paylasici.paylasilan.single;
      expect(metin, contains('https://tayfam.app/r/'));
      final giris = arbMetni('profil_uygulama_davet_metni').split('{link}');
      expect(metin, startsWith(giris.first));
    });

    testWidgets('bizi değerlendir mağaza sayfasını açıyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_bizi_degerlendir'));
      expect(o.magaza.sayfa, 1);
    });

    testWidgets('mağaza açılamazsa kısa bildirim gösteriliyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam()..magaza = SahteProfilMagazasi(hatali: true);
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_bizi_degerlendir'));
      expect(_metin('profil_magaza_acilamadi'), findsOneWidget);
    });

    testWidgets('mağaza sayfası açılamayan platformda satır yok', (
      tester,
    ) async {
      ekranBoyutu(tester);
      final o = _Ortam()..magaza = SahteProfilMagazasi(sayfaAcilabilir: false);
      await o.ac(tester, const ProfilEkrani());

      await tester.scrollUntilVisible(
        _metin('profil_uygulama_davet'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_metin('profil_bizi_degerlendir'), findsNothing);
    });

    testWidgets('görünürlük çipten alttan sayfayla değiştiriliyor', (
      tester,
    ) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      // Çip şu anki seçimin adını gösterir.
      await _kaydirVeDokun(tester, _metin('profil_gorunurluk_tayfa'));
      expect(_metin('profil_gorunurluk_soru'), findsOneWidget);
      await tester.tap(_metin('profil_gorunurluk_ozel'));
      await tester.pumpAndSettle();

      expect(o.tasima.sayi('PATCH', '/v1/me/account'), 1);
      expect(_metin('profil_gorunurluk_soru'), findsNothing);
      expect(_metin('profil_gorunurluk_ozel'), findsOneWidget);
    });

    testWidgets('aynı seçenek seçilirse kaydedilmiyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_gorunurluk_tayfa'));
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: _metin('profil_gorunurluk_tayfa'),
        ),
      );
      await tester.pumpAndSettle();
      expect(o.tasima.sayi('PATCH', '/v1/me/account'), 0);
    });

    testWidgets('katılım geçmişi boşsa kısa metin', (tester) async {
      ekranBoyutu(tester);
      await _Ortam().ac(tester, const ProfilEkrani());
      await tester.scrollUntilVisible(
        _metin('arkadas_gecmis_kendi_bos'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_metin('arkadas_gecmis_kendi_bos'), findsOneWidget);
    });

    testWidgets('yeni kod onayla alınıyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      await tester.tap(find.byTooltip(arbMetni('profil_referans_yenile')));
      await tester.pumpAndSettle();
      expect(_metin('profil_referans_yenile_onay_baslik'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: _metin('profil_referans_yenile'),
        ),
      );
      await tester.pumpAndSettle();
      expect(o.tasima.sayi('POST', '/v1/me/referral-code'), 1);
      expect(find.text('TYF-YENI42'), findsOneWidget);
    });

    testWidgets('tema seçimi uygulanıyor ve kaydediliyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_tema_koyu'));
      expect(o.tema.kayit, 'koyu');
    });

    testWidgets('dil seçimi kaydediliyor (ADR-0035)', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_dil_en'));
      expect(o.dil.kayit, 'en');
      await _kaydirVeDokun(tester, _metin('profil_dil_sistem'));
      expect(o.dil.kayit, 'sistem');
      expect(_metin('profil_dil_bildirim_notu'), findsOneWidget);
    });

    testWidgets('aydınlatma metni güncel sürümle açılıyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_aydinlatma'));
      expect(o.acici.acilan.single.toString(), endsWith('/2026-11-08'));
    });

    testWidgets('hesap okunamazsa hata ve tekrar dene', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam({hesapYolu: () => problem(ProblemType.unavailable)});
      await o.ac(tester, const ProfilEkrani());

      expect(_metin('profil_tekrar_dene'), findsOneWidget);
      // Tema ve hesap satırları yine kullanılabilir (liste tembel kurulur;
      // Arkadaşlar kartındaki "Boş vaktin" satırıyla ekranın altında).
      await tester.scrollUntilVisible(
        _metin('profil_tema_baslik'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_metin('profil_tema_baslik'), findsOneWidget);
    });
  });

  group('profilleme ve "Beni önerme" (27-arkadas-onerisi)', () {
    Finder anahtar(String baslik) =>
        find.widgetWithText(SwitchListTile, arbMetni(baslik));

    SwitchListTile anahtarDegeri(WidgetTester tester, String baslik) =>
        tester.widget<SwitchListTile>(anahtar(baslik));

    testWidgets('Gizlilik altında iki anahtar ve açıklamaları; varsayılanlar', (
      tester,
    ) async {
      ekranBoyutu(tester, yukseklik: 2400);
      await _Ortam().ac(tester, const ProfilEkrani());

      expect(_metin('profil_profilleme_aciklama'), findsOneWidget);
      expect(_metin('profil_beni_onerme_aciklama'), findsOneWidget);
      expect(anahtarDegeri(tester, 'profil_profilleme').value, isTrue);
      expect(anahtarDegeri(tester, 'profil_beni_onerme').value, isFalse);
      expect(anahtarDegeri(tester, 'profil_beni_onerme').onChanged, isNotNull);
    });

    testWidgets('"Beni önerme" onaysız ve hemen kaydediliyor', (tester) async {
      ekranBoyutu(tester, yukseklik: 2400);
      final o = _Ortam({
        sosyalAyarlarDegistirYolu: () => sosyalAyarlarJson(gizle: true),
      });
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, anahtar('profil_beni_onerme'));

      expect(find.byType(AlertDialog), findsNothing);
      final istek = o.tasima.istekler.last;
      expect('${istek.method} ${istek.yol}', sosyalAyarlarDegistirYolu);
      expect(istek.govde, {'hide_from_suggestions': true});
      expect(anahtarDegeri(tester, 'profil_beni_onerme').value, isTrue);
    });

    testWidgets('"Keşfet\'te arkadaşlarım görebilsin": varsayılan açık, '
        'onaysız kaydediliyor ve profillemeden bağımsız', (tester) async {
      ekranBoyutu(tester, yukseklik: 2400);
      final o = _Ortam({
        sosyalAyarlarYolu: () => sosyalAyarlarJson(profilleme: false),
        sosyalAyarlarDegistirYolu: () =>
            sosyalAyarlarJson(profilleme: false, kesfet: false),
      });
      await o.ac(tester, const ProfilEkrani());

      expect(_metin('profil_kesfet_gorunurluk_aciklama'), findsOneWidget);
      expect(anahtarDegeri(tester, 'profil_kesfet_gorunurluk').value, isTrue);
      // Profilleme kapalıyken de değiştirilebilir.
      expect(
        anahtarDegeri(tester, 'profil_kesfet_gorunurluk').onChanged,
        isNotNull,
      );
      await _kaydirVeDokun(tester, anahtar('profil_kesfet_gorunurluk'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(o.tasima.istekler.last.govde, {
        'discover_visible_to_friends': false,
      });
      expect(anahtarDegeri(tester, 'profil_kesfet_gorunurluk').value, isFalse);
    });

    testWidgets('"Arkadaşlarımdan şimdi bildirimleri": alttan sayfada '
        'seçilip onaysız kaydediliyor', (tester) async {
      ekranBoyutu(tester, yukseklik: 2400);
      final o = _Ortam({
        sosyalAyarlarDegistirYolu: () => sosyalAyarlarJson(simdiKimden: 'off'),
      });
      await o.ac(tester, const ProfilEkrani());

      expect(_metin('simdi_bildirim_kimden'), findsOneWidget);
      expect(_metin('simdi_bildirim_kimden_herkes'), findsOneWidget);
      await _kaydirVeDokun(tester, _metin('simdi_bildirim_kimden'));
      expect(_metin('simdi_bildirim_kimden_aciklama'), findsOneWidget);
      expect(_metin('simdi_bildirim_kimden_yakin_aciklama'), findsOneWidget);
      await tester.tap(_metin('simdi_bildirim_kimden_kapali'));
      await tester.pumpAndSettle();

      final istek = o.tasima.istekler.last;
      expect('${istek.method} ${istek.yol}', sosyalAyarlarDegistirYolu);
      expect(istek.govde, {'now_from_friends': 'off'});
      expect(_metin('simdi_bildirim_kimden_kapali'), findsOneWidget);
    });

    testWidgets('şimdi bildirimi: profilleme kapalıyken "Yakın '
        'arkadaşlarım" pasif; tanınmayan değer "Herkes" gösterilir', (
      tester,
    ) async {
      ekranBoyutu(tester, yukseklik: 2400);
      final o = _Ortam({
        sosyalAyarlarYolu: () =>
            sosyalAyarlarJson(profilleme: false, simdiKimden: 'gelecek'),
      });
      await o.ac(tester, const ProfilEkrani());

      expect(_metin('simdi_bildirim_kimden_herkes'), findsOneWidget);
      await _kaydirVeDokun(tester, _metin('simdi_bildirim_kimden'));
      expect(_metin('simdi_bildirim_kimden_yakin_pasif'), findsOneWidget);
      final yakin = tester.widget<RadioListTile<Object?>>(
        find.ancestor(
          of: _metin('simdi_bildirim_kimden_yakin'),
          matching: find.byWidgetPredicate((w) => w is RadioListTile),
        ),
      );
      expect(yakin.enabled, isFalse);
      await tester.tap(_metin('simdi_bildirim_kimden_yakin'));
      await tester.pumpAndSettle();
      expect(o.tasima.sayi('PATCH', '/v1/me/social-settings'), 0);
    });

    testWidgets('profillemeyi kapatmak onay istiyor; vazgeçilirse istek yok', (
      tester,
    ) async {
      ekranBoyutu(tester, yukseklik: 2400);
      final o = _Ortam({
        sosyalAyarlarDegistirYolu: () => sosyalAyarlarJson(profilleme: false),
      });
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, anahtar('profil_profilleme'));
      expect(_metin('profil_profilleme_kapat_baslik'), findsOneWidget);
      expect(_metin('profil_profilleme_kapat_aciklama'), findsOneWidget);
      await tester.tap(_metin('profil_vazgec'));
      await tester.pumpAndSettle();
      expect(o.tasima.sayi('PATCH', '/v1/me/social-settings'), 0);
      expect(anahtarDegeri(tester, 'profil_profilleme').value, isTrue);

      await _kaydirVeDokun(tester, anahtar('profil_profilleme'));
      await tester.tap(_metin('profil_profilleme_kapat_onay'));
      await tester.pumpAndSettle();
      expect(o.tasima.istekler.last.govde, {'profiling_enabled': false});
      expect(anahtarDegeri(tester, 'profil_profilleme').value, isFalse);
      // Profilleme kapalıyken "Beni önerme" pasif ve açıklaması değişir.
      expect(anahtarDegeri(tester, 'profil_beni_onerme').onChanged, isNull);
      expect(_metin('profil_beni_onerme_pasif'), findsOneWidget);
    });

    testWidgets('profillemeyi açmak onaysız', (tester) async {
      ekranBoyutu(tester, yukseklik: 2400);
      final o = _Ortam({
        sosyalAyarlarYolu: () => sosyalAyarlarJson(profilleme: false),
        sosyalAyarlarDegistirYolu: sosyalAyarlarJson,
      });
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, anahtar('profil_profilleme'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(o.tasima.istekler.last.govde, {'profiling_enabled': true});
      expect(anahtarDegeri(tester, 'profil_profilleme').value, isTrue);
    });

    testWidgets('kayıt başarısızsa eski değer kalır ve hata gösterilir', (
      tester,
    ) async {
      ekranBoyutu(tester, yukseklik: 2400);
      final o = _Ortam({
        sosyalAyarlarDegistirYolu: () => problem(ProblemType.unavailable),
      });
      await o.ac(tester, const ProfilEkrani());

      await _kaydirVeDokun(tester, anahtar('profil_beni_onerme'));
      expect(anahtarDegeri(tester, 'profil_beni_onerme').value, isFalse);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('okunamazsa hata satırı; "Tekrar dene" yeniden okuyor', (
      tester,
    ) async {
      ekranBoyutu(tester, yukseklik: 2400);
      var hata = true;
      final o = _Ortam({
        sosyalAyarlarYolu: () =>
            hata ? problem(ProblemType.unavailable) : sosyalAyarlarJson(),
      });
      await o.ac(tester, const ProfilEkrani());

      expect(_metin('profil_sosyal_ayar_yuklenemedi'), findsOneWidget);
      expect(anahtar('profil_profilleme'), findsNothing);
      // Gizlilik kartının geri kalanı kullanılabilir.
      expect(_metin('arkadas_engellenenler'), findsOneWidget);

      hata = false;
      await _kaydirVeDokun(
        tester,
        find.descendant(
          of: find
              .ancestor(
                of: _metin('profil_sosyal_ayar_yuklenemedi'),
                matching: find.byType(Column),
              )
              .first,
          matching: _metin('yonetim_tekrar_dene'),
        ),
      );
      expect(anahtar('profil_profilleme'), findsOneWidget);
      expect(o.tasima.sayi('GET', '/v1/me/social-settings'), 2);
    });

    for (final mod in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('${mod.name} temada 2× yazıda 320 dp taşmıyor; onay '
          'penceresi dahil', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        final o = _Ortam({
          sosyalAyarlarYolu: () => sosyalAyarlarJson(profilleme: true),
        });
        await o.ac(tester, const ProfilEkrani(), themeMode: mod);
        await _kaydirVeDokun(tester, anahtar('profil_profilleme'));
        expect(tester.takeException(), isNull);
        expect(_metin('profil_profilleme_kapat_baslik'), findsOneWidget);
      });
    }
  });

  group('katılım geçmişin görünürlük satırı', () {
    const satir = Scaffold(body: Center(child: KatilimGorunurlukSatiri()));

    testWidgets('"Değiştir" alttan sayfayı açar, seçim kaydedilir', (
      tester,
    ) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, satir);
      expect(_metin('profil_gorunurluk_kim_gorur'), findsNothing);
      expect(
        find.textContaining(arbMetni('profil_gorunurluk_tayfa')),
        findsOneWidget,
      );

      await tester.tap(_metin('profil_gorunurluk_degistir'));
      await tester.pumpAndSettle();
      expect(_metin('profil_gorunurluk_soru'), findsOneWidget);
      await tester.tap(_metin('profil_gorunurluk_ozel'));
      await tester.pumpAndSettle();

      expect(o.tasima.sayi('PATCH', '/v1/me/account'), 1);
      expect(
        find.textContaining(arbMetni('profil_gorunurluk_ozel')),
        findsOneWidget,
      );
    });

    for (final mod in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('2× yazı, 320 dp taşmıyor (${mod.name})', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam().ac(tester, satir, themeMode: mod);
        expect(tester.takeException(), isNull);
        expect(_metin('profil_gorunurluk_degistir'), findsOneWidget);
      });
    }
  });

  group('oturumlar ekranı', () {
    testWidgets('"Kapat" düğmesinin ekran okuyucu etiketi tam metin', (
      tester,
    ) async {
      ekranBoyutu(tester);
      await _Ortam().ac(tester, const OturumlarEkrani());
      final kulp = tester.ensureSemantics();
      await tester.pump();
      expect(
        find.bySemanticsLabel(arbMetni('profil_oturum_kapat')),
        findsNWidgets(2),
      );
      kulp.dispose();
    });

    testWidgets('başka cihazın oturumu onayla kapatılıyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const OturumlarEkrani());

      await tester.tap(_metin('profil_oturum_kapat_kisa').first);
      await tester.pumpAndSettle();
      expect(_metin('profil_oturum_kapat_onay_baslik'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: _metin('profil_oturum_kapat'),
        ),
      );
      await tester.pumpAndSettle();

      expect(o.tasima.sayi('DELETE', '/v1/me/sessions/{session_id}'), 1);
      expect(_metin('profil_oturum_kapatildi'), findsOneWidget);
      expect(_metin('profil_oturum_kapat_kisa'), findsOneWidget);
    });

    testWidgets('vazgeçilirse oturum kapatılmıyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const OturumlarEkrani());

      await tester.tap(_metin('profil_oturum_kapat_kisa').first);
      await tester.pumpAndSettle();
      await tester.tap(_metin('profil_vazgec'));
      await tester.pumpAndSettle();

      expect(o.tasima.sayi('DELETE', '/v1/me/sessions/{session_id}'), 0);
    });
  });

  group('hesap silme ekranı', () {
    testWidgets('onay → Google → silme', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const HesabiSilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_sil_dugme'));
      expect(_metin('profil_sil_onay_baslik'), findsOneWidget);
      await tester.tap(_metin('profil_sil_onay'));
      await tester.pumpAndSettle();

      expect(o.google.cagri, 1);
      expect(o.tasima.sayi('DELETE', '/v1/me'), 1);
    });

    testWidgets('başka hesap seçilirse hata gösteriliyor', (tester) async {
      ekranBoyutu(tester);
      final o = _Ortam({hesapYolu: () => hesapJson(kimlik: baskaKimlik)});
      await o.ac(tester, const HesabiSilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_sil_dugme'));
      await tester.tap(_metin('profil_sil_onay'));
      await tester.pumpAndSettle();

      expect(o.tasima.sayi('DELETE', '/v1/me'), 0);
      await tester.scrollUntilVisible(
        _metin('profil_sil_farkli_hesap'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_metin('profil_sil_farkli_hesap'), findsOneWidget);
    });

    testWidgets('onay penceresinde vazgeçilirse Google açılmıyor', (
      tester,
    ) async {
      ekranBoyutu(tester);
      final o = _Ortam();
      await o.ac(tester, const HesabiSilEkrani());

      await _kaydirVeDokun(tester, _metin('profil_sil_dugme'));
      await tester.tap(_metin('profil_vazgec'));
      await tester.pumpAndSettle();

      expect(o.google.cagri, 0);
    });
  });

  group('kendi rozetlerin ve istatistiklerin (issue #300)', () {
    const kendiProfilYolu = '/v1/users/{user_id}/profile';

    /// Kendi kişi profilin (`self: true`). Sözleşmeye göre sunucu kendi
    /// profilinde `badges` ve `stats`'ı görünürlük ayarından bağımsız
    /// döndürür; hesap varsayılanında `stats_visibility: none`.
    Map<String, Object?> kendiProfilim({
      List<Map<String, Object?>> rozetler = const [],
      List<Map<String, Object?>> istatistikler = const [],
    }) => {
      'user_id': benimKimligim,
      'display_name': 'Deniz Örnek',
      'self': true,
      'mutual_tayfas': const <Object?>[],
      'activity_visible': true,
      'badges': rozetler,
      'stats': istatistikler,
    };

    final doluProfil = kendiProfilim(
      rozetler: [
        {'badge_key': 'ilk_adim', 'earned_at': '2026-11-01T10:00:00Z'},
      ],
      istatistikler: [
        {
          'metric_key': 'attended',
          'source': 'common',
          'value': 23,
          'event_count': 23,
        },
      ],
    );

    SahteTayfaTasima tasima(Object? Function() profil) =>
        arkadasTasimasi({'GET $kendiProfilYolu': (_) => profil()});

    Future<void> kaydir(WidgetTester tester, Finder hedef) =>
        tester.scrollUntilVisible(
          hedef,
          200,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 100,
        );

    for (final mod in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('${mod.name} tema, 2× yazı, 320 dp: rozet ve istatistik '
          'görünüyor, taşmıyor', (tester) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        final arkadas = tasima(() => doluProfil);
        await _Ortam(
          const {},
          arkadas,
        ).ac(tester, const ProfilEkrani(), themeMode: mod);
        expect(tester.takeException(), isNull);

        final rozet = find.text('İlk adım');
        await kaydir(tester, rozet);
        expect(_metin('rozet_baslik'), findsOneWidget);
        expect(rozet, findsOneWidget);
        expect(_metin('rozet_gorunurluk_notu'), findsOneWidget);

        final not = _metin('istatistik_profil_notu');
        await kaydir(tester, not);
        expect(_metin('istatistik_baslik'), findsOneWidget);
        expect(find.text('23'), findsOneWidget);
        expect(not, findsOneWidget);
        expect(tester.takeException(), isNull);

        // Kendi kimliğinle tek istek.
        final istekler = arkadas.giden('GET', kendiProfilYolu);
        expect(istekler, hasLength(1));
        expect(istekler.single.yolParametreleri['user_id'], benimKimligim);
      });

      testWidgets('${mod.name} tema, 2× yazı, 320 dp: boşken sakin notlar', (
        tester,
      ) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await _Ortam(
          const {},
          tasima(kendiProfilim),
        ).ac(tester, const ProfilEkrani(), themeMode: mod);
        final rozetBos = _metin('rozet_bos_kendi');
        await kaydir(tester, rozetBos);
        expect(rozetBos, findsOneWidget);
        final istatistikBos = _metin('istatistik_profil_bos_kendi');
        await kaydir(tester, istatistikBos);
        expect(istatistikBos, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('kendi profilinde alan gelmezse de boş not gösteriliyor', (
      tester,
    ) async {
      ekranBoyutu(tester);
      final profil = {...kendiProfilim()}
        ..remove('badges')
        ..remove('stats');
      await _Ortam(
        const {},
        tasima(() => profil),
      ).ac(tester, const ProfilEkrani());
      final rozetBos = _metin('rozet_bos_kendi');
      await kaydir(tester, rozetBos);
      expect(rozetBos, findsOneWidget);
      final istatistikBos = _metin('istatistik_profil_bos_kendi');
      await kaydir(tester, istatistikBos);
      expect(istatistikBos, findsOneWidget);
    });

    testWidgets('yanıt kendi profili değilse bölümler yok', (tester) async {
      ekranBoyutu(tester);
      await _Ortam(
        const {},
        tasima(() => {...doluProfil, 'self': false}),
      ).ac(tester, const ProfilEkrani());
      await kaydir(tester, _metin('profil_hesabi_sil'));
      expect(_metin('rozet_baslik'), findsNothing);
      expect(_metin('istatistik_baslik'), findsNothing);
    });

    testWidgets('okunamazsa hata ve "Tekrar dene" yeniden okuyor', (
      tester,
    ) async {
      ekranBoyutu(tester);
      var hata = true;
      final arkadas = tasima(
        () => hata ? problem(ProblemType.unavailable, 503) : doluProfil,
      );
      await _Ortam(const {}, arkadas).ac(tester, const ProfilEkrani());
      final tekrar = _metin('profil_tekrar_dene');
      await kaydir(tester, tekrar);
      expect(tekrar, findsOneWidget);
      expect(_metin('rozet_baslik'), findsNothing);

      hata = false;
      final once = arkadas.giden('GET', kendiProfilYolu).length;
      await tester.tap(tekrar);
      await tester.pumpAndSettle();
      expect(arkadas.giden('GET', kendiProfilYolu).length, greaterThan(once));
      expect(tekrar, findsNothing);
      await kaydir(tester, find.text('İlk adım'));
      expect(find.text('İlk adım'), findsOneWidget);
    });

    testWidgets('hesap okunamazsa bölümler yok, profil istenmiyor', (
      tester,
    ) async {
      ekranBoyutu(tester);
      final arkadas = tasima(() => doluProfil);
      await _Ortam({
        hesapYolu: () => problem(ProblemType.unavailable),
      }, arkadas).ac(tester, const ProfilEkrani());
      expect(arkadas.giden('GET', kendiProfilYolu), isEmpty);
      expect(_metin('rozet_baslik'), findsNothing);
    });
  });
}
