// ARB metinlerindeki ICU yapısının özeti (ADR-0035 "Denetim").
//
// gen_l10n'in kabul ettiği alt küme okunur: `{ad}` basit yer tutucu,
// `{ad, plural, …}` ve `{ad, select, …}` karmaşık yer tutucu. Kesme işareti
// kaçırması kullanılmaz (l10n.yaml'da `use-escaping` kapalı); metindeki
// `'` düz karakterdir.

/// Bir ARB metnindeki yer tutucular ve ICU seçimleri.
final class IcuOzeti {
  IcuOzeti._(this.yerTutucular, this.secimler);

  /// Metinde geçen bütün yer tutucu adları (iç içe olanlar dahil).
  final Set<String> yerTutucular;

  /// Karmaşık yer tutucular: ad → (tür, durum anahtarları). Aynı ad birden
  /// çok kez geçerse durumlar birleştirilir.
  final Map<String, (String, Set<String>)> secimler;

  /// [metin]'i okur; ICU olarak çözülemezse [FormatException] fırlatır.
  factory IcuOzeti.oku(String metin) {
    final okuyucu = _Okuyucu(metin);
    okuyucu.mesaj(ustDuzey: true);
    return IcuOzeti._(okuyucu.yerTutucular, okuyucu.secimler);
  }
}

final RegExp _ad = RegExp(r'[A-Za-z_][A-Za-z0-9_]*');

final class _Okuyucu {
  _Okuyucu(this.metin);

  final String metin;
  int i = 0;
  final Set<String> yerTutucular = {};
  final Map<String, (String, Set<String>)> secimler = {};

  /// Bir mesaj okur; üst düzeyde metin sonuna, iç düzeyde eşleşen `}`'e
  /// kadar (kapanış tüketilmez).
  void mesaj({required bool ustDuzey}) {
    while (i < metin.length) {
      final c = metin[i];
      if (c == '{') {
        _arguman();
      } else if (c == '}') {
        if (ustDuzey) _hata('fazladan "}"');
        return;
      } else {
        i++;
      }
    }
    if (!ustDuzey) _hata('kapanmayan "{"');
  }

  void _arguman() {
    i++; // {
    _bosluk();
    final ad = _adOku();
    _bosluk();
    if (_bak('}')) {
      i++;
      yerTutucular.add(ad);
      return;
    }
    _bekle(',');
    _bosluk();
    final tur = _adOku();
    if (tur != 'plural' && tur != 'select') {
      _hata('"$ad" için bilinmeyen tür "$tur"');
    }
    _bosluk();
    _bekle(',');
    yerTutucular.add(ad);
    final durumlar = secimler.putIfAbsent(ad, () => (tur, <String>{})).$2;
    _bosluk();
    while (!_bak('}')) {
      final bas = i;
      while (i < metin.length && metin[i] != '{' && metin[i] != '}') {
        i++;
      }
      final durum = metin.substring(bas, i).trim();
      if (durum.isEmpty || !_bak('{')) _hata('"$ad" içinde durum anahtarı');
      durumlar.add(durum);
      i++; // {
      mesaj(ustDuzey: false);
      _bekle('}');
      _bosluk();
    }
    i++; // }
  }

  String _adOku() {
    final m = _ad.matchAsPrefix(metin, i);
    if (m == null) _hata('yer tutucu adı bekleniyor');
    i = m.end;
    return m.group(0)!;
  }

  void _bosluk() {
    while (i < metin.length && metin[i].trim().isEmpty) {
      i++;
    }
  }

  bool _bak(String c) => i < metin.length && metin[i] == c;

  void _bekle(String c) {
    if (!_bak(c)) _hata('"$c" bekleniyor');
    i++;
  }

  Never _hata(String neden) =>
      throw FormatException('ICU okunamadı ($neden)', metin, i);
}
