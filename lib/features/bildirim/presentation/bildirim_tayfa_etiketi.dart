import 'package:flutter/material.dart';

import 'package:tayfam/core/tema/tema.dart';

/// Bildirim satırındaki ve rozet kartındaki tayfa adı etiketi (tasarım:
/// 22 px hap, çizgi kenarlı). [kartZemini] `true` ise kart rengi (okunmamış
/// satırın tint zemini ya da rozet kartının mango zemini üstünde), değilse
/// sayfa zemini.
class BildirimTayfaEtiketi extends StatelessWidget {
  const BildirimTayfaEtiketi({
    super.key,
    required this.ad,
    required this.kartZemini,
  });

  final String ad;
  final bool kartZemini;

  @override
  Widget build(BuildContext context) {
    final r = context.renkler;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: kartZemini ? r.kart : r.zemin,
        shape: StadiumBorder(
          side: BorderSide(color: r.cizgi, width: TayfamSizes.kenar),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TayfamSpacing.s8),
        child: Text(
          ad,
          style: context.yazi.labelMedium?.copyWith(color: r.metinGovde),
        ),
      ),
    );
  }
}
