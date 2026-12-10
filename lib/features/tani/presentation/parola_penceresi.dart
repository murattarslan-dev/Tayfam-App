import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/tema/tema.dart';
import 'package:tayfam/features/tani/application/tani_kilidi.dart';
import 'package:tayfam/l10n/app_localizations.dart';

/// Tanı ekranının parola penceresi (istemci ADR-0039 §2). Doğru parolada
/// `true` ile kapanır.
class ParolaPenceresi extends ConsumerStatefulWidget {
  const ParolaPenceresi({super.key});

  @override
  ConsumerState<ParolaPenceresi> createState() => _ParolaPenceresiState();
}

class _ParolaPenceresiState extends ConsumerState<ParolaPenceresi> {
  final TextEditingController _parola = TextEditingController();

  @override
  void dispose() {
    _parola.dispose();
    super.dispose();
  }

  Future<void> _dene() async {
    final gezgin = Navigator.of(context);
    final dogru = await ref
        .read(taniKilidiProvider.notifier)
        .dene(_parola.text);
    _parola.clear();
    if (dogru && mounted) gezgin.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final m = AppLocalizations.of(context);
    final durum = ref.watch(taniKilidiProvider);
    final kalan = ref.read(taniKilidiProvider.notifier).kalanKilit();
    final hata = switch (durum.sonuc) {
      TaniDenemeSonucu.yanlis => m.tani_parola_yanlis(durum.kalanDeneme),
      TaniDenemeSonucu.kilitli => m.tani_parola_kilitli(
        ((kalan ?? TaniKilidi.kilitSuresi).inSeconds / 60).ceil(),
      ),
      _ => null,
    };
    return AlertDialog(
      title: Text(m.tani_parola_baslik),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('tani-parola'),
            controller: _parola,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            enabled: !durum.hesaplaniyor,
            decoration: InputDecoration(
              labelText: m.tani_parola_etiketi,
              errorText: hata,
              errorMaxLines: 3,
            ),
            onSubmitted: (_) => unawaited(_dene()),
          ),
          if (durum.hesaplaniyor) ...[
            const SizedBox(height: TayfamSpacing.s16),
            Row(
              children: [
                const SizedBox.square(
                  dimension: TayfamSpacing.s20,
                  child: CircularProgressIndicator(),
                ),
                const SizedBox(width: TayfamSpacing.s12),
                Flexible(child: Text(m.tani_parola_hesaplaniyor)),
              ],
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(m.tani_vazgec),
        ),
        FilledButton(
          key: const ValueKey('tani-parola-ac'),
          onPressed: durum.hesaplaniyor ? null : () => unawaited(_dene()),
          child: Text(m.tani_parola_ac),
        ),
      ],
    );
  }
}
