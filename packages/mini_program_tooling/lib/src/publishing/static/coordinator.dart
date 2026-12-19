import 'dart:io';

import 'package:path/path.dart' as p;

import '../../mini_program_artifacts.dart';
import '../../artifact_pipeline/shared/files.dart'
    show artifactDirectoriesEqual;
import '../shared/errors.dart';
import 'cleanup.dart';
import 'dependencies.dart';
import 'files.dart';
import 'instructions.dart';
import 'models.dart';

Future<MiniProgramStaticPublishResult> publishStaticMiniProgram(
  MiniProgramStaticPublishRequest request, {
  required StaticPublishingDependencies dependencies,
}) async {
  final outputPath = p.normalize(p.absolute(request.outputPath));
  final requested = request.miniProgramId?.trim();
  if (requested != null && requested.isNotEmpty) {
    assertStaticPublishTargetContained(
      candidatePath: p.join(outputPath, 'artifacts', requested),
      rootPath: p.join(outputPath, 'artifacts'),
    );
  }
  return withPublishLock(outputPath, () async {
    final stage = request.clean
        ? await Directory(outputPath).createTemp('.publish-')
        : null;
    try {
      return await _publish(
        request,
        dependencies,
        outputPath,
        stage?.path ?? outputPath,
      );
    } finally {
      if (stage != null) await stage.delete(recursive: true);
    }
  });
}

Future<MiniProgramStaticPublishResult> _publish(
  MiniProgramStaticPublishRequest request,
  StaticPublishingDependencies dependencies,
  String outputPath,
  String workingPath,
) async {
  final artifactsRoot = p.join(workingPath, 'artifacts');
  late final MiniProgramArtifactBuildResult artifactResult;
  try {
    artifactResult =
        await MiniProgramArtifactBuilder(builder: dependencies.builder).build(
          MiniProgramArtifactBuildRequest(
            repoRootPath: request.repoRootPath,
            miniProgramId: request.miniProgramId,
            miniProgramRootPath: request.miniProgramRootPath,
            artifactsRootPath: artifactsRoot,
            mpBuildScriptPath: request.mpBuildScriptPath,
            skipPubGet: request.skipBuildPubGet,
          ),
        );
    if (request.clean) {
      final build = artifactResult.buildResult;
      final existing = p.join(
        outputPath,
        'artifacts',
        build.miniProgramId,
        artifactResult.version,
      );
      if (await Directory(existing).exists() &&
          !await artifactDirectoriesEqual(
            existing,
            artifactResult.versionArtifactsPath,
          )) {
        throw MiniProgramPublishException(
          'Version ${artifactResult.version} already exists with different content. Bump the version before publishing.',
        );
      }
      assertStaticPublishTargetContained(
        candidatePath: artifactResult.appArtifactsPath,
        rootPath: artifactsRoot,
      );
      await const MiniProgramArtifactVerifier().verify(
        MiniProgramArtifactVerifyRequest(
          miniProgramRootPath: build.miniProgramRootPath,
          miniProgramId: build.miniProgramId,
          artifactsRootPath: artifactsRoot,
        ),
      );
    }
  } on MiniProgramArtifactException catch (error) {
    throw MiniProgramPublishException(error.toString());
  }

  final instructionsPath = p.join(outputPath, 'PUBLISH_INSTRUCTIONS.md');
  final nojekyllPath = p.join(outputPath, '.nojekyll');
  await File(p.join(workingPath, 'PUBLISH_INSTRUCTIONS.md')).writeAsString(
    buildStaticPublishInstructions(
      miniProgramId: artifactResult.buildResult.miniProgramId,
      version: artifactResult.version,
    ),
  );
  await File(p.join(workingPath, '.nojekyll')).writeAsString('');
  if (request.clean) {
    await installVerifiedOutput(
      workingPath,
      outputPath,
      artifactResult.buildResult.miniProgramId,
    );
  }
  final app = p.join(
    outputPath,
    'artifacts',
    artifactResult.buildResult.miniProgramId,
  );
  final version = p.join(app, artifactResult.version);

  final files = await listStaticPublishedFiles(app);
  files.addAll(<File>[File(instructionsPath), File(nojekyllPath)]);
  final writtenFiles = buildStaticPublishedFileRecords(
    outputPath: outputPath,
    files: files,
  );

  return MiniProgramStaticPublishResult(
    outputPath: outputPath,
    miniProgramId: artifactResult.buildResult.miniProgramId,
    version: artifactResult.version,
    buildResult: artifactResult.buildResult,
    manifestLatestPath: p.join(app, 'latest.json'),
    manifestVersionPath: p.join(version, 'manifest.json'),
    screensDirectoryPath: p.join(version, 'screens'),
    assetsDirectoryPath: p.join(version, 'assets'),
    metadataReleasePath: p.join(version, 'release.json'),
    metadataCatalogPath: p.join(app, 'catalog.json'),
    instructionsPath: instructionsPath,
    nojekyllPath: nojekyllPath,
    publishedAtUtc: DateTime.now().toUtc().toIso8601String(),
    writtenFiles: writtenFiles,
    cleaned: request.clean,
  );
}
