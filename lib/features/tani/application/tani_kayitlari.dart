import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/api/api_ayarlari.dart';
import 'package:tayfam/core/api/api_client.dart';
import 'package:tayfam/core/api/gen/apis/me_api.dart';
import 'package:tayfam/core/e2e/cihaz/e2e_cihaz.dart';
import 'package:tayfam/core/kullanici/kendi_kimligim.dart';
import 'package:tayfam/core/push/push_platformu.dart';
import 'package:tayfam/core/surum/uygulama_surumu.dart';
import 'package:tayfam/core/tani/logcat_kanali.dart';
import 'package:tayfam/core/tani/redaksiyon.dart';
import 'package:tayfam/core/tani/tani_kaydi.dart';

/// Tanı kaydı değiştikçe artan sayaç; ekran bunu izleyerek yeniden çizer.
/// Canlı logcat gibi sık değişimlerde en çok [aralik]'ta bir artar.
class TaniKayitSurumu extends Notifier<int> {
  static const Duration aralik = Duration(milliseconds: 250);

  Timer? _bekleyen;

  @override
  int build() {
    final abonelik = TaniKaydi.degisti.listen((_) => _planla());
    ref.onDispose(() {
      unawaited(abonelik.cancel());
      _bekleyen?.cancel();
    });
    return 0;
  }

  void _planla() {
    if (_bekleyen != null) return;
    _bekleyen = Timer(aralik, () {
      _bekleyen = null;
      if (ref.mounted) state++;
    });
  }
}

final taniKayitSurumuProvider =
    NotifierProvider.autoDispose<TaniKayitSurumu, int>(
      TaniKayitSurumu.new,
      name: 'taniKayitSurumuProvider',
    );

/// Logcat kanalı (testler sahtesini verir).
final logcatKanaliProvider = Provider<LogcatKanali>(
  (ref) => LogcatKanali(),
  name: 'logcatKanaliProvider',
);

/// Logcat sekmesinin denetimi.
@immutable
final class LogcatDurumu {
  const LogcatDurumu({this.destekleniyor = true, this.canli = false});

  /// Bu platformda logcat kanalı var mı (iOS'ta yok).
  final bool destekleniyor;

  /// Canlı izleme açık mı.
  final bool canli;
}

/// Logcat dökümü ve canlı izleme. Satırlar redakte olarak
/// [TaniTuru.gunluk]'e `logcat` etiketiyle girer.
class LogcatNotifier extends Notifier<LogcatDurumu> {
  StreamSubscription<String>? _abonelik;

  @override
  LogcatDurumu build() {
    ref.onDispose(() => unawaited(_abonelik?.cancel()));
    return const LogcatDurumu();
  }

  /// `logcat -d` dökümünü kayda ekler.
  Future<void> dokumAl() async {
    final satirlar = await ref.read(logcatKanaliProvider).dokum();
    if (!ref.mounted) return;
    if (satirlar == null) {
      state = const LogcatDurumu(destekleniyor: false);
      return;
    }
    for (final s in satirlar) {
      TaniKaydi.ekle(TaniTuru.gunluk, 'logcat', s, seviye: logcatSeviyesi(s));
    }
  }

  /// Canlı izlemeyi açar ya da kapatır.
  void canliDegistir() {
    if (_abonelik != null) {
      unawaited(_abonelik!.cancel());
      _abonelik = null;
      state = LogcatDurumu(destekleniyor: state.destekleniyor);
      return;
    }
    _abonelik = ref
        .read(logcatKanaliProvider)
        .canli()
        .listen(
          (s) => TaniKaydi.ekle(
            TaniTuru.gunluk,
            'logcat',
            s,
            seviye: logcatSeviyesi(s),
          ),
          onError: (Object h) {
            TaniKaydi.gunluk(
              'logcat',
              Redaksiyon.hataOzeti(h),
              seviye: TaniSeviyesi.hata,
            );
            _abonelik = null;
            if (ref.mounted) state = const LogcatDurumu(destekleniyor: false);
          },
        );
    state = LogcatDurumu(destekleniyor: state.destekleniyor, canli: true);
  }
}

final logcatProvider =
    NotifierProvider.autoDispose<LogcatNotifier, LogcatDurumu>(
      LogcatNotifier.new,
      name: 'logcatProvider',
    );

final RegExp _logcatSeviye = RegExp(r'^\S+\s+\S+\s+\d+\s+\d+\s+([VDIWEFA])\s');

/// `threadtime` biçimli logcat satırının seviyesi.
TaniSeviyesi logcatSeviyesi(String satir) =>
    switch (_logcatSeviye.firstMatch(satir)?[1]) {
      'W' => TaniSeviyesi.uyari,
      'E' || 'F' || 'A' => TaniSeviyesi.hata,
      _ => TaniSeviyesi.bilgi,
    };

/// Durum sekmesinin anlık alanları (istemci ADR-0039 §3). Kimlikler tam
/// gösterilir (tanı için gerekir; kişisel veri değildir); FID yalnızca ilk
/// 6 karakteriyle (push kaydından) gelir.
class TaniDurumuNotifier extends AsyncNotifier<Map<String, String>> {
  @override
  Future<Map<String, String>> build() async {
    final e2e = ref.watch(e2eCihazProvider);
    final kullanici = ref.watch(kendiKimligimProvider).value;
    final push = ref.watch(pushPlatformuProvider);
    String izin;
    try {
      izin = push.etkin ? (await push.izin()).name : 'kapalı derleme';
    } catch (h) {
      izin = Redaksiyon.hataOzeti(h);
    }
    String oturum;
    try {
      final liste = await MeApi(ref.read(apiClientProvider)).listSessions();
      oturum =
          liste.sessions
              .where((o) => o.current)
              .map((o) => o.sessionId)
              .firstOrNull ??
          '-';
    } catch (h) {
      oturum = Redaksiyon.hataOzeti(h);
    }
    final kayit = TaniKaydi.durum;
    return {
      'api': apiTabanAdresi,
      'sürüm': uygulamaSurumu.isEmpty ? '-' : uygulamaSurumu,
      'platform': defaultTargetPlatform.name,
      'kullanıcı': kullanici ?? '-',
      'oturum': oturum,
      'e2e.durum': e2e.durum.name,
      'e2e.cihaz': '${e2e.cihazId ?? '-'} #${e2e.cihazNo ?? '-'}',
      if (e2e.hata case final h?) 'e2e.hata': Redaksiyon.hataOzeti(h),
      'bildirim.izni': izin,
      'push.fid': kayit['push.fid'] ?? 'yok',
      ...kayit,
    };
  }
}

final taniDurumuProvider =
    AsyncNotifierProvider.autoDispose<TaniDurumuNotifier, Map<String, String>>(
      TaniDurumuNotifier.new,
      name: 'taniDurumuProvider',
    );
