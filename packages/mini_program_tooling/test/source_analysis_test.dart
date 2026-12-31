import 'dart:convert';
import 'dart:io';
import 'package:mini_program_tooling/mini_program_tooling.dart';
import 'package:mini_program_tooling/src/source_analysis.dart';
import 'package:test/test.dart';

void main() {
  test('widget generation creates a typed reusable component', () async {
    final root = Directory.systemTemp.createTempSync('mp_widget');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/manifest.json').writeAsStringSync('{}');
    Directory('${root.path}/mp').createSync();
    File('${root.path}/mp/program.dart').writeAsStringSync('');
    final cli = MiniprogramCli(
      workingDirectory: root.path,
      stdoutSink: StringBuffer(),
    );
    expect(await cli.run(['generate', 'widget', 'cart_button']), 0);
    final code = File(
      '${root.path}/mp/shared/components/cart_button.dart',
    ).readAsStringSync();
    expect(code, contains('class CartButton extends MpStatelessWidget'));
    expect(code, contains('final MpAction onPressed;'));
  });
  test(
    'CLI JSON reports editor locations and ignores generated trees',
    () async {
      final root = Directory.systemTemp.createTempSync('mp_analysis');
      addTearDown(() => root.deleteSync(recursive: true));
      File('${root.path}/manifest.json').writeAsStringSync('{}');
      Directory('${root.path}/mp/.build').createSync(recursive: true);
      for (final path in ['mp/a.dart', 'mp/.build/old.dart']) {
        File(
          '${root.path}/$path',
        ).writeAsStringSync("void main(){\n MpText('Hello',fontSize:-1);\n}");
      }
      final output = StringBuffer();
      expect(
        await MiniprogramCli(
          workingDirectory: root.path,
          stdoutSink: output,
        ).run(['analyze', '--json']),
        1,
      );
      final issue = (jsonDecode(output.toString())['issues'] as List).single;
      expect(issue['line'], 2);
      expect(issue['file'], 'mp/a.dart');
      expect(issue['replacement'], '1');
    },
  );
  test('editor edits invalidate old declarations without executing source', () {
    final index = SourceIndex();
    Map<String, Object?> inspect(String page) => inspectSources({
      'mp/main.dart':
          "void f(){Mp.router.go('/home');Mp.action.sequence([]);MpStateField('Bad key',initialValue:1);}",
      'mp/page.dart': "final page=MpRoute(name:'home',path:'/$page');",
    }, index: index);
    expect(
      (inspect('home')['issues'] as List).map((e) => e['code']),
      unorderedEquals(['mp.emptySequence', 'mp.stateKey']),
    );
    expect(
      (inspect('other')['issues'] as List).map((e) => e['code']),
      contains('mp.unknownRoute'),
    );
  });
  test(
    'source diagnostics use UTF-16 offsets and ignore comments and dynamic values',
    () {
      const text = """// MpText('ignored',fontSize:-1)
void build(){
 MpText('🌐',fontSize:-20);
 MpImage.network('http://example.org/x');
 MpText('ok',fontSize:computed);
 Mp.router.pushNamed('missing');
 MpText(""";
      final report = inspectSources({
        'mp/main.dart': text,
        'mp/routes.dart':
            "final r=const MpRoute(name:'home',path:'/',screenId:'home');",
      });
      final issues = report['issues'] as List;
      expect(
        issues.map((e) => e['code']),
        unorderedEquals(['mp.positive', 'mp.https', 'mp.unknownRoute']),
      );
      final size = issues.firstWhere((e) => e['code'] == 'mp.positive');
      expect(size['offset'], text.indexOf('-20'));
      expect(size['replacement'], '20');
    },
  );
  test('cross file checks and fixes respect declared keys', () {
    final report = inspectSources({
      'mp/a.dart':
          "final a=MpRoute(name:'a',path:'/a',screenId:'home'); final b=MpStateField<int>('count',initialValue:0);",
      'mp/b.dart':
          r"""void f(){ MpRoute(name:'b',path:'/b',screenId:'home'); Mp.router.pushNamed('a'); MpText('{{state.cout}}'); MpPage(child:MpPage(child:MpText('ok'))); Mp.formula('x'); }""",
    }, capabilities: {});
    expect(
      (report['issues'] as List).map((e) => e['code']),
      unorderedEquals([
        'mp.duplicateScreen',
        'mp.unknownState',
        'mp.nestedPage',
        'mp.capability',
      ]),
    );
  });
}
