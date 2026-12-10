import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:tayfam/core/tani/tani_kaydi.dart';
import 'package:tayfam/core/tema/tema.dart';
import 'package:tayfam/features/tani/application/tani_kayitlari.dart';
import 'package:tayfam/l10n/app_localizations.dart';

/// Tanı ekranı (istemci ADR-0039 §3): Logcat, REST, Soket, Durum ve
/// Adımlar sekmeleri. Bütün satırlar kayda girerken redakte edilmiştir;
/// "Paylaş" ve "Kopyala" aynı redakte metni dışa verir.
class TaniEkrani extends ConsumerWidget {
  const TaniEkrani({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = AppLocalizations.of(context);
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(m.tani_baslik),
          actions: [
            IconButton(
              tooltip: m.tani_kopyala,
              icon: const Icon(Icons.copy_outlined),
              onPressed: () => unawaited(_kopyala(context, ref)),
            ),
            IconButton(
              tooltip: m.tani_paylas,
              icon: const Icon(Icons.share_outlined),
              onPressed: () => unawaited(_paylas(ref)),
            ),
            IconButton(
              tooltip: m.tani_temizle,
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: TaniKaydi.temizle,
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: m.tani_sekme_logcat),
              Tab(text: m.tani_sekme_rest),
              Tab(text: m.tani_sekme_soket),
              Tab(text: m.tani_sekme_durum),
              Tab(text: m.tani_sekme_adimlar),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _LogcatSekmesi(),
            _KayitListesi(tur: TaniTuru.rest),
            _KayitListesi(tur: TaniTuru.soket),
            _DurumSekmesi(),
            _KayitListesi(tur: TaniTuru.adim),
          ],
        ),
      ),
    );
  }

  static Future<String> _metin(WidgetRef ref) async {
    Map<String, String> durum;
    try {
      durum = await ref.read(taniDurumuProvider.future);
    } catch (_) {
      durum = const {};
    }
    return TaniKaydi.disaAktar(ekDurum: durum);
  }

  static Future<void> _kopyala(BuildContext context, WidgetRef ref) async {
    final mesaj = ScaffoldMessenger.of(context);
    final metin = AppLocalizations.of(context).tani_kopyalandi;
    await Clipboard.setData(ClipboardData(text: await _metin(ref)));
    mesaj.showSnackBar(SnackBar(content: Text(metin)));
  }

  static Future<void> _paylas(WidgetRef ref) async {
    await SharePlus.instance.share(ShareParams(text: await _metin(ref)));
  }
}

/// Metin ve seviye filtresi.
class _Suzgec extends StatelessWidget {
  const _Suzgec({
    required this.metin,
    required this.seviye,
    required this.seviyeDegisti,
  });

  final TextEditingController metin;
  final TaniSeviyesi seviye;
  final ValueChanged<TaniSeviyesi> seviyeDegisti;

  @override
  Widget build(BuildContext context) {
    final m = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TayfamSpacing.s12,
        TayfamSpacing.s8,
        TayfamSpacing.s12,
        TayfamSpacing.s4,
      ),
      child: Wrap(
        spacing: TayfamSpacing.s8,
        runSpacing: TayfamSpacing.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: TayfamSizes.okumaGenisligi,
            ),
            child: TextField(
              controller: metin,
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search),
                hintText: m.tani_filtre_ipucu,
              ),
            ),
          ),
          SegmentedButton<TaniSeviyesi>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: TaniSeviyesi.bilgi,
                label: Text(m.tani_seviye_tumu),
              ),
              ButtonSegment(
                value: TaniSeviyesi.uyari,
                label: Text(m.tani_seviye_uyari),
              ),
              ButtonSegment(
                value: TaniSeviyesi.hata,
                label: Text(m.tani_seviye_hata),
              ),
            ],
            selected: {seviye},
            onSelectionChanged: (s) => seviyeDegisti(s.first),
          ),
        ],
      ),
    );
  }
}

/// Bir türün satırları, en yenisi üstte; süzgeçle.
class _KayitListesi extends ConsumerStatefulWidget {
  const _KayitListesi({required this.tur, this.ust});

  final TaniTuru tur;

  /// Süzgecin altında, listenin üstünde ek denetimler (logcat).
  final Widget? ust;

  @override
  ConsumerState<_KayitListesi> createState() => _KayitListesiState();
}

class _KayitListesiState extends ConsumerState<_KayitListesi> {
  final TextEditingController _metin = TextEditingController();
  TaniSeviyesi _seviye = TaniSeviyesi.bilgi;

