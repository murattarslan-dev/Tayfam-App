# Sürüm notu şablonu

Play Console'da her sürümün "Bu sürümdeki yenilikler" alanına yazılır
(ADR-0018 §10, issue #71). Play bir dil için en fazla **500 karakter** kabul
eder. Not iki dildedir (ADR-0035): Türkçe metin sen dilindedir, İngilizce
metin onun karşılığıdır; kullanıcı verisi, iç adres veya teknik ayrıntı
içermez.

## Sürüm hazırlığı

Adımlar [`docs/runbooks/surum-cikarma.md`](runbooks/surum-cikarma.md)'dedir
(ADR-0029). Not, `play/surum-notu.tr-TR.txt`'ye ve İngilizcesi
`play/surum-notu.en-US.txt`'ye yazılır ve sürüm numarası
PR'ıyla `dev`'e girer; `main`'e birleşmede Play'e otomatik gider, etiket
otomatik atılır, `versionCode` CI'da hesaplanır.

## Şablon

```
<tr-TR>
Tayfam X.Y.Z
• Yeni: <bir cümle>
• İyileştirme: <bir cümle>
• Düzeltme: <bir cümle>
Geri bildirimini test grubuna iletebilirsin.
</tr-TR>
<en-US>
Tayfam X.Y.Z
• New: <one sentence>
• Improvement: <one sentence>
• Fix: <one sentence>
You can send your feedback to the test group.
</en-US>
```

## Örnek (ilk dahili test)

```
<tr-TR>
Tayfam 0.1.0 – ilk dahili test
• Tayfalar, etkinlikler, duyurular, anketler ve soru-cevap
• Davet linkleri, arkadaşlık ve sohbet
Bir sorun görürsen test grubuna yazman yeterli.
</tr-TR>
```
