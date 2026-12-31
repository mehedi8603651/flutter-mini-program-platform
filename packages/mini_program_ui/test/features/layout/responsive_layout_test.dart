import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('responsive screen layout serializes deterministically', () {
    expect(
      MpPage(
        breakpoints: const MpResponsiveBreakpoints(
          mediumMinWidth: 720,
          expandedMinWidth: 1100,
        ),
        child: MpConstrainedContent(
          maxWidth: 960,
          paddingHorizontal: 20,
          child: MpResponsive(
            compact: MpText('Compact'),
            medium: MpText('Medium'),
            expanded: MpText('Expanded'),
          ),
        ),
      ).toJson(),
      <String, Object?>{
        'type': 'page',
        'props': <String, Object?>{
          'breakpoints': <String, Object?>{
            'expandedMinWidth': 1100,
            'mediumMinWidth': 720,
          },
          'safeArea': true,
        },
        'children': <Object?>[
          <String, Object?>{
            'type': 'constrainedContent',
            'props': <String, Object?>{
              'maxWidth': 960,
              'paddingHorizontal': 20,
            },
            'children': <Object?>[
              <String, Object?>{
                'type': 'responsive',
                'props': <String, Object?>{
                  'hasExpanded': true,
                  'hasMedium': true,
                },
                'children': <Object?>[
                  _textNode('Compact'),
                  _textNode('Medium'),
                  _textNode('Expanded'),
                ],
              },
            ],
          },
        ],
      },
    );
  });

  test('responsive variants and adaptive grids keep bounded metadata', () {
    expect(
      MpResponsive(
        compact: MpText('Compact'),
        expanded: MpText('Expanded'),
      ).toJson()['props'],
      <String, Object?>{'hasExpanded': true, 'hasMedium': false},
    );
    expect(
      MpGrid(
        minItemWidth: 180,
        maxColumns: 4,
        spacing: 12,
        children: <MpNode>[MpText('One'), MpText('Two')],
      ).toJson()['props'],
      <String, Object?>{'maxColumns': 4, 'minItemWidth': 180, 'spacing': 12},
    );
  });

  test('responsive authoring rejects invalid dimensions and grid modes', () {
    expect(
      () => MpPage(
        breakpoints: const MpResponsiveBreakpoints(
          mediumMinWidth: 840,
          expandedMinWidth: 600,
        ),
        child: MpText('Invalid'),
      ),
      throwsArgumentError,
    );
    expect(
      () => MpConstrainedContent(child: MpText('Invalid'), maxWidth: 0),
      throwsArgumentError,
    );
    expect(
      () => MpGrid(
        columns: 2,
        minItemWidth: 180,
        children: <MpNode>[MpText('Invalid')],
      ),
      throwsArgumentError,
    );
    expect(
      () => MpGrid(maxColumns: 4, children: <MpNode>[MpText('Invalid')]),
      throwsArgumentError,
    );
  });
}

Map<String, Object?> _textNode(String data) {
  return <String, Object?>{
    'type': 'text',
    'props': <String, Object?>{'data': data},
    'children': <Object?>[],
  };
}
