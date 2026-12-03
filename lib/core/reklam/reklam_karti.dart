import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/bilesenler/tayfam_kart.dart';
import 'package:tayfam/core/katalog/katalog_notifier.dart';
import 'package:tayfam/core/oturum/oturum_durumu.dart';
import 'package:tayfam/core/reklam/reklam_ayarlari.dart';
import 'package:tayfam/core/reklam/reklam_baglami.dart';
import 'package:tayfam/core/reklam/reklam_gorunumu.dart';
import 'package:tayfam/core/reklam/reklam_platformu.dart';
import 'package:tayfam/l10n/app_localizations.dart';

/// Bir reklam kartının kimliği: yer, ham bağlam (katalog süzgecinden
/// geçip etikete çevrilmeden önceki anahtarlar) ve görünüm ayarı.
@immutable
final class ReklamTalebi {
  const ReklamTalebi({
    required this.yer,
    required this.gorunum,
    this.turAnahtari,
    this.ilgiAlanlari = const [],
  });

  final ReklamYeri yer;
  final ReklamGorunumAyari gorunum;

  /// Etkinlik türü anahtarı (yalnızca etkinlik detayında).
  final String? turAnahtari;

  /// Tayfanın ilgi alanı anahtarları.
  final List<String> ilgiAlanlari;

  @override
  bool operator ==(Object other) =>
      other is ReklamTalebi &&
      other.yer == yer &&
      other.gorunum == gorunum &&
      other.turAnahtari == turAnahtari &&
      listEquals(other.ilgiAlanlari, ilgiAlanlari);

  @override
  int get hashCode =>
      Object.hash(yer, gorunum, turAnahtari, Object.hashAll(ilgiAlanlari));
}

/// Bir reklam kartının yüklenmiş reklamı (ADR-0037 §2): yüklenemezse,
/// reklam kapalıysa ya da oturum açık değilse `null`.
///
/// `autoDispose`: kart ağaçtan çıkınca reklam bırakılır. Oturum durumunu
/// izler; oturum kapanınca reklam bırakılıp durum sıfırlanır (ADR-0001
/// kural 8). Hata durumunda yeniden denenmez: yeni bir istek ancak kart
/// yeniden açılınca yapılır.
class ReklamNotifier extends AsyncNotifier<YuklenenReklam?> {
  ReklamNotifier(this.talep);

  final ReklamTalebi talep;

  @override
  Future<YuklenenReklam?> build() async {
    if (ref.watch(oturumDurumuProvider) != OturumDurumu.acik) return null;
    final platform = ref.watch(reklamPlatformuProvider);
    if (!platform.etkin) return null;
    final istek = ReklamIstegi(
      yer: talep.yer,
      anahtarKelimeler: reklamBaglami(
        katalog: ref.read(katalogProvider).value,
        turAnahtari: talep.turAnahtari,
        ilgiAlanlari: talep.ilgiAlanlari,
      ),
      gorunum: talep.gorunum,
    );
    YuklenenReklam? reklam;
    try {
      reklam = await platform.yukle(istek);
    } on Object {
      return null;
    }
    if (reklam == null) return null;
    if (!ref.mounted) {
      reklam.birak();
      return null;
    }
    final yuklenen = reklam;
    ref.onDispose(yuklenen.birak);
    return yuklenen;
  }
}

Duration? _yenidenDenemeYok(int deneme, Object hata) => null;

/// Reklam kartlarının durumu; kart başına bir istek.
final reklamProvider = AsyncNotifierProvider.autoDispose
    .family<ReklamNotifier, YuklenenReklam?, ReklamTalebi>(
      ReklamNotifier.new,
      name: 'reklamProvider',
      retry: _yenidenDenemeYok,
    );

/// Native reklam kartı (ADR-0037; `tayfam/18-reklam.md`).
///
/// Çerçeve ana sayfa ve etkinlik detayındaki kartlarla aynıdır
/// ([TayfamKart]); içini yerel görünüm (platform view) tema token'larıyla
/// çizer: görünür "Reklam" etiketi, AdChoices, görsel, ikon, başlık,
/// reklamveren, gövde ve eylem düğmesi. Yalnızca reklam öğeleri
/// tıklanabilir; kartın zemini ve etiket tıklanmaz.
///
/// Reklam yüklenene kadar ve yüklenemezse kart **hiç** çizilmez: iskelet,
/// boşluk ya da [ustBosluk] kalmaz. Yerleşim kuralı (ekran başına en çok
/// bir kart, yalnızca [ReklamYeri]'ndeki ekranlar) çağıran ekrandadır ve
/// testle sabitlenir.
class ReklamKarti extends ConsumerWidget {
  const ReklamKarti({
    super.key,
    required this.yer,
    this.turAnahtari,
    this.ilgiAlanlari = const [],
    this.ustBosluk = 0,
  });

  final ReklamYeri yer;

  /// Etkinlik türü anahtarı; yalnızca katalogdaysa bağlam olarak gider.
  final String? turAnahtari;

  /// Tayfanın ilgi alanı anahtarları; yalnızca katalogdakiler gider.
  final List<String> ilgiAlanlari;

  /// Kart görünürse üstünde bırakılan boşluk.
  final double ustBosluk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(reklamPlatformuProvider).etkin) {
      return const SizedBox.shrink();
    }
    final gorunum = ReklamGorunumAyari.baglamdan(context);
    final talep = ReklamTalebi(
      yer: yer,
      gorunum: gorunum,
      turAnahtari: turAnahtari,
      ilgiAlanlari: List.unmodifiable(ilgiAlanlari),
    );
    final reklam = ref.watch(reklamProvider(talep)).value;
    if (reklam == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: ustBosluk),
      child: Semantics(
        container: true,
        label: AppLocalizations.of(context).reklam_karti_erisilebilirlik,
        child: TayfamKart(
          child: LayoutBuilder(
            builder: (context, sinir) => SizedBox(
              height: gorunum.icerikYuksekligi(sinir.maxWidth),
              child: reklam.gorunum(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Uygulama başında reklam SDK'sını başlatır (yalnızca Android/iOS;
/// `main.dart`). Hata fırlatmaz.
void reklamlariBaslat(ReklamPlatformu platform) {
  if (platform.etkin) unawaited(platform.baslat());
}
