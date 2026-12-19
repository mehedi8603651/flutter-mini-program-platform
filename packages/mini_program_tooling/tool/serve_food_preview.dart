import 'dart:io';

import 'package:mini_program_tooling/src/mini_program_builder.dart';
import 'package:mini_program_tooling/src/preview_runtime/server/bundle_loader.dart';
import 'package:mini_program_tooling/src/preview_runtime/server/runtime.dart';

/// Keep preview available when Maestro force-stops the Flutter debug app.
Future<void> main() async {
  final build = await const MiniProgramBuilder().build(
    MiniProgramBuildRequest(
      repoRootPath: Directory.current.path,
      miniProgramId: 'food_order',
      skipPubGet: true,
    ),
  );
  final bundle = await loadMiniProgramPreviewBundle(build);
  await PreviewServerRuntime(
    serverBinder: (address, _) => HttpServer.bind(address, 61600),
  ).start(initialBundle: bundle);
  stdout.writeln('Food Order preview listening on loopback port 61600.');
}
