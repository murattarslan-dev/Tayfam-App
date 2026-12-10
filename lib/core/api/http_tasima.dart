import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

import 'package:tayfam/core/api/api_hatalari.dart';
import 'package:tayfam/core/api/gen/problem_type.dart';
import 'package:tayfam/core/api/gen/transport.dart';
import 'package:tayfam/core/dogrulama/kimlik.dart';
import 'package:tayfam/core/surum/uygulama_surumu.dart';
import 'package:tayfam/core/tani/redaksiyon.dart';
import 'package:tayfam/core/tani/tani_bayragi.dart';
import 'package:tayfam/core/tani/tani_kaydi.dart';

/// Tek satırlık API günlüğü yazıcısı.
///
/// Satırda yalnızca yöntem, yol şablonu, durum kodu ve problem türü
/// bulunur; token, gövde, gerçek kimlik veya tam adres bulunmaz (CLAUDE.md
/// kesin kural 3).
typedef ApiGunlugu = void Function(String satir);

/// Varsayılan günlük: `dart:developer` (yalnızca hata ayıklama araçlarında
/// görünür; analitiğe veya hata raporuna gitmez).
///
/// Tanı derlemesinde (istemci ADR-0039) satır tanı kaydına da düşer.
void varsayilanApiGunlugu(String satir) {
  developer.log(satir, name: 'tayfam.api');
  if (taniEtkin) TaniKaydi.gunluk('tayfam.api', satir);
}

/// Ham HTTP katmanı (ADR-0005): adres, ortak başlıklar, zaman aşımı,
/// problem ayrıştırma ve günlük.
///
/// Token'ı kendisi bilmez; `Authorization` başlığını yalnızca `ApiClient`
/// [gonder]'e verdiği erişim token'ıyla ekler. [ApiTransport] olarak
/// yalnızca kimlik doğrulamasız (`security: []`) uçları gönderir; bu sayede
/// `SessionStore` yenileme ve yoklama isteklerini döngüye girmeden bununla
/// yapar.
final class HttpTasima implements ApiTransport {
  HttpTasima({
    required this._istemci,
    required Uri tabanAdres,
    required String istemciAdi,
    String? surumBasligi,
    this._zamanAsimi = const Duration(seconds: 30),
    this._gunluk = varsayilanApiGunlugu,
  }) : _taban = _tabanDogrula(tabanAdres),
       _istemciAdi = _istemciAdiDogrula(istemciAdi),
       _surumBasligi = _surumBasligiDogrula(surumBasligi);

  final http.Client _istemci;
  final Uri _taban;
  final String _istemciAdi;

  /// `X-Tayfam-Client-Version` değeri; `null` ise başlık gönderilmez.
  final String? _surumBasligi;

  final StreamController<void> _eskiSurum = StreamController<void>.broadcast();

  /// Herhangi bir istek `client-outdated` (426) aldıkça bir olay; arayüz
  /// "Güncelleme gerekli" ekranına geçer (ADR-0012 §1).
  Stream<void> get eskiSurumOlaylari => _eskiSurum.stream;

  /// Olay akışını kapatır (provider bırakılınca).
  Future<void> dispose() => _eskiSurum.close();
  final Duration _zamanAsimi;
  final ApiGunlugu _gunluk;

  static final RegExp _yerTutucu = RegExp(r'\{([^}]+)\}');

  /// Sözleşmedeki `X-Tayfam-Client` değerleri (`web` yalnızca prod dışı,
  /// ADR-0011).
  static const Set<String> istemciAdlari = {'android', 'ios', 'web'};

  static Uri _tabanDogrula(Uri adres) {
    if (adres.scheme != 'https' ||
        adres.host.isEmpty ||
        adres.userInfo.isNotEmpty ||
        adres.hasQuery ||
        adres.hasFragment) {
      throw ArgumentError('API taban adresi yalnızca https olabilir');
    }
    return adres;
  }

