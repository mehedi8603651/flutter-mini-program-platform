import 'package:mini_program_ui/mini_program_ui.dart';

Future<void> main(List<String> arguments) => writeMpBuildOutput(
  MpProgram(
    initialRoute: '/home',
    routes: [
      for (var page = 0; page < 40; page++)
        MpRoute(
          name: page == 0 ? 'home' : 'page$page',
          path: page == 0 ? '/home' : '/page$page',
          screenId: 'performance_$page',
          screen: () => _screen(page),
        ),
    ],
  ),
  arguments: arguments,
);

MpNode _screen(int page) {
  final next = page == 39 ? 0 : page + 1;
  return MpInitialize(
    actions: [
      MpState.setDefault('catalog', _catalog(page)),
      MpState.setDefault('opens', 0),
    ],
    child: MpScrollSections(
      scrollKey: 'performance_$page',
      sections: [
        MpPinnedHeader(
          child: MpContainer(
            backgroundColor: '#FFFFFF',
            child: MpRow(
              children: [
                MpHeading('Performance lab', level: 2),
                MpText(' page ${page + 1}/40', color: '#64748B'),
              ],
            ),
          ),
        ),
        MpColumn(
          children: [
            MpText('Items stay in state and rows are built lazily.'),
            MpRepeat(
              source: '{{state.catalog}}',
              limit: 250,
              height: 560,
              itemKeyPath: 'id',
              spacing: 8,
              itemTemplate: MpCard(
                paddingAll: 8,
                child: MpRow(
                  children: [
                    MpImage(
                      src: 'https://images.example.org/performance-thumb.png',
                      width: 48,
                      height: 48,
                      semanticLabel: 'Placeholder thumbnail',
                    ),
                    MpColumn(
                      children: [
                        MpText('{{item.title}}', weight: MpFontWeight.bold),
                        MpText('{{item.detail}}', color: '#64748B'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            MpRow(
              children: [
                MpButton(
                  label: 'Open next page',
                  onPressed: MpNavigation.replaceScreen('performance_$next'),
                ),
                MpButton(
                  label: 'Count open',
                  onPressed: MpState.increment('opens'),
                ),
              ],
            ),
            MpAnimatedOpacity(
              opacity: 0.85,
              durationMs: 180,
              child: MpText('Animation and rebuild regression marker.'),
            ),
          ],
        ),
      ],
    ),
  );
}

List<Map<String, Object>> _catalog(int page) => [
  for (var index = 0; index < 250; index++)
    <String, Object>{
      'id': page * 250 + index,
      'title': 'Product ${page * 250 + index + 1}',
      'detail': 'Deterministic row for performance profiling',
    },
];
