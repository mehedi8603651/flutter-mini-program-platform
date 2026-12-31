import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('page and appBar serialize explicit responsive screen ownership', () {
    expect(
      MpPage(
        backgroundColor: '#FF000000',
        child: MpAppBar(
          leading: MpIcon('arrowBack', semanticLabel: 'Back'),
          title: MpText(
            'Editor',
            maxLines: 1,
            overflow: MpTextOverflow.ellipsis,
          ),
          actions: <MpNode>[
            MpButton(
              label: 'SAVE',
              onPressed: MpAction.toast(message: 'Saved'),
            ),
          ],
          backgroundColor: '#FF303030',
        ),
      ).toJson(),
      <String, Object?>{
        'type': 'page',
        'props': <String, Object?>{
          'backgroundColor': '#FF000000',
          'safeArea': true,
        },
        'children': <Object?>[
          <String, Object?>{
            'type': 'appBar',
            'props': <String, Object?>{
              'actionCount': 1,
              'centerTitle': false,
              'elevation': 0,
              'backgroundColor': '#FF303030',
              'hasLeading': true,
              'height': 64,
              'leadingWidth': 56,
              'paddingHorizontal': 12,
              'spacing': 8,
            },
            'children': <Object?>[
              <String, Object?>{
                'type': 'icon',
                'props': <String, Object?>{
                  'name': 'arrowBack',
                  'semanticLabel': 'Back',
                  'size': 20,
                },
                'children': <Object?>[],
              },
              <String, Object?>{
                'type': 'text',
                'props': <String, Object?>{
                  'data': 'Editor',
                  'maxLines': 1,
                  'overflow': 'ellipsis',
                },
                'children': <Object?>[],
              },
              <String, Object?>{
                'type': 'button',
                'props': <String, Object?>{
                  'action': <String, Object?>{
                    'type': 'ui.toast',
                    'props': <String, Object?>{
                      'message': 'Saved',
                      'durationMs': 2400,
                    },
                  },
                  'height': 56,
                  'label': 'SAVE',
                },
                'children': <Object?>[],
              },
            ],
          },
        ],
      },
    );
  });

  test('appBar rejects dimensions and excessive actions', () {
    expect(
      () => MpAppBar(title: MpText('Title'), height: 47),
      throwsArgumentError,
    );
    expect(
      () => MpAppBar(
        title: MpText('Title'),
        actions: List<MpNode>.filled(5, MpText('Action')),
      ),
      throwsArgumentError,
    );
  });
}
