import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/tani/tani_parolasi.dart';
import 'package:tayfam/core/zaman/zamanlayici.dart';

/// Parola denemesinin sonucu.
enum TaniDenemeSonucu {
  /// Henüz deneme yok.
  yok,

  /// Parola doğru; tanı ekranı bu süreç boyunca açık.
  dogru,

  /// Parola yanlış.
  yanlis,

  /// Çok fazla yanlış deneme; [TaniKilidiDurumu.kilitBitis]'e kadar
  /// deneme kabul edilmez.
  kilitli,
}

/// Tanı ekranı kilidinin durumu (yalnızca bellekte; istemci ADR-0039 §2).
@immutable
final class TaniKilidiDurumu {
  const TaniKilidiDurumu({
    this.acik = false,
    this.hesaplaniyor = false,
    this.yanlisSayisi = 0,
    this.kilitBitis,
    this.sonuc = TaniDenemeSonucu.yok,
  });

  /// Parola bu süreçte doğrulandı.
  final bool acik;

  /// PBKDF2 hesabı sürüyor.
  final bool hesaplaniyor;

  /// Ardışık yanlış deneme sayısı (kilitten sonra sıfırlanır).
  final int yanlisSayisi;

  /// Kilit varsa bitiş anı.
  final DateTime? kilitBitis;

  /// Son denemenin sonucu.
  final TaniDenemeSonucu sonuc;

  /// Kilitten önce kalan deneme.
  int get kalanDeneme => TaniKilidi.enCokDeneme - yanlisSayisi;

  TaniKilidiDurumu _ile({
    bool? acik,
    bool? hesaplaniyor,
    int? yanlisSayisi,
    DateTime? kilitBitis,
    bool kilidiKaldir = false,
    TaniDenemeSonucu? sonuc,
  }) => TaniKilidiDurumu(
    acik: acik ?? this.acik,
    hesaplaniyor: hesaplaniyor ?? this.hesaplaniyor,
    yanlisSayisi: yanlisSayisi ?? this.yanlisSayisi,
    kilitBitis: kilidiKaldir ? null : kilitBitis ?? this.kilitBitis,
    sonuc: sonuc ?? this.sonuc,
  );
}

/// Parolayı doğrulayan işlev (testler sahtesini verir).
final taniParolaDogrulayiciProvider = Provider<Future<bool> Function(String)>(
  (ref) => TaniParolasi.dogrula,
  name: 'taniParolaDogrulayiciProvider',
);

/// Tanı ekranının parola kilidi (istemci ADR-0039 §2).
///
/// - Doğru parolayla süreç boyunca açılır; uygulama yeniden başlayınca
///   (provider yeniden kurulunca) yine parola istenir. Hiçbir şey diske
///   yazılmaz.
/// - [enCokDeneme] ardışık yanlışta [kilitSuresi] boyunca deneme kabul
///   edilmez.
/// - Hesap PBKDF2 olduğu için ayrı isolate'tedir; sürerken yeni deneme
///   kabul edilmez.
class TaniKilidi extends Notifier<TaniKilidiDurumu> {
  static const int enCokDeneme = 5;
  static const Duration kilitSuresi = Duration(minutes: 5);

  @override
  TaniKilidiDurumu build() => const TaniKilidiDurumu();

  DateTime _simdi() => ref.read(simdiProvider)();

  /// Kilit sürüyorsa kalan süre; yoksa `null`.
  Duration? kalanKilit() {
    final bitis = state.kilitBitis;
    if (bitis == null) return null;
    final kalan = bitis.difference(_simdi());
    return kalan > Duration.zero ? kalan : null;
  }

  /// [parola]'yı dener; doğruysa `true`.
  Future<bool> dene(String parola) async {
    if (state.acik) return true;
    if (state.hesaplaniyor) return false;
    if (kalanKilit() != null) {
      state = state._ile(sonuc: TaniDenemeSonucu.kilitli);
      return false;
    }
    state = state._ile(hesaplaniyor: true, kilidiKaldir: true);
    bool dogru;
    try {
      dogru = await ref.read(taniParolaDogrulayiciProvider)(parola);
    } catch (_) {
      dogru = false;
    }
    if (!ref.mounted) return dogru;
    if (dogru) {
      state = const TaniKilidiDurumu(acik: true, sonuc: TaniDenemeSonucu.dogru);
      return true;
    }
    final yanlis = state.yanlisSayisi + 1;
    state = yanlis >= enCokDeneme
        ? TaniKilidiDurumu(
            kilitBitis: _simdi().add(kilitSuresi),
            sonuc: TaniDenemeSonucu.kilitli,
          )
        : state._ile(
            hesaplaniyor: false,
            yanlisSayisi: yanlis,
            sonuc: TaniDenemeSonucu.yanlis,
          );
    return false;
  }
}

/// Süreç boyunca tek kilit (kalıcı; ADR-0001 kural 4).
final taniKilidiProvider = NotifierProvider<TaniKilidi, TaniKilidiDurumu>(
  TaniKilidi.new,
  name: 'taniKilidiProvider',
);
