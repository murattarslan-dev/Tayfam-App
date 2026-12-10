import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/tani/redaksiyon.dart';

const String _g = Redaksiyon.gizli;

void main() {
  group('JSON redaktörü: anahtar listesi', () {
    test('token ve kimlik doğrulama alanları gizlenir', () {
      final r = Redaksiyon.jsonRedakte({
        'access_token': 'a.b.c',
        'refresh_token': 'r1',
        'token': 't1',
        'id_token': 'i1',
        'integrity_token': 'x',
        'Authorization': 'Bearer abc',
        'nonce': 'n',
        'user_id': '5e6f7081-0000-4000-8000-0000000000a1',
      });
      expect(r, {
        'access_token': _g,
        'refresh_token': _g,
        'token': _g,
        'id_token': _g,
        'integrity_token': _g,
        'Authorization': _g,
        'nonce': _g,
        'user_id': '5e6f7081-0000-4000-8000-0000000000a1',
      });
    });

    test('fid yalnızca ilk 6 karakteriyle görünür', () {
      expect(Redaksiyon.jsonRedakte({'fid': 'cAbCdEfGhIjKlMnOpQrStU'}), {
        'fid': 'cAbCdE…',
      });
      expect(Redaksiyon.jsonRedakte({'fid': 'kısa'}), {'fid': _g});
    });

    test('zarf ve anahtar baytları gizlenir (iç içe, listede)', () {
      final r = Redaksiyon.jsonRedakte({
        'recipient_user_id': 'u1',
        'client_request_id': 'c1',
        'envelopes': [
          {'device_id': 'd1', 'content': 'QUJD'},
        ],
        'bundles': [
          {
            'device_id': 'd1',
            'identity_key': 'AAA',
            'signed_prekey': {'key_id': 1, 'public_key': 'B', 'signature': 'C'},
            'one_time_prekey': {'key_id': 2, 'public_key': 'D'},
            'kyber_prekey': {'key_id': 3, 'public_key': 'E', 'signature': 'F'},
          },
        ],
        'device': {'id': 'd2', 'public_key': 'X', 'ciphertext': 'Y'},
      });
      expect(jsonEncode(r), isNot(contains('QUJD')));
      final m = r! as Map<String, Object?>;
      expect(m['envelopes'], _g);
      expect(m['bundles'], _g);
      expect(m['recipient_user_id'], 'u1');
      expect(m['client_request_id'], 'c1');
      expect(m['device'], {'id': 'd2', 'public_key': _g, 'ciphertext': _g});
    });

    test(
      'mesaj metni, davet token’ı, e-posta, doğum tarihi, konum gizlenir',
      () {
        final r = Redaksiyon.jsonRedakte({
          'text': 'merhaba',
          'body': 'gövde',
          'invite_token': 'tok',
          'email': 'a@b.co',
          'birth_date': '2000-01-01',
          'location': {'lat': 41.0, 'lng': 29.0},
          'latitude': 41.0,
          'longitude': 29.0,
          'meeting_point': {'lat': 1, 'lng': 2},
          'name': 'Ali',
        });
        expect(r, {
          'text': _g,
          'body': _g,
          'invite_token': _g,
          'email': _g,
          'birth_date': _g,
          'location': _g,
          'latitude': _g,
          'longitude': _g,
          'meeting_point': _g,
          'name': 'Ali',
        });
      },
    );

    test('adında hassas parça geçen bilinmeyen anahtar da gizlenir', () {
      expect(Redaksiyon.jsonRedakte({'yeniTokenAlani': 'x'}), {
        'yeniTokenAlani': _g,
      });
      expect(Redaksiyon.jsonRedakte({'user_email_address': 'x'}), {
        'user_email_address': _g,
      });
    });

    test('hassas olmayan metin değerinde e-posta ve JWT yine gizlenir', () {
      final r = Redaksiyon.jsonRedakte({
        'aciklama': 'yaz: ali@ornek.com',
        'not': 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.abc',
      });
      expect(jsonEncode(r), isNot(contains('ali@ornek.com')));
      expect(jsonEncode(r), isNot(contains('eyJhbGci')));
    });
  });

  group('gövde redaksiyonu', () {
    test('JSON gövde anahtar bazlı redakte edilir', () {
      final s = Redaksiyon.govdeRedakte(
        '{"access_token":"gizli-deger","expires_in":900}',
      );
      expect(s, isNot(contains('gizli-deger')));
      expect(s, contains('"expires_in":900'));
    });

    test('JSON olmayan gövde serbest metin redaksiyonundan geçer', () {
      final s = Redaksiyon.govdeRedakte('token=abcdef123 ali@ornek.com');
      expect(s, isNot(contains('abcdef123')));
      expect(s, isNot(contains('ali@ornek.com')));
    });

    test('uzun gövde kesilir', () {
      final s = Redaksiyon.govdeRedakte('a ' * 5000);
      expect(s.length, lessThanOrEqualTo(Redaksiyon.enUzunMetin + 1));
    });
  });

  group('serbest metin redaksiyonu', () {
    test('Bearer, JWT, e-posta, uzun veri, token= ve fid=', () {
      final s = Redaksiyon.metinRedakte(
        'Authorization: Bearer abc.def.ghi '
        'jwt eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.sig '
        'mail ali.veli@ornek.com.tr '
        'veri ${'QUJD' * 20} '
        'refresh_token=r-123 fid: cAbCdEfGhIjKlMn',
      );
      expect(s, isNot(contains('abc.def.ghi')));
      expect(s, isNot(contains('eyJhbGci')));
      expect(s, isNot(contains('ali.veli')));
      expect(s, isNot(contains('QUJDQUJD')));
      expect(s, isNot(contains('r-123')));
      expect(s, contains('cAbCdE…'));
      expect(s, isNot(contains('cAbCdEfGh')));
    });

    test('UUID ve sıradan metin korunur', () {
      const s =
          'GET /v1/users/{user_id} → 200 req=5e6f7081-0000-4000-8000-0000000000a1';
      expect(Redaksiyon.metinRedakte(s), s);
    });
  });

  test('hata özeti tür ve redakte mesaj taşır', () {
    final o = Redaksiyon.hataOzeti(StateError('token=abc123 bozuk'));
    expect(o, startsWith('StateError: '));
    expect(o, isNot(contains('abc123')));
  });
}