  static String? _surumBasligiDogrula(String? baslik) {
    if (baslik != null && !surumBasligiBicimi.hasMatch(baslik)) {
      throw ArgumentError('Geçersiz X-Tayfam-Client-Version değeri');
    }
    return baslik;
  }

  static String _istemciAdiDogrula(String ad) {
    if (!istemciAdlari.contains(ad)) {
      throw ArgumentError('Geçersiz X-Tayfam-Client değeri');
    }
    return ad;
  }

  @override
  Future<Object?> send({
    required String method,
    required String pathTemplate,
    required bool authenticated,
    Map<String, String> pathParams = const {},
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    Object? body,
    ResponseKind expect = ResponseKind.json,
  }) {
    if (authenticated) {
      // Kimlikli uçlar yalnızca ApiClient'tan geçer (token ve yenileme).
      throw StateError('$pathTemplate kimlik doğrulaması ister; ApiClient');
    }
    return gonder(
      method: method,
      pathTemplate: pathTemplate,
      pathParams: pathParams,
      query: query,
      headers: headers,
      body: body,
      expect: expect,
    );
  }

  /// İsteği gönderir. [erisimTokeni] verilirse `Authorization: Bearer`
  /// eklenir; yalnızca `ApiClient` verir.
  ///
  /// [headers] sözleşmenin o işleme özel başlıklarıdır (şimdilik yalnızca
  /// `If-None-Match`; [islemBasliklari]); başka başlık [ArgumentError]
  /// fırlatır. `If-None-Match` gönderilen istekte `304` hata değildir:
  /// gövde yoktur ve sonuç `null`'dır.
  ///
  /// Hata yanıtında [ApiProblem], bağlantı hatasında [ApiOffline], süre
  /// aşımında [ApiTimeout] fırlatır.
  Future<Object?> gonder({
    required String method,
    required String pathTemplate,
    Map<String, String> pathParams = const {},
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    Object? body,
    ResponseKind expect = ResponseKind.json,
    String? erisimTokeni,
  }) async {
    final adres = _adres(pathTemplate, pathParams, query);
    final ozel = _islemBasliklari(pathTemplate, headers);
    final kosullu = ozel.containsKey(_kosulBasligi);
    final istek = http.Request(method, adres)
      ..followRedirects = false
      ..headers.addAll(ozel)
      ..headers.addAll(_basliklar(method, expect, erisimTokeni));
    if (body != null) {
      istek
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);
    }

    final sure = taniEtkin ? (Stopwatch()..start()) : null;
    final http.Response yanit;
    try {
      yanit = await _istemci
          .send(istek)
          .then(http.Response.fromStream)
          .timeout(_zamanAsimi);
    } on TimeoutException {
      _gunluk('$method $pathTemplate → zaman aşımı');
      if (taniEtkin) {
        taniIstegi(method, pathTemplate, body, null, sure, 'zaman aşımı');
      }
      throw const ApiTimeout();
    } on http.ClientException {
      _gunluk('$method $pathTemplate → bağlantı yok');
      if (taniEtkin) {
        taniIstegi(method, pathTemplate, body, null, sure, 'bağlantı yok');
      }
      throw const ApiOffline();
    }
    if (taniEtkin) taniIstegi(method, pathTemplate, body, yanit, sure, null);

    final durum = yanit.statusCode;
    if (kosullu && durum == 304) {
      // Değişmedi: gövde yok, çağıran elindekini kullanır.
      _gunluk('$method $pathTemplate → $durum');
      return null;
    }
    if (durum < 200 || durum > 299) {
      final problem = _problem(yanit);
      _gunluk('$method $pathTemplate → $durum ${problem.type.name}');
      if (problem.type == ProblemType.clientOutdated && !_eskiSurum.isClosed) {
        _eskiSurum.add(null);
      }
      throw problem;
    }
    _gunluk('$method $pathTemplate → $durum');

