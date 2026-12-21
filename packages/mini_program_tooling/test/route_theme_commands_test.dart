import 'dart:convert';
import 'dart:io';

import 'package:mini_program_tooling/mini_program_tooling.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory root;
  late Map<String, dynamic> home;
  late Map<String, dynamic> product;
  late Map<String, dynamic> route;
  late StringBuffer output;
  late StringBuffer errors;
  late MiniprogramCli cli;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('mp_routes_');
    addTearDown(() => root.delete(recursive: true));
    final dir = await Directory(
      p.join(root.path, 'mp', '.build', 'screens'),
    ).create(recursive: true);
    await Directory(p.join(root.path, 'tool')).create();
    await File(
      p.join(root.path, 'tool', 'build_mp.dart'),
    ).writeAsString('void main() {}');
    await File(
      p.join(root.path, 'pubspec.yaml'),
    ).writeAsString('name: test_app');
    await File(p.join(root.path, 'manifest.json')).writeAsString(
      jsonEncode({
        'id': 'test_app',
        'version': '2.0.0',
        'entry': 'home',
        'screenSchemaVersion': 2,
        'screenFormat': 'mp',
        'contractVersion': '1.0.0',
        'sdkVersionRange': '>=2.0.0 <3.0.0',
        'requiredCapabilities': [],
      }),
    );
    route = {
      'name': 'product',
      'screenId': 'product',
      'path': '/product/:id',
      'parameters': {
        'id': {'type': 'integer', 'required': true},
        'filter': {'type': 'string'},
      },
    };
    home = {
      'schemaVersion': 2,
      'screenId': 'home',
      'routes': {
        'initialRoute': '/home',
        'entries': [
          {'name': 'home', 'screenId': 'home', 'path': '/home'},
          route,
        ],
      },
      'root': {
        'type': 'text',
        'props': {'data': 'Hello'},
      },
    };
    product = {
      'schemaVersion': 2,
      'screenId': 'product',
      'root': {
        'type': 'text',
        'props': {'data': 'Details'},
      },
    };
    output = StringBuffer();
    errors = StringBuffer();
    cli = MiniprogramCli(
      workingDirectory: root.path,
      stdoutSink: output,
      stderrSink: errors,
      builder: MiniProgramBuilder(
        processRunner: (_, args, {workingDirectory, environment}) async {
          for (final screen in [home, product]) {
            await File(
              p.join(dir.path, "${screen['screenId']}.json"),
            ).writeAsString(jsonEncode(screen));
          }
          return ProcessResult(0, 0, '', '');
        },
      ),
    );
  });

  Future<int> run(String cmd) => cli.run([
    ...cmd.split(' '),
    '--json',
    '--skip-pub-get',
    '--mini-program-root',
    root.path,
  ]);
  test('list reads fresh V2 output and reports named routes', () async {
    expect(await run('routes list'), 0, reason: errors.toString());
    final json = jsonDecode(output.toString());
    expect(json['routes'][1]['path'], '/product/:id');
  });
  test('route destination must resolve to a built screen', () async {
    route['screenId'] = 'missing';
    expect(await run('routes validate'), 1);
    expect(jsonDecode(output.toString())['error'], contains('missing'));
  });
  test(
    'generate deterministic typed helpers without overwriting user files',
    () async {
      expect(await run('routes generate'), 0, reason: errors.toString());
      final file = File(p.join(root.path, 'mp', 'routes.g.dart'));
      final source = await file.readAsString();
      expect(source, contains('required int id'));
      expect(source, contains('String? filter'));
      expect(source, contains('Mp.router.pushNamed'));
      expect(await run('routes generate'), 0);
      expect(await file.readAsString(), source);
      await file.writeAsString('// user code');
      expect(await run('routes generate'), 1);
      expect(await file.readAsString(), '// user code');
    },
  );
  test(
    'unknown color token in nested content fails theme validation',
    () async {
      home['root'] = {
        'type': 'column',
        'children': [
          {
            'type': 'text',
            'props': {'data': 'Test', 'color': '@missing'},
          },
        ],
      };
      expect(await run('theme validate'), 1);
      expect(
        jsonDecode(output.toString())['error'],
        allOf(contains('home'), contains('missing'), contains('children')),
      );
    },
  );
  test('literal text and known tokens remain usable', () async {
    product['root'] = {
      'type': 'theme',
      'props': {
        'colors': {'brand': '#123456'},
      },
      'children': [
        {
          'type': 'text',
          'props': {'data': '@username', 'color': '@brand'},
        },
      ],
    };
    expect(await run('theme validate'), 0, reason: errors.toString());
  });
  test('screen metadata cannot be injected into a secondary screen', () async {
    product['routes'] = home['routes'];
    expect(await run('routes validate'), 1);
    expect(jsonDecode(output.toString())['error'], contains('product'));
  });
  test('entry registry must start at the actual entry screen', () async {
    route['path'] = '/product';
    route.remove('parameters');
    home['routes']['initialRoute'] = '/product';
    expect(await run('routes validate'), 1);
    expect(jsonDecode(output.toString())['error'], contains('initialRoute'));
  });
  test('rejects invalid animation, constraints and typography', () async {
    for (final (type, props, field) in [
      ('animatedScale', {'scale': 1, 'durationMs': -1}, 'durationMs'),
      (
        'container',
        {
          'constraints': {'minWidth': 200, 'maxWidth': 100},
        },
        'constraints',
      ),
      (
        'text',
        {
          'style': {'size': -1},
        },
        'size',
      ),
      ('row', {'spacing': -1}, 'spacing'),
      (
        'container',
        {
          'padding': {'left': '@unknown'},
        },
        'unknown',
      ),
    ]) {
      output.clear();
      product['root'] = {'type': type, 'props': props};
      expect(await run('theme validate'), 1, reason: field);
      expect(
        jsonDecode(output.toString())['error'],
        allOf(contains('product'), contains(field)),
      );
    }
  });
  test('rejects unknown theme tokens outside their local scope', () async {
    home['root'] = {
      'type': 'column',
      'children': [
        {
          'type': 'theme',
          'props': {
            'spacing': {'gap': 12},
          },
          'children': [
            {
              'type': 'column',
              'props': {'spacing': '@gap'},
            },
          ],
        },
        {
          'type': 'column',
          'props': {'spacing': '@gap'},
        },
      ],
    };
    expect(await run('theme validate'), 1);
    expect(jsonDecode(output.toString())['error'], contains('children[1]'));
  });
}
