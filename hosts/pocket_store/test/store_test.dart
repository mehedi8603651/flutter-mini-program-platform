import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_store/catalog.dart';

void main() {
  test('catalog rejects ambiguous IDs and paths', () {
    for (final id in ['../escape', 'other/app', 'APP', '']) {
      expect(
        () => parseCatalog(
          '{"apps":[{"id":"$id","version":"1.0.0","title":"Demo"}]}',
        ),
        throwsFormatException,
      );
    }
    const item = '{"id":"cart","version":"1.0.0","title":"Demo"}';
    expect(() => parseCatalog('{"apps":[$item,$item]}'), throwsFormatException);
    expect(parseCatalog('{"apps":[$item]}').single.id, 'cart');
  });
}
