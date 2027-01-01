part of '../mini_program_host.dart';

extension _MiniProgramHostPublisherBackend on _MiniProgramHostState {
  MiniProgramBackendConnector? _backendConnectorFor(
    LoadedMiniProgram loadedMiniProgram, {
    required void Function(Uri) onAccepted,
  }) {
    if (loadedMiniProgram.publisherBackendUnavailable) return null;
    final contract = loadedMiniProgram.publisherBackendContract;
    if (contract == null) {
      return widget.backendConnector;
    }
    final source = widget.source;
    final policy = source is MiniProgramPublisherApiPolicyProvider
        ? (source as MiniProgramPublisherApiPolicyProvider)
              .publisherApiPolicyFor(contract.appId)
        : const MiniProgramPublisherApiPolicy();
    if (!policy.enabled) {
      return const DisabledMiniProgramBackendConnector();
    }
    final deliveryContext = source is MiniProgramDeliveryContextProvider
        ? (source as MiniProgramDeliveryContextProvider).deliveryContext
        : null;
    if (deliveryContext == null) {
      widget.logger.warn(
        'Publisher API was accepted, but the mini-program source does not '
        'provide delivery context for request headers.',
        context: <String, Object?>{'miniProgramId': contract.appId},
      );
      return null;
    }
    if (contract.appId != widget.miniProgramId) return null;
    onAccepted(contract.backendBaseUri);
    return EndpointRoutingMiniProgramBackendConnector(
      backends: <String, MiniProgramBackendEndpoint>{
        contract.appId: MiniProgramBackendEndpoint(
          baseUri: contract.backendBaseUri,
        ),
      },
      deliveryContext: deliveryContext,
    );
  }

  void _setActiveBackendConnector(MiniProgramBackendConnector? connector) {
    _disposeOwnedBackendConnector();
    _activeBackendConnector = connector;
    if (connector is DisposableMiniProgramBackendConnector &&
        !identical(connector, widget.backendConnector)) {
      _ownedBackendConnector = connector;
    }
  }

  void _installRealtime(Future<Uri?> acceptedBase) {
    final config = widget.realtime;
    final appId = widget.miniProgramId;
    final policy = config?.apps[appId];
    if (policy == null ||
        !widget.capabilityRegistry.supports(CapabilityIds.realtime)) {
      return;
    }
    final manager = MiniProgramRealtimeManager(
      appId: appId,
      state: _stateManager,
      policy: policy,
      publisherBase: acceptedBase,
      dialer: config?.dialer,
    );
    _realtimeManager = manager;
    manager.setForeground(_shouldKeepForegroundResources);
    final auth = widget.authController;
    if (auth == null) return;
    var uid = auth.session(appId)?.user.uid;
    void changed() {
      final next = auth.session(appId)?.user.uid;
      if (next == uid) return;
      uid = next;
      manager.disconnectAll();
    }

    auth.addListener(changed);
    _detachRealtimeAuth = () => auth.removeListener(changed);
  }

  void _disposeOwnedBackendConnector() {
    _detachRealtimeAuth?.call();
    _detachRealtimeAuth = null;
    _realtimeManager?.dispose();
    _realtimeManager = null;
    _ownedBackendConnector?.dispose();
    _ownedBackendConnector = null;
    _activeBackendConnector = null;
  }
}

/// A disk hit can paint before contract lookup. No request can leave until
/// the trusted source and current host policy have resolved a connector.
class _PendingConnector
    implements
        DisposableMiniProgramBackendConnector,
        MiniProgramBackendTransferResolver {
  _PendingConnector(
    Future<MiniProgramBackendConnector?> pending,
    this.hostConnector,
  ) {
    ready = pending.then<void>(
      (value) {
        if (closed) {
          _release(value);
        } else {
          delegate = value;
        }
      },
      onError: (Object _, StackTrace __) {
        /* Remain unavailable. */
      },
    );
  }
  final MiniProgramBackendConnector? hostConnector;
  late final Future<void> ready;
  MiniProgramBackendConnector? delegate;
  bool closed = false;
  @override
  Future<MiniProgramBackendResult> call(
    MiniProgramBackendRequest request,
  ) async {
    await ready;
    final connector = delegate;
    if (closed || connector == null) {
      return MiniProgramBackendResult.failed(
        message: 'Publisher API unavailable.',
        errorCode: MiniProgramErrorCodes.backendUnreachable,
      );
    }
    return connector.call(request);
  }

  @override
  MiniProgramResolvedBackendTransfer resolveTransfer(
    MiniProgramBackendRequest request,
  ) {
    final connector = delegate;
    if (closed || connector is! MiniProgramBackendTransferResolver) {
      throw StateError('Publisher transfers unavailable.');
    }
    return (connector as MiniProgramBackendTransferResolver).resolveTransfer(
      request,
    );
  }

  void _release(MiniProgramBackendConnector? connector) {
    if (connector is DisposableMiniProgramBackendConnector &&
        !identical(connector, hostConnector)) {
      connector.dispose();
    }
  }

  @override
  void dispose() {
    closed = true;
    _release(delegate);
    delegate = null;
  }
}
