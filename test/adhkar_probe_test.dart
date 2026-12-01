import 'package:flutter_test/flutter_test.dart';
import 'package:mithan/services/data_repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('loadAdhkar completes', () async {
    final d = await loadAdhkar().timeout(const Duration(seconds: 10), onTimeout: () => throw 'TIMEOUT');
    print('CHAPTERS ${d.chapters.length} buckets ${d.buckets.length}');
  });
}
