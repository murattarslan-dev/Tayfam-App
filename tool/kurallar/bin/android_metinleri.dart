// Push bildirimlerinin Android string kaynağını ARB'den üretir (istemci
// ADR-0019 §4).
//
//   dart run tool/kurallar/bin/android_metinleri.dart [--kok <dizin>]
//
// lib/l10n/app_<dil>.arb dosyalarındaki `push_<tür>_title|body` anahtarlarını
// dilin string kaynağına yazar: varsayılan dil (en) values/strings.xml'e,
// diğerleri values-<dil>/strings.xml'e (ADR-0035). Kural betiği
// (`android-metinleri`) dosyaların güncel olduğunu denetler.

import 'dart:io';

import '../kurallar.dart';

void main(List<String> args) {
  var kok = Directory.current;
  if (args.length == 2 && args[0] == '--kok') {
    kok = Directory(args[1]);
  } else if (args.isNotEmpty) {
    stderr.writeln(
      'Kullanım: dart run tool/kurallar/bin/android_metinleri.dart '
      '[--kok <dizin>]',
    );
    exitCode = 64;
    return;
  }
  final l10n = Directory('${kok.path}/lib/l10n');
  final arbler = l10n.listSync().whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final dosya in arbler) {
    final yol = 'lib/l10n/${dosya.uri.pathSegments.last}';
    final dil = arbDili(yol);
    if (dil == null) continue;
    final arb = dosya.readAsStringSync();
    final hedef = File('${kok.path}/${androidMetinDosyasi(dil)}');
    hedef.parent.createSync(recursive: true);
    hedef.writeAsStringSync(androidMetinleriniUret(arb, kaynak: yol));
    stdout.writeln(
      '${androidMetinDosyasi(dil)}: ${androidMetinleri(arb).length} metin yazıldı.',
    );
  }
}
