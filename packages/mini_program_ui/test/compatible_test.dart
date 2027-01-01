import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('portable feature alternatives are explicit', () {
    final json = MpCompatible(
      feature: MpRuntimeFeature.responsiveImage,
      child: MpText('new'),
      fallback: MpText('old'),
    ).toJson();
    expect(json['type'], 'compatible');
    expect((json['props'] as Map)['feature'], 'image.responsive');
    expect(json['children'], hasLength(2));
  });
}
