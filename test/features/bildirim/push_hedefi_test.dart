import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/api/gen/models.dart';
import 'package:tayfam/core/gezinme/adresler.dart';
import 'package:tayfam/features/bildirim/application/push_hedefi.dart';

import '../../../tool/kurallar/kurallar.dart';

const String _bildirim = '6f1d2c3b-4a59-4e68-9d7c-8b6a5f4e3d21';
const String _tayfa = '0b8f6a52-3c1d-4e7a-9f20-6d5b4c3a2e10';
const String _hedef = 'c4d3e2f1-0a9b-4c8d-8e7f-6a5b4c3d2e1f';

void main() {
  final simdi = DateTime.utc(2026, 11, 11, 18);

  group('pushBildirimi (data doğrulama)', () {
    test('etkinlik: alanlar okunur, hedefi etkinlik ekranıdır', () {
      final b = pushBildirimi({
        'notification_id': _bildirim,
        'type': 'event_created',
        'target_type': 'event',
        'target_id': _hedef,
        'tayfa_id': _tayfa,
      }, simdi: simdi);
      expect(b, isNotNull);
      expect(b!.id, _bildirim);
      expect(b.type, NotificationType.eventCreated);
      expect(b.read, isFalse);
      expect(pushAdresi(b), Adresler.etkinlik(_tayfa, _hedef));
    });

    test('birebir mesaj: konuşma açılır (tayfa ve gönderen yok)', () {
      final b = pushBildirimi({
        'notification_id': _bildirim,
        'type': 'dm_message',
        'target_type': 'dm_conversation',
        'target_id': _hedef,
      }, simdi: simdi);
      expect(pushAdresi(b), Adresler.birebirKonusma(_hedef));
    });

    test('tayfa uyarısı: neden okunur, tayfa açılır', () {
      final b = pushBildirimi({
        'notification_id': _bildirim,
        'type': 'tayfa_warned',
        'target_type': 'tayfa',
        'target_id': _tayfa,
        'tayfa_id': _tayfa,
        'reason': 'inactive',
      }, simdi: simdi);
      expect(b!.warningReason, NotificationWarningReason.inactive);
      expect(pushAdresi(b), Adresler.tayfa(_tayfa));
    });

    test('hedefin ekranı yoksa Bildirimler sekmesi', () {
      final b = pushBildirimi({
        'notification_id': _bildirim,
        'type': 'report_resolved',
        'target_type': 'report',
        'target_id': _hedef,
      }, simdi: simdi);
      expect(b, isNotNull);
      expect(pushAdresi(b), Adresler.bildirimler);
    });

    test('veri dışa aktarma hazır: "Verilerimi indir" (ADR-0022)', () {
      final b = pushBildirimi({
        'notification_id': _bildirim,
        'type': 'data_export_ready',
        'target_type': 'data_export',
        'target_id': _hedef,
      }, simdi: simdi);
      expect(pushAdresi(b), Adresler.veriDisaAktarma);
    });

    const oduncAdimlari = [
      'library_loan_requested',
      'library_queue_joined',
      'library_loan_approved',
      'library_loan_declined',
      'library_loan_handed_over',
      // Sıra sende (#332): aktör yok, hedef yine kalem.
      'library_queue_turn',
    ];

    test('ödünç adımı: kalemin detayı açılır (hedef library_item)', () {
      for (final tur in oduncAdimlari) {
        final b = pushBildirimi({
          'notification_id': _bildirim,
          'type': tur,
          'target_type': 'library_item',
          'target_id': _hedef,
          'tayfa_id': _tayfa,
        }, simdi: simdi);
        expect(b, isNotNull, reason: tur);
        expect(b!.targetType, NotificationTargetType.libraryItem);
        expect(
          pushAdresi(b),
          Adresler.kutuphaneKalemi(_tayfa, _hedef),
          reason: tur,
        );
      }
    });

    test('ödünç adımı tayfasız: Bildirimler sekmesi', () {
      final b = pushBildirimi({
        'notification_id': _bildirim,
        'type': 'library_loan_approved',
        'target_type': 'library_item',
        'target_id': _hedef,
      }, simdi: simdi);
      expect(b, isNotNull);
      expect(pushAdresi(b), Adresler.bildirimler);
    });

    final gecersizler = <String, Map<String, String>>{
      'kimlik UUID değil': {
        'notification_id': '../../profil',
        'type': 'announcement',
        'target_type': 'announcement',
        'target_id': _hedef,
        'tayfa_id': _tayfa,
      },
      'hedef kimliği yok': {
        'notification_id': _bildirim,
        'type': 'announcement',
        'target_type': 'announcement',
        'tayfa_id': _tayfa,
      },
      'bilinmeyen tür': {
        'notification_id': _bildirim,
        'type': 'yeni_tur',
        'target_type': 'event',
        'target_id': _hedef,
      },
      'bilinmeyen hedef türü': {
        'notification_id': _bildirim,
        'type': 'event_created',
        'target_type': 'baska',
        'target_id': _hedef,
      },
      'ödünç adımında kalem kimliği biçimsiz': {
        'notification_id': _bildirim,
        'type': 'library_loan_requested',
        'target_type': 'library_item',
        'target_id': '../../ayarlar',
        'tayfa_id': _tayfa,
      },
      'sıra sende kalem kimliği biçimsiz': {
        'notification_id': _bildirim,
        'type': 'library_queue_turn',
        'target_type': 'library_item',
        'target_id': 'javascript:alert(1)',
        'tayfa_id': _tayfa,
      },
      'tayfa kimliği biçimsiz': {
        'notification_id': _bildirim,
        'type': 'event_created',
        'target_type': 'event',
        'target_id': _hedef,
        'tayfa_id': 'https://kotu.example/t',
      },
    };
    for (final MapEntry(key: ad, value: veri) in gecersizler.entries) {
      test('geçersiz veri ($ad): null, Bildirimler sekmesi açılır', () {
        final b = pushBildirimi(veri, simdi: simdi);
        expect(b, isNull);
        expect(pushAdresi(b), Adresler.bildirimler);
      });
    }
  });

  group('push metinleri', () {
    final arb = jsonDecode(
      File('lib/l10n/app_tr.arb').readAsStringSync(),
    ) as Map<String, Object?>;

    test('her bildirim türünün başlığı ve gövdesi ARB\'de', () {
      for (final tur in NotificationType.values) {
        if (tur == NotificationType.unknown) continue;
        // Arkadaş önerisi yalnızca uygulama içidir, push gitmez
        // (Tayfam-Api ADR-0030 §8).
        if (tur == NotificationType.friendSuggestion) continue;
        // Kutlama da yalnızca uygulama içidir (Tayfam-Api #255).
        if (tur == NotificationType.celebration) continue;
        // Rozet bildirimi de yalnızca uygulama içidir (Tayfam-Api #258).
        if (tur == NotificationType.badgeEarned) continue;
        // Kütüphane bildirimleri de yalnızca uygulama içidir (Tayfam-Api
        // #270).
        if (tur == NotificationType.libraryDue ||
            tur == NotificationType.libraryLoanOrphaned) {
          continue;
        }
        expect(arb['push_${tur.wire}_title'], isA<String>(), reason: tur.wire);
        expect(arb['push_${tur.wire}_body'], isA<String>(), reason: tur.wire);
      }
    });

    test('birebir mesaj metinleri içeriksiz ve genel', () {
      expect(arb['push_dm_message_title'], 'Yeni mesaj');
      expect(arb['push_dm_request_title'], 'Yeni mesaj isteği');
      for (final anahtar in arb.keys) {
        if (!androidMetinAnahtari.hasMatch(anahtar)) continue;
        // Çeviri argümanı yoktur (Tayfam-Api ADR-0019 §4).
        expect(arb[anahtar], isNot(contains('{')), reason: anahtar);
      }
    });

    for (final dil in ['tr', 'en']) {
      test('$dil: strings.xml ARB\'den üretilenle aynı', () {
        final yol = arbYolu(dil);
        final arbMetni = File(yol).readAsStringSync();
        final mevcut = File(androidMetinDosyasi(dil)).readAsStringSync();
        expect(mevcut, androidMetinleriniUret(arbMetni, kaynak: yol));
      });

      test('$dil: Localizable.strings ARB\'den üretilenle aynı', () {
        final yol = arbYolu(dil);
        final arbMetni = File(yol).readAsStringSync();
        final mevcut = File(iosMetinDosyasi(dil)).readAsStringSync();
        expect(mevcut, iosMetinleriniUret(arbMetni, kaynak: yol));
      });

      test('$dil: push metinlerinde % ve argüman yok', () {
        final metinler = androidMetinleri(
          File(arbYolu(dil)).readAsStringSync(),
        );
        expect(metinler, hasLength(androidMetinleri(jsonEncode(arb)).length));
        for (final MapEntry(key: anahtar, value: metin) in metinler.entries) {
          // % iOS biçim belirteci sayılır; argüman yoktur (Api ADR-0019 §4).
          expect(metin, isNot(contains('%')), reason: anahtar);
          expect(metin, isNot(contains('{')), reason: anahtar);
        }
      });
    }

    test(
      'varsayılan dil (values/) İngilizce, Türkçe values-tr/ (ADR-0035)',
      () {
        expect(
          androidMetinDosyasi('en'),
          'android/app/src/main/res/values/strings.xml',
        );
        expect(
          androidMetinDosyasi('tr'),
          'android/app/src/main/res/values-tr/strings.xml',
        );
        expect(
          iosMetinDosyasi('en'),
          'ios/Runner/en.lproj/Localizable.strings',
        );
      },
    );

    test('Android kaçırması', () {
      expect(
        androidKacir("Ali'nin \"x\" & <y>"),
        'Ali\\\'nin \\"x\\" &amp; &lt;y&gt;',
      );
      expect(androidKacir('@ad ?'), r'\@ad ?');
    });
  });
}
