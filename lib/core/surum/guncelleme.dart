import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/api/api_ayarlari.dart';
import 'package:tayfam/core/api/api_hatalari.dart';
import 'package:tayfam/core/api/gen/apis/client_config_api.dart';
import 'package:tayfam/core/api/gen/models.dart';
import 'package:tayfam/core/surum/surum.dart';
import 'package:tayfam/core/surum/uygulama_surumu.dart';

/// Açılıştaki sürüm denetiminin sonucu (`GET /v1/client-config`).
@immutable
final class SurumDenetimi {
  const SurumDenetimi({this.guncellemeGerekli = false, this.yeniSurum});

  /// Denetim yapılamadı ya da yapılacak bir şey yok.
  static const SurumDenetimi yok = SurumDenetimi();

  /// Uygulamanın sürümü platformun `min_supported_version`'ının altında
  /// (ADR-0012 §1.1): "Güncelleme gerekli" ekranı.
  final bool guncellemeGerekli;

  /// Mağazada uygulamanınkinden yeni bir sürüm var (`latest_version`;
  /// sözleşmede "yalnızca bilgi"): kapatılabilir "Yeni sürüm" kartı.
  /// Yoksa `null`.
  final Surum? yeniSurum;
}

/// [uygulama] sürümü [enSon]'dan (sunucunun `latest_version`'ı) düşükse
/// [enSon]; değilse, sürümlerden biri bilinmiyorsa ya da [enSon] SemVer
/// değilse `null`. Sunucudan gelen değer girdi kabul edilir ([Surum.coz]).
Surum? onerilenSurum({required Surum? uygulama, required String? enSon}) {
  if (uygulama == null || enSon == null) return null;
  final son = Surum.coz(enSon);
  if (son == null || !(uygulama < son)) return null;
  return son;
}

/// Açılıştaki sürüm denetimi (ADR-0012 §1.1).
abstract interface class SurumDenetleyici {
  /// Platformun sürüm bilgisini okur. Uç ulaşılamazsa, yanıt bozuksa ya da
  /// uygulamanın sürümü bilinmiyorsa [SurumDenetimi.yok]: açılış
  /// engellenmez, kart gösterilmez. Hata fırlatmaz.
  Future<SurumDenetimi> denetle();
}

/// `GET /v1/client-config` ile denetler.
final class ClientConfigSurumDenetleyici implements SurumDenetleyici {
  ClientConfigSurumDenetleyici({
    required this._api,
    required this._surum,
    required this._istemciAdi,
  });

  final ClientConfigApi _api;
  final String _surum;
  final String _istemciAdi;

  @override
  Future<SurumDenetimi> denetle() async {
    final surum = Surum.coz(_surum);
    if (surum == null) return SurumDenetimi.yok;
    final ClientConfig yapilandirma;
    try {
      yapilandirma = await _api.getClientConfig();
    } on ApiHatasi {
      return SurumDenetimi.yok;
    } on FormatException {
      return SurumDenetimi.yok;
    }
    final platform = switch (_istemciAdi) {
      'ios' => yapilandirma.platforms.ios,
      'web' => yapilandirma.platforms.web,
      _ => yapilandirma.platforms.android,
    };
    final enDusuk = Surum.coz(platform?.minSupportedVersion ?? '');
    return SurumDenetimi(
      guncellemeGerekli: enDusuk != null && surum < enDusuk,
      yeniSurum: onerilenSurum(uygulama: surum, enSon: platform?.latestVersion),
    );
  }
}

/// Uygulamanın sürüm denetleyicisi; testlerde sahtesiyle değiştirilir.
final surumDenetleyiciProvider = Provider<SurumDenetleyici>(
  (ref) => ClientConfigSurumDenetleyici(
    api: ClientConfigApi(ref.watch(httpTasimaProvider)),
    surum: uygulamaSurumu,
    istemciAdi: istemciAdi(web: kIsWeb, platform: defaultTargetPlatform),
  ),
  name: 'surumDenetleyiciProvider',
);

/// Açılıştaki tek sürüm denetimi; "Güncelleme gerekli" ([guncellemeProvider])
/// ve "Yeni sürüm" kartı aynı sonucu kullanır, uç bir kez çağrılır.
/// Uygulama süreci boyunca yaşar (kalıcı); hata vermez.
final surumDenetimiProvider =
    AsyncNotifierProvider<SurumDenetimiNotifier, SurumDenetimi>(
      SurumDenetimiNotifier.new,
      name: 'surumDenetimiProvider',
    );

/// [surumDenetimiProvider]'ın notifier'ı: denetleyiciyi bir kez çağırır.
class SurumDenetimiNotifier extends AsyncNotifier<SurumDenetimi> {
  @override
  Future<SurumDenetimi> build() =>
      ref.watch(surumDenetleyiciProvider).denetle();
}

/// "Güncelleme gerekli" durumu (ADR-0012 §1.1).
///
/// İlk okunduğunda açılış denetimini başlatır; denetim bitene kadar ve uç
/// ulaşılamazsa `false` kalır. Herhangi bir istek `client-outdated` alırsa
/// da `true` olur. Bir kez `true` olunca uygulama süreci boyunca öyle kalır;
/// başka bir ekrana geçilemez.
class GuncellemeNotifier extends Notifier<bool> {
  @override
  bool build() {
    final tasima = ref.watch(httpTasimaProvider);
    final abonelik = tasima.eskiSurumOlaylari.listen((_) => gerekli());
    ref.onDispose(abonelik.cancel);
    unawaited(_denetle());
    return false;
  }

  Future<void> _denetle() async {
    final denetim = await ref.read(surumDenetimiProvider.future);
    if (denetim.guncellemeGerekli && ref.mounted) gerekli();
  }

  /// Güncelleme gerekli: yönlendirici "Güncelleme gerekli" ekranına geçer.
  void gerekli() => state = true;
}

/// Uygulama boyunca yaşayan güncelleme durumu (kalıcı).
final guncellemeProvider = NotifierProvider<GuncellemeNotifier, bool>(
  GuncellemeNotifier.new,
  name: 'guncellemeProvider',
);
