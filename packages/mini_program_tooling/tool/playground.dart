import 'dart:convert';
import 'dart:io';
import 'package:mini_program_tooling/mini_program_tooling.dart';

/// Run from the repository root. Reuse a previous Pages tree for immutable releases.
Future<void> main(List<String> args) async {
  final root = Directory(args.single).absolute;
  final artifacts = '${root.path}/artifacts';
  final apps = <Map<String, String>>[];
  for (final (id, title, summary) in [
    ('pocket_market', 'Pocket Market', 'Weekend essentials · Demo checkout'),
    ('widget_gallery', 'Widget Gallery', 'Touch, type and explore the SDK'),
    ('latex_demo', 'Math Studio', 'Bangla, inline equations and formulas'),
    ('performance_lab', 'Performance Lab', '40 screens · 250 items per page'),
  ]) {
    final source = Directory('mini_programs/$id').absolute.path;
    final output = await const MiniProgramArtifactBuilder().build(
      MiniProgramArtifactBuildRequest(
        miniProgramRootPath: source,
        artifactsRootPath: artifacts,
        skipPubGet: Platform.environment['MP_OFFLINE'] == '1',
      ),
    );
    final verified = await const MiniProgramArtifactVerifier().verify(
      MiniProgramArtifactVerifyRequest(
        miniProgramRootPath: source,
        artifactsRootPath: artifacts,
      ),
    );
    if (verified.miniProgramId != id ||
        verified.latestVersion != output.version) {
      throw StateError('Check $id release version');
    }
    apps.add({
      'id': id,
      'title': title,
      'version': output.version,
      'summary': summary,
    });
    stdout.writeln('$id ${output.version} verified');
  }
  await File(
    '${root.path}/catalog.json',
  ).writeAsString(jsonEncode({'apps': apps}));
  final images = Directory('${root.path}/images')..createSync(recursive: true);
  for (final file in Directory(
    'tools/playground/images',
  ).listSync().whereType<File>()) {
    if (file.path.endsWith('.png')) {
      await file.copy('${images.path}/${file.uri.pathSegments.last}');
    }
  }
  await File('tools/playground/index.html').copy('${root.path}/index.html');
}
