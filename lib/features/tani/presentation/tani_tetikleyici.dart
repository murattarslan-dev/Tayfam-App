import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/zaman/zamanlayici.dart';
import 'package:tayfam/features/tani/application/tani_kilidi.dart';
import 'package:tayfam/features/tani/presentation/parola_penceresi.dart';
import 'package:tayfam/features/tani/presentation/tani_ekrani.dart';

/// [child]'a [penceredeki] süre içinde [gerekenDokunus] hızlı dokunuş
/// tanı ekranını açar (parola doğrulanmadıysa önce parola penceresi;
/// istemci ADR-0039 §2).
///
/// Yalnızca tanı derlemesinde (`if (taniEtkin)`) sarılır; kendisi bayrağa
/// bakmaz ki test edilebilsin. Dokunuşlar başka bir şeyi tetiklemez,
/// görünür geri bildirim vermez.
class TaniTetikleyici extends ConsumerStatefulWidget {
  const TaniTetikleyici({super.key, required this.child});

  static const int gerekenDokunus = 7;
  static const Duration penceredeki = Duration(seconds: 2);

  final Widget child;

  @override
  ConsumerState<TaniTetikleyici> createState() => _TaniTetikleyiciState();
}

class _TaniTetikleyiciState extends ConsumerState<TaniTetikleyici> {
  final List<DateTime> _dokunuslar = [];

  void _dokunuldu() {
    final simdi = ref.read(simdiProvider)();
    _dokunuslar
      ..add(simdi)
      ..removeWhere((z) => simdi.difference(z) > TaniTetikleyici.penceredeki);
    if (_dokunuslar.length >= TaniTetikleyici.gerekenDokunus) {
      _dokunuslar.clear();
      unawaited(taniAc(context, ref));
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _dokunuldu,
    child: widget.child,
  );
}

/// Kilit açıksa tanı ekranını açar; değilse parola penceresini gösterir ve
/// doğru parolada ekranı açar.
Future<void> taniAc(BuildContext context, WidgetRef ref) async {
  final gezgin = Navigator.of(context, rootNavigator: true);
  if (!ref.read(taniKilidiProvider).acik) {
    final acildi = await showDialog<bool>(
      context: context,
      // Dışarı dokunmak pencereyi kapatmaz; yalnızca "Vazgeç" (PS, 2026-12-11).
      barrierDismissible: false,
      builder: (_) => const ParolaPenceresi(),
    );
    if (acildi != true) return;
  }
  await gezgin.push(
    MaterialPageRoute<void>(builder: (_) => const TaniEkrani()),
  );
}
