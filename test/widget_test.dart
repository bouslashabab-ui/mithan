import 'package:flutter_test/flutter_test.dart';
import 'package:mithan/core/l10n.dart';
import 'package:mithan/services/prayer_service.dart';

void main() {
  test('localisation falls back and Arabic digits work', () {
    expect(const L('ar').s('أ', 'a'), 'أ');
    expect(const L('en').s('أ', 'a'), 'a');
    expect(toArabicDigits('12:30'), '١٢:٣٠');
  });
}
