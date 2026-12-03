import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:tayfam/core/reklam/admob_reklam_platformu.dart';

void main() {
  group('istek yapılandırması (ADR-0037 §4)', () {
    test('en yüksek içerik derecesi T (genç, 13+)', () {
      expect(
        reklamIstekYapilandirmasi().maxAdContentRating,
        MaxAdContentRating.t,
      );
    });

    test('MA (yetişkin) ve derecesiz hiçbir zaman', () {
      final derece = reklamIstekYapilandirmasi().maxAdContentRating;
      expect(derece, isNot(MaxAdContentRating.ma));
      expect(derece, isNot(MaxAdContentRating.unspecified));
      expect(derece, isNotNull);
    });
  });
}
