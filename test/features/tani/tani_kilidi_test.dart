import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/zaman/zamanlayici.dart';
import 'package:tayfam/features/tani/application/tani_kilidi.dart';

void main() {
  late DateTime simdi;
  late List<String> denenen;

  ProviderContainer kap({String dogru = 'dogru'}) => ProviderContainer.test(
    overrides: [
      simdiProvider.overrideWithValue(() => simdi),
      taniParolaDogrulayiciProvider.overrideWithValue((p) async {
        denenen.add(p);
        return p == dogru;
      }),
    ],
  );

  setUp(() {
    simdi = DateTime.utc(2026, 12, 10, 12);
    denenen = [];
  });

  test('doğru parola süreç boyunca açar; sonraki deneme hesaplanmaz', () async {
    final k = kap();
    final n = k.read(taniKilidiProvider.notifier);
    expect(await n.dene('dogru'), isTrue);
    expect(k.read(taniKilidiProvider).acik, isTrue);
    expect(await n.dene('başka'), isTrue);
    expect(denenen, ['dogru']);
  });

  test('yeni süreçte (yeni kapsayıcı) yine kapalıdır', () async {
    final k1 = kap();
    await k1.read(taniKilidiProvider.notifier).dene('dogru');
    final k2 = kap();
    expect(k2.read(taniKilidiProvider).acik, isFalse);
  });

  test('yanlış parola kalan denemeyi azaltır', () async {
    final k = kap();
    final n = k.read(taniKilidiProvider.notifier);
    expect(await n.dene('a'), isFalse);
    final d = k.read(taniKilidiProvider);
    expect(d.sonuc, TaniDenemeSonucu.yanlis);
    expect(d.kalanDeneme, 4);
  });

  test(
    '5 yanlışta 5 dk kilit; kilitteyken doğru parola bile denenmez',
    () async {
      final k = kap();
      final n = k.read(taniKilidiProvider.notifier);
      for (var i = 0; i < 5; i++) {
        await n.dene('yanlis$i');
      }
      expect(k.read(taniKilidiProvider).sonuc, TaniDenemeSonucu.kilitli);
      expect(n.kalanKilit(), const Duration(minutes: 5));
      simdi = simdi.add(const Duration(minutes: 4, seconds: 59));
      expect(await n.dene('dogru'), isFalse);
      expect(denenen, hasLength(5));
      expect(k.read(taniKilidiProvider).sonuc, TaniDenemeSonucu.kilitli);
      simdi = simdi.add(const Duration(seconds: 1));
      expect(n.kalanKilit(), isNull);
      expect(await n.dene('dogru'), isTrue);
    },
  );

  test('doğrulayıcı hata verirse yanlış sayılır', () async {
    final k = ProviderContainer.test(
      overrides: [
        taniParolaDogrulayiciProvider.overrideWithValue(
          (_) async => throw StateError('isolate'),
        ),
      ],
    );
    expect(await k.read(taniKilidiProvider.notifier).dene('x'), isFalse);
    expect(k.read(taniKilidiProvider).sonuc, TaniDenemeSonucu.yanlis);
  });
}