  @override
  void initState() {
    super.initState();
    _metin.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _metin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(taniKayitSurumuProvider);
    final m = AppLocalizations.of(context);
    final aranan = _metin.text;
    final satirlar = TaniKaydi.satirlar(widget.tur)
        .where(
          (s) =>
              s.seviye.index >= _seviye.index &&
              (aranan.isEmpty ||
                  s.metin.contains(aranan) ||
                  s.etiket.contains(aranan) ||
                  (s.ayrinti?.contains(aranan) ?? false)),
        )
        .toList()
        .reversed
        .toList();
    // Süzgeç ve denetimler listenin ilk öğeleridir: büyük yazıda ve dar
    // ekranda satırlara yer kalır (sabit başlık listeyi sıkıştırmaz).
    final ust = <Widget>[
      _Suzgec(
        metin: _metin,
        seviye: _seviye,
        seviyeDegisti: (s) => setState(() => _seviye = s),
      ),
      ?widget.ust,
      if (satirlar.isEmpty)
        Padding(
          padding: const EdgeInsets.all(TayfamSpacing.s24),
          child: Center(child: Text(m.tani_bos)),
        ),
    ];
    return ListView.separated(
      itemCount: ust.length + satirlar.length,
      separatorBuilder: (_, i) => i < ust.length - 1
          ? const SizedBox.shrink()
          : const Divider(height: 1),
      itemBuilder: (context, i) =>
          i < ust.length ? ust[i] : _Satir(satir: satirlar[i - ust.length]),
    );
  }
}

/// Ayrıntıyı alt satıra indiren ayraç (kullanıcı metni değildir).
const String _satirSonu = '\u000A';

class _Satir extends StatelessWidget {
  const _Satir({required this.satir});

  final TaniSatiri satir;

  @override
  Widget build(BuildContext context) {
    final renkler = context.renkler;
    final renk = switch (satir.seviye) {
      TaniSeviyesi.hata => renkler.hataMetni,
      TaniSeviyesi.uyari => renkler.narMetin,
      TaniSeviyesi.bilgi => renkler.metin,
    };
    final saat = satir.zaman.toIso8601String().substring(11, 23);
    final ayrinti = satir.ayrinti;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TayfamSpacing.s12,
        vertical: TayfamSpacing.s4,
      ),
      child: SelectableText.rich(
        TextSpan(
          style: context.yazi.bodySmall,
          children: [
            TextSpan(
              text: '$saat [${satir.etiket}] ',
              style: TextStyle(color: renkler.metinIkincil),
            ),
            TextSpan(
              text: satir.metin,
              style: TextStyle(color: renk),
            ),
            if (ayrinti != null && ayrinti.isNotEmpty)
              TextSpan(
                text: '$_satirSonu$ayrinti',
                style: TextStyle(color: renkler.metinIkincil),
              ),
          ],
        ),
      ),
    );
  }
}

class _LogcatSekmesi extends ConsumerWidget {
  const _LogcatSekmesi();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = AppLocalizations.of(context);
    final durum = ref.watch(logcatProvider);
    final notifier = ref.read(logcatProvider.notifier);
    return _KayitListesi(
      tur: TaniTuru.gunluk,
      ust: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TayfamSpacing.s12),
        child: durum.destekleniyor
            ? Wrap(
                spacing: TayfamSpacing.s8,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.download_outlined),
                    label: Text(m.tani_logcat_dokum),
                    onPressed: () => unawaited(notifier.dokumAl()),
                  ),
                  OutlinedButton.icon(
                    icon: Icon(
                      durum.canli ? Icons.stop_outlined : Icons.play_arrow,
                    ),
                    label: Text(
                      durum.canli ? m.tani_logcat_durdur : m.tani_logcat_canli,
                    ),
                    onPressed: notifier.canliDegistir,
                  ),
                ],
              )
            : Text(m.tani_logcat_desteklenmiyor, style: context.yazi.bodySmall),
      ),
    );
  }
}

class _DurumSekmesi extends ConsumerWidget {
  const _DurumSekmesi();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(taniKayitSurumuProvider);
    final m = AppLocalizations.of(context);
    final durum = ref.watch(taniDurumuProvider);
    final alanlar = durum.value ?? TaniKaydi.durum;
    return ListView(
      padding: const EdgeInsets.all(TayfamSpacing.s12),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.refresh),
            label: Text(m.tani_durum_yenile),
            onPressed: () => ref.invalidate(taniDurumuProvider),
          ),
        ),
        if (durum.isLoading) const LinearProgressIndicator(),
        for (final MapEntry(:key, :value) in alanlar.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TayfamSpacing.s4),
            child: SelectableText.rich(
              TextSpan(
                style: context.yazi.bodyMedium,
                children: [
                  TextSpan(
                    text: '$key: ',
                    style: TextStyle(color: context.renkler.metinIkincil),
                  ),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
