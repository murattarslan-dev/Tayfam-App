import 'dart:convert';

/// Tanı kayıtlarının redaksiyonu (istemci ADR-0039 §4; CLAUDE.md kesin
/// kural 3).
///
/// İki katman:
/// - [jsonRedakte]: anahtar adına göre. Hassas anahtarın değeri, türü ne
///   olursa olsun (metin, sayı, nesne, liste) [gizli] olur. `fid` yalnızca
///   ilk 6 karakteriyle görünür.
/// - [metinRedakte]: serbest metinde (logcat satırı, hata mesajı, JSON'un
///   hassas olmayan metin değerleri) e-posta, `Bearer` token, JWT, uzun
///   base64/hex dizileri ve `token=`/`fid=` biçimli değerler.
///
/// Kural "şüphede gizle"dir: listede olmayan ama adında hassas bir parça
/// geçen anahtar da gizlenir.
abstract final class Redaksiyon {
  /// Gizlenen değerin yerine yazılan metin.
  static const String gizli = '[gizli]';

  /// Bir metin değerinin en fazla uzunluğu (sonrası kesilir).
  static const int enUzunMetin = 4000;

  /// Değeri tamamen gizlenen anahtarlar (küçük harf, `_` ve `-` atılmış).
  static const Set<String> _tamAnahtarlar = {
    // Kimlik doğrulama ve token'lar
    'authorization',
    'accesstoken',
    'refreshtoken',
    'token',
    'idtoken',
    'integritytoken',
    'nonce',
    'attestation',
    'assertion',
    'keyid',
    'cookie',
    'setcookie',
    // Zarf ve anahtar baytları (ADR-0020)
    'envelopes',
    'envelope',
    'content',
    'publickey',
    'signature',
    'identitykey',
    'signedprekey',
    'onetimeprekey',
    'onetimeprekeys',
    'kyberprekey',
    'kyberprekeys',
    'lastresortkyberprekey',
    'prekeys',
    'bundles',
    'ciphertext',
    'wrappedkey',
    'historykey',
    'archive',
    // Mesaj metni ve içerik
    'text',
    'body',
    'caption',
    'preview',
    // Davet ve QR katılım token'ları
    'invite',
    'invitetoken',
    'invitationtoken',
    'code',
    // Kişisel veri
    'email',
    'birthdate',
    'dateofbirth',
    'birthday',
    'phone',
    // Konum
    'location',
    'lat',
    'lng',
    'lon',
    'latitude',
    'longitude',
    'coordinates',
    'position',
    'meetingpoint',
    'route',
    'place',
  };

  /// Adında geçmesi yeterli olan parçalar.
  static const List<String> _parcalar = [
    'token',
    'secret',
    'password',
    'parola',
    'email',
    'birth',
    'prekey',
    'signature',
    'cipher',
    'envelope',
    'location',
    'latitude',
    'longitude',
    'privatekey',
    'invite',
  ];

  /// Yalnızca ilk 6 karakteri görünen anahtarlar.
  static const Set<String> _onekAnahtarlar = {'fid'};

  /// ASCII küçük harf, `_` ve `-` atılmış (anahtar adları ASCII'dir;
  /// arayüz metni değildir).
  static String _normal(String anahtar) {
    final b = StringBuffer();
    for (final c in anahtar.codeUnits) {
      if (c == 0x5f || c == 0x2d) continue;
      b.writeCharCode(c >= 0x41 && c <= 0x5a ? c + 0x20 : c);
    }
    return b.toString();
  }

  /// [anahtar]'ın değeri gizlenmeli mi.
  static bool hassasAnahtar(String anahtar) {
    final n = _normal(anahtar);
    if (_tamAnahtarlar.contains(n)) return true;
    for (final p in _parcalar) {
      if (n.contains(p)) return true;
    }
    return false;
  }

  /// [deger]'in ilk 6 karakteri ve `…`; kısa değer tamamen gizlenir.
  static String onek6(String deger) =>
      deger.length <= 6 ? gizli : '${deger.substring(0, 6)}…';

