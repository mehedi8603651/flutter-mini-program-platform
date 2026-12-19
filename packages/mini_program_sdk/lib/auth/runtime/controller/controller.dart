part of '../../mini_program_auth.dart';

class MiniProgramAuthController extends ChangeNotifier {
  MiniProgramAuthController({
    required MiniProgramAuthStore store,
    this.paths = const MiniProgramAuthBackendPaths(),
    MiniProgramAuthClock? clock,
  }) : _store = store,
       _clock = clock ?? (() => DateTime.now().toUtc());

  factory MiniProgramAuthController.inMemory({
    MiniProgramAuthBackendPaths paths = const MiniProgramAuthBackendPaths(),
    MiniProgramAuthClock? clock,
  }) {
    return MiniProgramAuthController(
      store: InMemoryMiniProgramAuthStore(),
      paths: paths,
      clock: clock,
    );
  }

  factory MiniProgramAuthController.secure({
    MiniProgramAuthBackendPaths paths = const MiniProgramAuthBackendPaths(),
    FlutterSecureStorage? storage,
    MiniProgramAuthClock? clock,
  }) {
    return MiniProgramAuthController(
      store: SecureMiniProgramAuthStore(storage: storage),
      paths: paths,
      clock: clock,
    );
  }

  final MiniProgramAuthStore _store;
  final MiniProgramAuthClock _clock;
  final MiniProgramAuthBackendPaths paths;
  final Map<String, MiniProgramAuthSession> _sessions =
      <String, MiniProgramAuthSession>{};
  final Map<String, MiniProgramAuthSnapshot> _snapshots =
      <String, MiniProgramAuthSnapshot>{};

  final _generations = <String, int>{};
  final _refreshes = <String, Future<MiniProgramAuthResult>>{};
  final _storageTails = <String, Future<void>>{};

  bool _disposed = false;
  int _generation(String appId) => _disposed ? -1 : _generations[appId] ?? 0;

  @override
  void dispose() {
    _disposed = true;
    _sessions.clear();
    _snapshots.clear();
    _generations.clear();
    _refreshes.clear();
    super.dispose();
  }

  int _begin(String appId) {
    if (_disposed) throw StateError("Auth controller disposed.");
    _refreshes.remove(appId);
    return _generations[appId] = _generation(appId) + 1;
  }

  MiniProgramAuthResult _superseded(String appId) => MiniProgramAuthResult(
    success: false,
    snapshot: snapshot(appId),
    errorCode: 'auth_superseded',
  );

  // Queue reads too, so no restore can observe storage mid-sign-out.
  Future<T> _storage<T>(String appId, Future<T> Function() operation) {
    final prior = _storageTails[appId] ?? Future<void>.value();
    final pending = prior.then((_) => operation());
    // Propagate errors to the caller without blocking subsequent operations.
    _storageTails[appId] = pending.then<void>((_) {}, onError: (Object _) {});
    return pending;
  }

  MiniProgramAuthSnapshot snapshot(String miniProgramId) {
    return _snapshots[miniProgramId.trim()] ??
        const MiniProgramAuthSnapshot.unknown();
  }

  MiniProgramAuthSession? session(String miniProgramId) {
    return _sessions[miniProgramId.trim()];
  }

  Future<MiniProgramAuthResult> restore({
    required String miniProgramId,
    required MiniProgramBackendConnector? connector,
  }) {
    return _restoreAuthSession(
      this,
      miniProgramId: miniProgramId,
      connector: connector,
    );
  }

  Future<MiniProgramAuthResult> signInEmail({
    required String miniProgramId,
    required MiniProgramBackendConnector connector,
    required String email,
    required String password,
  }) {
    return _runEmailAuth(
      this,
      miniProgramId: miniProgramId,
      connector: connector,
      endpoint: paths.emailSignIn,
      loadingStatus: MiniProgramAuthStatus.signingIn,
      email: email,
      password: password,
    );
  }

  Future<MiniProgramAuthResult> signUpEmail({
    required String miniProgramId,
    required MiniProgramBackendConnector connector,
    required String email,
    required String password,
  }) {
    return _runEmailAuth(
      this,
      miniProgramId: miniProgramId,
      connector: connector,
      endpoint: paths.emailSignUp,
      loadingStatus: MiniProgramAuthStatus.signingUp,
      email: email,
      password: password,
    );
  }

  Future<MiniProgramAuthResult> refresh({
    required String miniProgramId,
    required MiniProgramBackendConnector connector,
  }) {
    final appId = miniProgramId.trim();
    if (_disposed) return Future.value(_superseded(appId));
    final generation = _generation(appId);
    final status = snapshot(appId).status;
    if (status == MiniProgramAuthStatus.signingIn ||
        status == MiniProgramAuthStatus.signingUp) {
      return Future.value(_superseded(appId));
    }
    return _refreshes[appId] ??=
        Future.microtask(
          () => _refreshAuthSession(
            this,
            miniProgramId: appId,
            connector: connector,
            generation: generation,
          ),
        ).whenComplete(() {
          if (_generation(appId) == generation) _refreshes.remove(appId);
        });
  }

  Future<MiniProgramAuthResult> signOut({
    required String miniProgramId,
    required MiniProgramBackendConnector? connector,
  }) {
    return _signOutAuthSession(
      this,
      miniProgramId: miniProgramId,
      connector: connector,
    );
  }

  Future<MiniProgramBackendRequest> authorizeRequest({
    required MiniProgramBackendRequest request,
    required MiniProgramBackendConnector? connector,
  }) {
    return _authorizeAuthRequest(this, request: request, connector: connector);
  }

  void _setSnapshot(String appId, MiniProgramAuthSnapshot snapshot) {
    if (_disposed) return;
    _snapshots[appId] = snapshot;
    notifyListeners();
  }
}
