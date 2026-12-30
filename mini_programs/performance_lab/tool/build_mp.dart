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
  return Mp.initialize(
    actions: [
      Mp.state.setDefault('catalog', _catalog(page)),
      Mp.state.setDefault('opens', 0),
    ],
    child: Mp.scrollSections(
      scrollKey: 'performance_$page',
      sections: [
        Mp.pinnedHeader(
          child: Mp.container(
            backgroundColor: '#FFFFFF',
            child: Mp.row(
              children: [
                Mp.heading('Performance lab', level: 2),
                Mp.text(' page ${page + 1}/40', color: '#64748B'),
              ],
            ),
          ),
        ),
        Mp.column(
          children: [
            Mp.text('Items stay in state and rows are built lazily.'),
            Mp.repeat(
              source: '{{state.catalog}}',
              limit: 250,
              height: 560,
              itemKeyPath: 'id',
              spacing: 8,
              itemTemplate: Mp.card(
                paddingAll: 8,
                child: Mp.row(
                  children: [
                    Mp.image(
                      src: 'https://images.example.org/performance-thumb.png',
                      width: 48,
                      height: 48,
                      semanticLabel: 'Placeholder thumbnail',
                    ),
                    Mp.column(
                      children: [
                        Mp.text('{{item.title}}', weight: 'bold'),
                        Mp.text('{{item.detail}}', color: '#64748B'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Mp.row(
              children: [
                Mp.button(
                  label: 'Open next page',
                  action: Mp.navigation.replaceScreen('performance_$next'),
                ),
                Mp.button(
                  label: 'Count open',
                  action: Mp.state.increment('opens'),
                ),
              ],
            ),
            Mp.animatedOpacity(
              opacity: 0.85,
              durationMs: 180,
              child: Mp.text('Animation and rebuild regression marker.'),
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