  /// JSON değerini (Map/List/ilkel) anahtar adına göre redakte eder.
  static Object? jsonRedakte(Object? deger) {
    if (deger is Map) {
      return <String, Object?>{
        for (final MapEntry(:key, :value) in deger.entries)
          '$key': _alan('$key', value),
      };
    }
    if (deger is List) return [for (final o in deger) jsonRedakte(o)];
    if (deger is String) return metinRedakte(deger);
    return deger;
  }

  static Object? _alan(String anahtar, Object? deger) {
    if (deger == null) return null;
    if (_onekAnahtarlar.contains(_normal(anahtar))) {
      return deger is String ? onek6(deger) : gizli;
    }
    if (hassasAnahtar(anahtar)) return gizli;
    return jsonRedakte(deger);
  }

  /// HTTP gövdesini redakte metne çevirir: JSON ise anahtar bazlı, değilse
  /// serbest metin redaksiyonu; [enUzunMetin]'de kesilir.
  static String govdeRedakte(String govde) {
    if (govde.isEmpty) return '';
    Object? json;
    try {
      json = jsonDecode(govde);
    } on FormatException {
      return _kes(metinRedakte(govde));
    }
    return _kes(jsonEncode(jsonRedakte(json)));
  }

  /// Bellekteki bir JSON nesnesini (istek gövdesi) redakte metne çevirir.
  static String nesneRedakte(Object? nesne) {
    if (nesne == null) return '';
    try {
      return _kes(jsonEncode(jsonRedakte(nesne)));
    } on JsonUnsupportedObjectError {
      return gizli;
    }
  }

  /// Başlık değeri: hassas başlık gizlenir.
  static String baslikRedakte(String ad, String deger) =>
      hassasAnahtar(ad) ? gizli : metinRedakte(deger);

  static final RegExp _eposta = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static final RegExp _bearer = RegExp(
    r'(Bearer|Basic)\s+[A-Za-z0-9._~+/=-]+',
    caseSensitive: false,
  );
  static final RegExp _jwt = RegExp(
    r'eyJ[A-Za-z0-9_-]{5,}\.[A-Za-z0-9_-]{5,}(\.[A-Za-z0-9_-]*)?',
  );
  static final RegExp _anahtarDeger = RegExp(
    r'\b([A-Za-z_]*(?:token|fid|secret|password|nonce|key)[A-Za-z_]*)'
    r'''(\s*[=:]\s*"?)([^\s",;&}]+)''',
    caseSensitive: false,
  );
  static final RegExp _uzunVeri = RegExp(r'[A-Za-z0-9+/_=]{40,}');

  /// Serbest metni redakte eder.
  static String metinRedakte(String metin) {
    var s = metin.replaceAll(_eposta, '[e-posta]');
    s = s.replaceAllMapped(_bearer, (e) => '${e[1]} $gizli');
    s = s.replaceAll(_jwt, gizli);
    s = s.replaceAllMapped(_anahtarDeger, (e) {
      final ad = e[1]!;
      final deger = e[3]!;
      if (deger == gizli) return e[0]!;
      final yeni = _normal(ad) == 'fid' ? onek6(deger) : gizli;
      return '$ad${e[2]}$yeni';
    });
    s = s.replaceAll(_uzunVeri, '[veri]');
    return s;
  }

  static String _kes(String s) =>
      s.length <= enUzunMetin ? s : '${s.substring(0, enUzunMetin)}…';

  /// Bir hatanın tanı özeti: tür ve redakte `toString()` (en çok 300
  /// karakter). İçerik ve anahtar baytı bulunmaz: hata nesneleri bu
  /// projede yalnızca tür taşır; dış kaynaklı mesajlar da redakte edilir.
  static String hataOzeti(Object hata) {
    final metin = metinRedakte(hata.toString());
    final kisa = metin.length <= 300 ? metin : '${metin.substring(0, 300)}…';
    return '${hata.runtimeType}: $kisa';
  }
}
