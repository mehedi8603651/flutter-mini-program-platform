import 'dart:io';
import 'package:mini_program_tooling/mini_program_tooling.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test('scalable template, safe generators and conflict handling', () async {
    final tmp = await Directory.systemTemp.createTemp('mp_gen_');
    addTearDown(() => tmp.delete(recursive: true));
    final cli = MiniprogramCli(
      workingDirectory: tmp.path,
      stdoutSink: StringBuffer(),
      stderrSink: StringBuffer(),
    );
    expect(await cli.run(['create', 'store', '--template', 'scalable']), 0);
    final root = p.join(tmp.path, 'store');
    expect(File(p.join(root, 'mp', 'app', 'router.dart')).existsSync(), isTrue);
    Future<int> gen(String kind, String name) =>
        cli.run(['generate', kind, name, '--mini-program-root', root]);
    for (final kind in [
      'feature',
      'page',
      'component',
      'repository',
      'controller',
      'cubit',
      'bloc',
      'route',
    ]) {
      expect(await gen(kind, 'demo_$kind'), 0, reason: kind);
      expect(await gen(kind, 'demo_$kind'), isNot(0));
    }
    final scope = File(
      p.join(
        root,
        'mp',
        'features',
        'demo_feature',
        'domain',
        'demo_feature_state.dart',
      ),
    );
    expect(
      scope.readAsStringSync(),
      contains("final demoFeatureScope = MpNamespace.feature('demo_feature')"),
    );
    expect(
      await cli.run([
        'generate',
        'component',
        'badge',
        '--feature',
        'orders',
        '--mini-program-root',
        root,
      ]),
      0,
    );
    expect(
      File(
        p.join(root, 'mp', 'features', 'orders', 'components', 'badge.dart'),
      ).existsSync(),
      isTrue,
    );
    expect(
      await cli.run([
        'generate',
        'page',
        'card',
        '--feature',
        '../escape',
        '--mini-program-root',
        root,
      ]),
      isNot(0),
    );
    expect(await gen('feature', '../escape'), isNot(0));
  });
}
