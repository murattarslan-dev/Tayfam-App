import 'package:flutter/material.dart';

import 'package:tayfam/core/reklam/reklam_platformu.dart';

/// Testlerde reklam ağının yerine geçen sahte platform: gerçek ağ yok.
/// İstekleri kaydeder; [dolu] ise her isteğe [SahteReklam] döner.
final class SahteReklamPlatformu implements ReklamPlatformu {
  SahteReklamPlatformu({this.dolu = true, this.etkin = true});

  /// `false` ise her istek "yüklenemedi" (`null`) döner.
  bool dolu;

  @override
  final bool etkin;

  /// Gelen istekler, sırasıyla.
  final List<ReklamIstegi> istekler = [];

  /// Verilen reklamlar, sırasıyla.
  final List<SahteReklam> reklamlar = [];

  int baslatma = 0;

  @override
  Future<void> baslat() async => baslatma++;

  @override
  Future<YuklenenReklam?> yukle(ReklamIstegi istek) async {
    istekler.add(istek);
    if (!dolu) return null;
    final reklam = SahteReklam(istek);
    reklamlar.add(reklam);
    return reklam;
  }
}

/// Yerel görünümün yerine etiket metnini çizen sahte reklam.
final class SahteReklam implements YuklenenReklam {
  SahteReklam(this.istek);

  final ReklamIstegi istek;
  int birakma = 0;

  @override
  Widget gorunum() => SahteReklamGorunumu(istek: istek);

  @override
  void birak() => birakma++;
}

/// Sahte yerel görünüm: yalnızca "Reklam" / "Ad" etiketi.
class SahteReklamGorunumu extends StatelessWidget {
  const SahteReklamGorunumu({super.key, required this.istek});

  final ReklamIstegi istek;

  @override
  Widget build(BuildContext context) => Text(istek.gorunum.etiket);
}
