import 'package:flutter_test/flutter_test.dart';
import 'package:mithan/services/update_service.dart';

void main() {
  test('manifest parses and compares by versionCode', () {
    final i = UpdateInfo.parse('{"versionCode":7,"versionName":"1.1.1","apkUrl":"https://x/y.apk","size":10,"sha256":"AB","changelogAr":"ت"}')!;
    expect(i.code, 7);
    expect(i.sha256, 'ab');
    expect(i.code > 6, true);
    expect(i.code > 7, false);
  });
  test('rejects bad manifests', () {
    expect(UpdateInfo.parse('{"versionCode":"7","apkUrl":"https://x"}'), isNull);
    expect(UpdateInfo.parse('{"versionCode":7,"apkUrl":"http://x"}'), isNull);
    expect(UpdateInfo.parse('[]'), isNull);
  });
}
