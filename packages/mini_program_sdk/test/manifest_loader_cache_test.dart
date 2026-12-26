import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart'
    hide MiniProgramCachePolicy;

void main() {
  test(
    'memory eviction promotes hits and disk cache falls through on eviction',
    () async {
      final dir = await Directory.systemTemp.createTemp('m13_');
      addTearDown(() => dir.delete(recursive: true));
      final memory = InMemoryScreenCache(maxEntries: 2);
      final disk = FileScreenCache(directory: dir, maxEntries: 1);
      for (final cache in <ScreenCache>[memory, disk]) {
        Future<void> put(String id) => cache.write(
          CachedScreenEntry(
            miniProgramId: 'app',
            version: '1',
            screenId: id,
            cachedAt: DateTime.now(),
            screenJson: {'screenId': id},
          ),
        );
        Future<CachedScreenEntry?> get(String id) =>
            cache.read(miniProgramId: 'app', version: '1', screenId: id);
        await put('a');
        await put('b');
        expect(await get('a'), isNotNull);
        await put('c');
        expect(await get('b'), identical(cache, memory) ? isNull : isNotNull);
      }
    },
  );

  group('last successful delivery', () {
    const rule = MiniProgramCacheRule(
      mode: MiniProgramCacheMode.staleWhileError,
      maxStaleSeconds: 3600,
    );
    const offline = MiniProgramSourceException(
      message: 'offline',
      errorCode: MiniProgramErrorCodes.backendUnreachable,
    );
    late _MutableMiniProgramSource source;
    late InMemoryManifestCache manifests;
    late InMemoryScreenCache screens;
    setUp(() {
      source = _MutableMiniProgramSource(
        manifest: _buildManifest(
          cachePolicy: const MiniProgramCachePolicy(
            manifest: rule,
            entryScreen: rule,
          ),
        ),
        screenJson: _helloScreenJson,
      );
      manifests = InMemoryManifestCache();
      screens = InMemoryScreenCache();
    });
    Future<LoadedMiniProgram> load() => const ManifestLoader().load(
      miniProgramId: 'profile_center',
      sdkVersion: '1.1.0',
      source: source,
      manifestCache: manifests,
      screenCache: screens,
      capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
      featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
      logger: const DebugPrintSdkLogger(),
    );
    Future<MiniProgramDiscoveryState> discover() =>
        const MiniProgramDiscoveryResolver().resolve(
          miniProgramId: 'profile_center',
          source: source,
          manifestCache: manifests,
          screenCache: screens,
          sourceKind: MiniProgramDiscoverySourceKind.remote,
        );
    test(
      'partial update preserves old version until new entry succeeds',
      () async {
        await load();
        source.manifest = source.manifest.copyWith(version: '1.1.0');
        expect((await discover()).manifest!.version, '1.1.0');
        source.screenException = offline;
        expect((await load()).manifest.version, '1.0.0');
        source.manifestException = offline;
        expect((await load()).manifest.version, '1.0.0');
        source.manifestException = null;
        source.screenException = null;
        expect((await load()).manifest.version, '1.1.0');
        source.manifestException = offline;
        source.screenException = offline;
        expect((await load()).manifest.version, '1.1.0');
      },
    );
    test(
      'loadCached resolves a validated entry without source calls',
      () async {
        const loader = ManifestLoader();
        await load();
        source.manifestException = offline;
        source.screenException = offline;

        final cached = await loader.loadCached(
          miniProgramId: 'profile_center',
          sdkVersion: '1.1.0',
          manifestCache: manifests,
          screenCache: screens,
          capabilityRegistry: CapabilityRegistry(<String>[CapabilityIds.auth]),
          featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
          logger: const DebugPrintSdkLogger(),
        );

        expect(cached, isNotNull);
        expect(cached!.manifest.id, 'profile_center');
        expect(cached.entryScreenJson, _helloScreenJson);
        expect(cached.usedStaleCache, isFalse);
        expect(source.screenCalls, 1);
      },
    );
    test(
      'warm lookup enforces publisher opt-in, scope, age and host acceptance',
      () async {
        final loader = const ManifestLoader();
        Future<LoadedMiniProgram?> warm({String? scope, bool auth = true}) =>
            loader.loadCached(
              requireCacheFirst: true,
              deliveryScope: scope,
              miniProgramId: 'profile_center',
              sdkVersion: '1.1.0',
              manifestCache: manifests,
              screenCache: screens,
              capabilityRegistry: CapabilityRegistry([
                if (auth) CapabilityIds.auth,
              ]),
              featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
              logger: const DebugPrintSdkLogger(),
            );
        await load();
        expect(await warm(), isNull);
        const policy = MiniProgramCacheRule(
          mode: MiniProgramCacheMode.cacheFirst,
          maxStaleSeconds: 5,
        );
        source.manifest = source.manifest.copyWith(
          cachePolicy: const MiniProgramCachePolicy(
            manifest: policy,
            entryScreen: policy,
          ),
        );
        await load();
        expect(await warm(), isNotNull);
        expect(await warm(scope: 'other'), isNull);
        expect(await warm(auth: false), isNull);
        for (final offset in [-10, 10]) {
          await manifests.write(
            CachedManifestEntry(
              miniProgramId: source.manifest.id,
              manifest: source.manifest,
              cachedAt: DateTime.now().add(Duration(seconds: offset)),
            ),
          );
          expect(await warm(), isNull);
        }
      },
    );
    test('wrong fresh and cached identity never loads a screen', () async {
      source.manifest = source.manifest.copyWith(id: 'other');
      expect((await discover()).canOpen, isFalse);
      await expectLater(load(), throwsA(isA<MiniProgramLoadException>()));
      expect(await manifests.read('profile_center'), isNull);
      await manifests.write(
        CachedManifestEntry(
          miniProgramId: 'profile_center',
          manifest: source.manifest,
          cachedAt: DateTime.now(),
        ),
      );
      source.manifestException = offline;
      expect((await discover()).manifest, isNull);
      await expectLater(load(), throwsA(isA<MiniProgramLoadException>()));
      expect(source.screenCalls, 0);
    });
    test(
      'revoked caching prevents fallback on a failed update and later offline load',
      () async {
        await load();
        source.manifest = source.manifest.copyWith(
          version: '1.1.0',
          cachePolicy: const MiniProgramCachePolicy(
            manifest: MiniProgramCacheRule(mode: MiniProgramCacheMode.noCache),
            entryScreen: MiniProgramCacheRule(
              mode: MiniProgramCacheMode.noCache,
            ),
          ),
        );
        source.screenException = offline;
        await expectLater(load(), throwsA(isA<MiniProgramLoadException>()));
        source.manifestException = offline;
        await expectLater(load(), throwsA(isA<MiniProgramLoadException>()));
      },
    );
    test(
      'oversized cache write does not block launch or publish an incomplete release',
      () async {
        final dir = await Directory.systemTemp.createTemp('m13_quota_');
        addTearDown(() => dir.delete(recursive: true));
        final result = await const ManifestLoader().load(
          miniProgramId: 'profile_center',
          sdkVersion: '1.1.0',
          source: source,
          manifestCache: manifests,
          screenCache: FileScreenCache(directory: dir, maxDiskBytes: 5),
          capabilityRegistry: CapabilityRegistry([CapabilityIds.auth]),
          featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
          logger: const DebugPrintSdkLogger(),
        );
        expect(result.entryScreenJson, _helloScreenJson);
        expect(await manifests.read('profile_center'), isNull);
      },
    );
    test('invalid entry cannot replace a valid screen', () async {
      await load();
      source.screenJson = {
        'schemaVersion': 1,
        'screenId': 'home',
        'root': {'type': 'unknown'},
      };
      await expectLater(load(), throwsA(isA<MiniProgramRenderException>()));
      source.manifestException = offline;
      source.screenException = offline;
      expect((await load()).entryScreenJson, _helloScreenJson);
    });
  });

  group('ManifestLoader cache policy', () {
    test(
      'uses stale manifest and entry screen cache when backend is unreachable',
      () async {
        final source = _MutableMiniProgramSource(
          manifest: _buildManifest(
            cachePolicy: const MiniProgramCachePolicy(
              manifest: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.staleWhileError,
                maxStaleSeconds: 3600,
              ),
              entryScreen: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.staleWhileError,
                maxStaleSeconds: 3600,
              ),
            ),
          ),
          screenJson: _helloScreenJson,
        );
        final manifestCache = InMemoryManifestCache();
        final screenCache = InMemoryScreenCache();
        const loader = ManifestLoader();

        final initial = await loader.load(
          miniProgramId: 'profile_center',
          sdkVersion: '1.1.0',
          source: source,
          manifestCache: manifestCache,
          screenCache: screenCache,
          capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
          featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
          logger: const DebugPrintSdkLogger(),
        );

        expect(initial.usedStaleCache, isFalse);
        expect(await manifestCache.read('profile_center'), isNotNull);
        expect(
          await screenCache.read(
            miniProgramId: 'profile_center',
            version: '1.0.0',
            screenId: 'home',
          ),
          isNotNull,
        );

        source.manifestException = const MiniProgramSourceException(
          message: 'Backend temporarily unavailable for manifest.',
          errorCode: MiniProgramErrorCodes.backendUnreachable,
        );
        source.screenException = const MiniProgramSourceException(
          message: 'Backend temporarily unavailable for screen.',
          errorCode: MiniProgramErrorCodes.backendUnreachable,
        );

        final fallback = await loader.load(
          miniProgramId: 'profile_center',
          sdkVersion: '1.1.0',
          source: source,
          manifestCache: manifestCache,
          screenCache: screenCache,
          capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
          featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
          logger: const DebugPrintSdkLogger(),
        );

        expect(fallback.usedStaleManifestCache, isTrue);
        expect(fallback.usedStaleEntryScreenCache, isTrue);
        expect(fallback.entryScreenJson, _helloScreenJson);
      },
    );

    test(
      'does not persist or reuse stale cache when manifest policy is noCache',
      () async {
        final source = _MutableMiniProgramSource(
          manifest: _buildManifest(
            cachePolicy: const MiniProgramCachePolicy(
              manifest: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.noCache,
              ),
              entryScreen: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.noCache,
              ),
            ),
          ),
          screenJson: _helloScreenJson,
        );
        final manifestCache = InMemoryManifestCache();
        final screenCache = InMemoryScreenCache();
        const loader = ManifestLoader();

        await loader.load(
          miniProgramId: 'profile_center',
          sdkVersion: '1.1.0',
          source: source,
          manifestCache: manifestCache,
          screenCache: screenCache,
          capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
          featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
          logger: const DebugPrintSdkLogger(),
        );

        expect(await manifestCache.read('profile_center'), isNull);
        expect(
          await screenCache.read(
            miniProgramId: 'profile_center',
            version: '1.0.0',
            screenId: 'home',
          ),
          isNull,
        );

        source.manifestException = const MiniProgramSourceException(
          message: 'Backend temporarily unavailable for manifest.',
          errorCode: MiniProgramErrorCodes.backendUnreachable,
        );

        expect(
          () => loader.load(
            miniProgramId: 'profile_center',
            sdkVersion: '1.1.0',
            source: source,
            manifestCache: manifestCache,
            screenCache: screenCache,
            capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
            featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
            logger: const DebugPrintSdkLogger(),
          ),
          throwsA(
            isA<MiniProgramLoadException>().having(
              (error) => error.failure.errorCode,
              'errorCode',
              MiniProgramErrorCodes.backendUnreachable,
            ),
          ),
        );
      },
    );

    test(
      'does not reuse a stale entry screen when only manifest caching is allowed',
      () async {
        final source = _MutableMiniProgramSource(
          manifest: _buildManifest(
            cachePolicy: const MiniProgramCachePolicy(
              manifest: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.staleWhileError,
                maxStaleSeconds: 3600,
              ),
              entryScreen: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.noCache,
              ),
            ),
          ),
          screenJson: _helloScreenJson,
        );
        final manifestCache = InMemoryManifestCache();
        final screenCache = InMemoryScreenCache();
        const loader = ManifestLoader();

        await loader.load(
          miniProgramId: 'profile_center',
          sdkVersion: '1.1.0',
          source: source,
          manifestCache: manifestCache,
          screenCache: screenCache,
          capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
          featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
          logger: const DebugPrintSdkLogger(),
        );

        expect(await manifestCache.read('profile_center'), isNotNull);
        expect(
          await screenCache.read(
            miniProgramId: 'profile_center',
            version: '1.0.0',
            screenId: 'home',
          ),
          isNull,
        );

        source.manifestException = const MiniProgramSourceException(
          message: 'Backend temporarily unavailable for manifest.',
          errorCode: MiniProgramErrorCodes.backendUnreachable,
        );
        source.screenException = const MiniProgramSourceException(
          message: 'Backend temporarily unavailable for screen.',
          errorCode: MiniProgramErrorCodes.backendUnreachable,
        );

        expect(
          () => loader.load(
            miniProgramId: 'profile_center',
            sdkVersion: '1.1.0',
            source: source,
            manifestCache: manifestCache,
            screenCache: screenCache,
            capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
            featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
            logger: const DebugPrintSdkLogger(),
          ),
          throwsA(
            isA<MiniProgramLoadException>().having(
              (error) => error.failure.errorCode,
              'errorCode',
              MiniProgramErrorCodes.backendUnreachable,
            ),
          ),
        );
      },
    );

    test(
      'rejects stale manifest cache beyond the configured age limit',
      () async {
        final source = _MutableMiniProgramSource(
          manifest: _buildManifest(
            cachePolicy: const MiniProgramCachePolicy(
              manifest: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.staleWhileError,
                maxStaleSeconds: 1,
              ),
              entryScreen: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.staleWhileError,
                maxStaleSeconds: 1,
              ),
            ),
          ),
          screenJson: _helloScreenJson,
        );
        final manifestCache = InMemoryManifestCache();
        final screenCache = InMemoryScreenCache();
        const loader = ManifestLoader();

        await manifestCache.write(
          CachedManifestEntry(
            miniProgramId: 'profile_center',
            manifest: source.manifest,
            cachedAt: DateTime.now().subtract(const Duration(seconds: 5)),
          ),
        );
        await screenCache.write(
          CachedScreenEntry(
            miniProgramId: 'profile_center',
            version: '1.0.0',
            screenId: 'home',
            screenJson: _helloScreenJson,
            cachedAt: DateTime.now().subtract(const Duration(seconds: 5)),
          ),
        );

        source.manifestException = const MiniProgramSourceException(
          message: 'Backend temporarily unavailable for manifest.',
          errorCode: MiniProgramErrorCodes.backendUnreachable,
        );

        expect(
          () => loader.load(
            miniProgramId: 'profile_center',
            sdkVersion: '1.1.0',
            source: source,
            manifestCache: manifestCache,
            screenCache: screenCache,
            capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
            featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
            logger: const DebugPrintSdkLogger(),
          ),
          throwsA(
            isA<MiniProgramLoadException>().having(
              (error) => error.failure.details['manifestCacheExpired'],
              'manifestCacheExpired',
              isTrue,
            ),
          ),
        );
      },
    );
  });

  group('Persistent cache behavior', () {
    test(
      'reuses persisted cache across cache instances when backend is unreachable',
      () async {
        final tempDirectory = await Directory.systemTemp.createTemp(
          'mini_program_sdk_cache_test_',
        );
        addTearDown(() async {
          if (await tempDirectory.exists()) {
            await tempDirectory.delete(recursive: true);
          }
        });

        final initialSource = _MutableMiniProgramSource(
          manifest: _buildManifest(
            cachePolicy: const MiniProgramCachePolicy(
              manifest: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.staleWhileError,
                maxStaleSeconds: 3600,
              ),
              entryScreen: MiniProgramCacheRule(
                mode: MiniProgramCacheMode.staleWhileError,
                maxStaleSeconds: 3600,
              ),
            ),
          ),
          screenJson: _helloScreenJson,
        );
        final initialCacheBundle = MiniProgramCacheBundle.fileBacked(
          rootDirectory: tempDirectory,
        );
        const loader = ManifestLoader();

        await loader.load(
          miniProgramId: 'profile_center',
          sdkVersion: '1.1.0',
          source: initialSource,
          manifestCache: initialCacheBundle.manifestCache,
          screenCache: initialCacheBundle.screenCache,
          capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
          featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
          logger: const DebugPrintSdkLogger(),
        );

        final offlineSource =
            _MutableMiniProgramSource(
                manifest: initialSource.manifest,
                screenJson: _helloScreenJson,
              )
              ..manifestException = const MiniProgramSourceException(
                message: 'Backend temporarily unavailable for manifest.',
                errorCode: MiniProgramErrorCodes.backendUnreachable,
              )
              ..screenException = const MiniProgramSourceException(
                message: 'Backend temporarily unavailable for screen.',
                errorCode: MiniProgramErrorCodes.backendUnreachable,
              );
        final coldStartCacheBundle = MiniProgramCacheBundle.fileBacked(
          rootDirectory: tempDirectory,
        );

        final fallback = await loader.load(
          miniProgramId: 'profile_center',
          sdkVersion: '1.1.0',
          source: offlineSource,
          manifestCache: coldStartCacheBundle.manifestCache,
          screenCache: coldStartCacheBundle.screenCache,
          capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
          featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
          logger: const DebugPrintSdkLogger(),
        );

        expect(fallback.usedStaleManifestCache, isTrue);
        expect(fallback.usedStaleEntryScreenCache, isTrue);
        expect(fallback.entryScreenJson, _helloScreenJson);
      },
    );

    test('does not persist noCache manifests and screens to disk', () async {
      final tempDirectory = await Directory.systemTemp.createTemp(
        'mini_program_sdk_no_cache_test_',
      );
      addTearDown(() async {
        if (await tempDirectory.exists()) {
          await tempDirectory.delete(recursive: true);
        }
      });

      final source = _MutableMiniProgramSource(
        manifest: _buildManifest(
          cachePolicy: const MiniProgramCachePolicy(
            manifest: MiniProgramCacheRule(mode: MiniProgramCacheMode.noCache),
            entryScreen: MiniProgramCacheRule(
              mode: MiniProgramCacheMode.noCache,
            ),
          ),
        ),
        screenJson: _helloScreenJson,
      );
      final cacheBundle = MiniProgramCacheBundle.fileBacked(
        rootDirectory: tempDirectory,
      );
      const loader = ManifestLoader();

      await loader.load(
        miniProgramId: 'profile_center',
        sdkVersion: '1.1.0',
        source: source,
        manifestCache: cacheBundle.manifestCache,
        screenCache: cacheBundle.screenCache,
        capabilityRegistry: CapabilityRegistry(const [CapabilityIds.auth]),
        featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
        logger: const DebugPrintSdkLogger(),
      );

      final manifestsDir = Directory('${tempDirectory.path}/manifests');
      final screensDir = Directory('${tempDirectory.path}/screens');

      expect(await manifestsDir.exists(), isFalse);
      expect(await screensDir.exists(), isFalse);
    });
  });
}