    switch (expect) {
      case ResponseKind.none:
        return null;
      case ResponseKind.text:
        return utf8.decode(yanit.bodyBytes);
      case ResponseKind.json:
        return jsonDecode(utf8.decode(yanit.bodyBytes));
    }
  }

  /// Tanı derlemesinde isteği REST kaydına yazar (istemci ADR-0039 §3):
  /// yöntem, yol şablonu (sorgu ve gerçek kimlik yok), durum, süre,
  /// `X-Request-Id` ya da problemdeki `request_id`, problem `type`'ı ve
  /// redakte gövdeler. Çağrılar `if (taniEtkin)` arkasındadır.
  @visibleForTesting
  static void taniIstegi(
    String method,
    String pathTemplate,
    Object? istekGovdesi,
    http.Response? yanit,
    Stopwatch? sure,
    String? hata,
  ) {
    final ms = sure?.elapsedMilliseconds ?? 0;
    if (yanit == null) {
      TaniKaydi.ekle(
        TaniTuru.rest,
        method,
        '$pathTemplate → $hata (${ms}ms)',
        seviye: TaniSeviyesi.uyari,
        ayrinti: _taniAyrinti(istekGovdesi, null),
      );
      return;
    }
    final durum = yanit.statusCode;
    final govde = _taniGovde(yanit);
    var istekKimligi = yanit.headers['x-request-id'];
    String? problemTuru;
    if ((yanit.headers['content-type'] ?? '').startsWith(
      'application/problem+json',
    )) {
      try {
        final json = jsonDecode(govde);
        if (json is Map<String, Object?>) {
          problemTuru = '${json['type']}';
          istekKimligi ??= switch (json['request_id']) {
            final String k => k,
            _ => null,
          };
        }
      } on FormatException {
        problemTuru = '?';
      }
    }
    final parcalar = [
      '$pathTemplate → $durum (${ms}ms)',
      if (istekKimligi != null) 'req=${Redaksiyon.metinRedakte(istekKimligi)}',
      if (problemTuru != null) 'type=$problemTuru',
    ];
    TaniKaydi.ekle(
      TaniTuru.rest,
      method,
      parcalar.join(' '),
      seviye: durum >= 500
          ? TaniSeviyesi.hata
          : durum >= 400
          ? TaniSeviyesi.uyari
          : TaniSeviyesi.bilgi,
      ayrinti: _taniAyrinti(istekGovdesi, govde),
    );
  }

  static String _taniGovde(http.Response yanit) {
    try {
      return utf8.decode(yanit.bodyBytes);
    } on FormatException {
      return '<${yanit.bodyBytes.length} bayt>';
    }
  }

  static String? _taniAyrinti(Object? istek, String? yanit) {
    final satirlar = [
      if (istek != null) '→ ${Redaksiyon.nesneRedakte(istek)}',
      if (yanit != null && yanit.isNotEmpty)
        '← ${Redaksiyon.govdeRedakte(yanit)}',
    ];
    return satirlar.isEmpty ? null : satirlar.join('\n    ');
  }

  Map<String, String> _basliklar(
    String method,
    ResponseKind expect,
    String? erisimTokeni,
  ) => {
    'Accept': switch (expect) {
      ResponseKind.text => 'text/*, application/problem+json',
      _ => 'application/json, application/problem+json',
    },
    // Durum değiştiren her istekte zorunlu (sözleşme: ClientHeader).
    if (method != 'GET' && method != 'HEAD') 'X-Tayfam-Client': _istemciAdi,
    // Her istekte (sözleşme: ClientVersionHeader, Tayfam-Api ADR-0016).
    'X-Tayfam-Client-Version': ?_surumBasligi,
    if (erisimTokeni != null) 'Authorization': 'Bearer $erisimTokeni',
  };

  /// İşleme özel başlıklardan izin verilenler, sözleşmedeki yazımıyla.
  /// Ortak başlıklar (`Authorization`, `Accept`, `X-Tayfam-Client` …)
  /// buradan verilemez; onları yalnızca [_basliklar] yazar.
  static const Set<String> islemBasliklari = {_kosulBasligi};

  static const String _kosulBasligi = 'If-None-Match';

  /// `ETag` değeri: tırnak içinde, boşluksuz yazdırılabilir ASCII
  /// (isteğe bağlı `W/` önekiyle). Başlığa satır sonu ya da başka bir
  /// başlık sızamaz.
  static final RegExp _etagBicimi = RegExp(r'^(W/)?"[\x21\x23-\x7E]{1,126}"$');

  /// [basliklar]'ı doğrular. Hata mesajında değer yoktur, yalnızca şablon
  /// vardır.
  static Map<String, String> _islemBasliklari(
    String sablon,
    Map<String, String> basliklar,
  ) {
    for (final MapEntry(key: ad, value: deger) in basliklar.entries) {
      if (!islemBasliklari.contains(ad) || !_etagBicimi.hasMatch(deger)) {
        throw ArgumentError('$sablon: desteklenmeyen ya da geçersiz başlık');
      }
    }
    return basliklar;
  }

  /// Şablondaki `{ad}` yer tutucularını [parametreler]'deki ham değerlerle
  /// doldurur; her parça ayrı ayrı yüzde kodlanır. Hata mesajında değer
  /// yoktur, yalnızca şablon ve ad vardır.
  Uri _adres(
    String sablon,
    Map<String, String> parametreler,
    Map<String, String> sorgu,
  ) {
    if (!sablon.startsWith('/')) {
      throw ArgumentError('$sablon: yol / ile başlamalı');
    }
    final kullanilan = <String>{};
    final parcalar = [
      ..._taban.pathSegments.where((p) => p.isNotEmpty),
      for (final parca in sablon.substring(1).split('/'))
        parca.replaceAllMapped(_yerTutucu, (eslesme) {
          final ad = eslesme[1]!;
          final deger = parametreler[ad];
          if (!_gecerliDeger(deger)) {
            throw ArgumentError('$sablon: {$ad} eksik ya da geçersiz');
          }
          kullanilan.add(ad);
          return deger!;
        }),
    ];
    if (kullanilan.length != parametreler.length) {
      throw ArgumentError('$sablon: şablonda olmayan yol parametresi');
    }
    return _taban.replace(
      pathSegments: parcalar,
      queryParameters: sorgu.isEmpty ? null : sorgu,
    );
  }

  /// Boş değer ve nokta parçaları (`.`, `..`) yolu değiştirebileceği için
  /// reddedilir.
  static bool _gecerliDeger(String? deger) =>
      deger != null && deger.isNotEmpty && deger != '.' && deger != '..';

  /// Hata yanıtını [ApiProblem]'e çevirir. `title` ve `detail` okunmaz.
  ApiProblem _problem(http.Response yanit) {
    var type = ProblemType.unknown;
    E2eCihazFarki? cihazFarki;
    final tur = yanit.headers['content-type'] ?? '';
    if (tur.startsWith('application/problem+json')) {
      try {
        final json = jsonDecode(utf8.decode(yanit.bodyBytes));
        if (json is Map<String, Object?>) {
          type = problemTypeOku(json['type']);
          if (type == ProblemType.e2eDevicesChanged) {
            cihazFarki = E2eCihazFarki(
              eksik: _kimlikler(json['missing_device_ids']),
              eski: _kimlikler(json['stale_device_ids']),
            );
          }
        }
      } on FormatException {
        type = ProblemType.unknown;
      }
    }
    final bekle = int.tryParse(yanit.headers['retry-after']?.trim() ?? '');
    return ApiProblem(
      type: type,
      status: yanit.statusCode,
      retryAfter: bekle == null || bekle < 0 ? null : Duration(seconds: bekle),
      cihazFarki: cihazFarki,
    );
  }

  /// Problem gövdesindeki kimlik listesi; biçimi geçersiz öğe atlanır.
  static List<String> _kimlikler(Object? liste) => [
    if (liste is List<Object?>)
      for (final k in liste)
        if (k is String && uuidBicimindeMi(k)) k,
  ];
}
