import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';
import 'package:pocket_store/catalog.dart';
import 'package:pocket_store/program_view.dart';

class _LocalPack extends StorePack {
  _LocalPack(super.item, this.path);
  final String path;
  @override
  Future<String?> get result => File(path).readAsString();
}

void main() {
  const root = String.fromEnvironment('STORE_ROOT');
  test('validate the entire public catalog against the SDK', () {
    final apps = parseCatalog(File('$root/catalog.json').readAsStringSync());
    for (final app in apps) {
      final dir = '$root/artifacts/${app.id}';
      final manifest = jsonDecode(File('$dir/latest.json').readAsStringSync());
      expect(manifest['version'], app.version);
      for (final key in ['manifest', 'entryScreen']) {
        expect(
          manifest['cachePolicy']?[key]?['mode'],
          'cacheFirst',
          reason: app.id,
        );
      }
      expect(app.bundle, app.id != 'performance_lab');
      if (app.bundle) {
        final pack = File('$root/bundles/${app.id}/${app.version}.json');
        expect(pack.lengthSync(), lessThanOrEqualTo(512 * 1024));
        final data = jsonDecode(pack.readAsStringSync());
        expect(data['manifest'], manifest);
        final canonical = Directory('$dir/${app.version}/screens')
            .listSync()
            .whereType<File>();
        expect(data['screens'], {
          for (final f in canonical)
            f.uri.pathSegments.last.replaceFirst('.json', ''): jsonDecode(
              f.readAsStringSync(),
            ),
        });
      }
      final screens = Directory('$dir/${app.version}/screens');
      expect(
        File('${screens.path}/${manifest['entry']}.json').existsSync(),
        true,
        reason: app.id,
      );
      for (final f in screens.listSync().whereType<File>()) {
        if (f.path.endsWith('.json')) {
          const MpScreenValidator().validate(
            jsonDecode(f.readAsStringSync()),
            expectedScreenId: f.uri.pathSegments.last.replaceFirst('.json', ''),
          );
        }
      }
    }
  }, skip: root.isEmpty);

  test('Market reopens from disk with all product images and refuses a changed release', () async {
    final app = parseCatalog(File('$root/catalog.json').readAsStringSync())
        .firstWhere((a) => a.id == 'pocket_market');
    final dir = await Directory.systemTemp.createTemp('store18');
    addTearDown(() => dir.delete(recursive: true));
    MiniProgramCacheBundle cache() =>
        MiniProgramCacheBundle.fileBacked(rootDirectory: dir);
    final disk = cache();
    final source = StoreSource(
      app,
      _LocalPack(app, '$root/bundles/${app.id}/${app.version}.json'),
    );
    const loader = ManifestLoader();
    const logger = DebugPrintSdkLogger();
    final flags = AllowAllFeatureFlagEvaluator();
    final capabilities = CapabilityRegistry([]);
    final loaded = await loader.load(
      miniProgramId: app.id,
      sdkVersion: '2.0.0',
      source: source,
      manifestCache: disk.manifestCache,
      screenCache: disk.screenCache,
      capabilityRegistry: capabilities,
      featureFlagEvaluator: flags,
      logger: logger,
    );
    const ids = ['pack', 'bottle', 'cap', 'mug', 'review', 'bag', 'receipt'];
    for (final id in ids) {
      await loader.loadScreen(
        miniProgramId: app.id,
        manifest: loaded.manifest,
        screenId: id,
        source: source,
        screenCache: disk.screenCache,
        logger: logger,
      );
    }
    source.dispose();
    final reopened = cache();
    final offline = StoreSource(app);
    addTearDown(offline.dispose);
    Future<LoadedMiniProgram?> read(StoreSource src) => loader.warmLaunch(
      source: src,
      miniProgramId: app.id,
      sdkVersion: '2.0.0',
      manifestCache: reopened.manifestCache,
      screenCache: reopened.screenCache,
      capabilityRegistry: capabilities,
      featureFlagEvaluator: flags,
      logger: logger,
    );
    final cached = await read(offline);
    expect(cached, isNotNull);
    expect(
      '"source":"base64"'
          .allMatches(jsonEncode(cached!.entryScreenJson))
          .length,
      4,
    );
    for (final id in ids) {
      expect(
        await loader.loadScreenCached(
          deliveryScope: offline.deliveryScopeFor(app.id),
          miniProgramId: app.id,
          manifest: loaded.manifest,
          screenId: id,
          screenCache: reopened.screenCache,
          logger: logger,
        ),
        isNotNull,
        reason: id,
      );
    }
    final changed = StoreSource(
      Listing(app.id, app.title, '9.9.9', app.summary),
    );
    addTearDown(changed.dispose);
    expect(await read(changed), isNull);
  }, skip: root.isEmpty);
}