class _MutableMiniProgramSource implements MiniProgramSource {
  _MutableMiniProgramSource({required this.manifest, required this.screenJson});

  MiniProgramManifest manifest;
  int screenCalls = 0;
  Map<String, dynamic> screenJson;
  MiniProgramSourceException? manifestException;
  MiniProgramSourceException? screenException;

  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async {
    final exception = manifestException;
    if (exception != null) {
      throw exception;
    }
    return manifest;
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    screenCalls++;
    final exception = screenException;
    if (exception != null) {
      throw exception;
    }
    return screenJson;
  }
}

MiniProgramManifest _buildManifest({
  required MiniProgramCachePolicy cachePolicy,
}) {
  return MiniProgramManifest(
    id: 'profile_center',
    version: '1.0.0',
    entry: 'home',
    contractVersion: '1.0.0',
    sdkVersionRange: const SdkVersionRange(value: '>=1.0.0 <2.0.0'),
    requiredCapabilities: const [CapabilityIds.auth],
    cachePolicy: cachePolicy,
  );
}

const Map<String, dynamic> _helloScreenJson = <String, dynamic>{
  'schemaVersion': 1,
  'screenId': 'home',
  'root': {
    'type': 'text',
    'props': {'data': 'Hello'},
    'children': [],
  },
};
