import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// Receives JSON credential transfers from the native iOS scene handoff.
class CredentialExchangeBridge {
  CredentialExchangeBridge._();

  static final CredentialExchangeBridge instance = CredentialExchangeBridge._();

  static const MethodChannel _channel = MethodChannel(
    'lumenpass/credential_exchange',
  );

  final StreamController<String> _importController =
      StreamController<String>.broadcast();
  final List<String> _pendingPayloads = <String>[];
  bool _hasListener = false;
  bool _waitingForPending = false;
  bool _initialized = false;

  /// Each emission is a JSON-encoded `ASExportedCredentialData`.
  Stream<String> get onImport => _importController.stream;

  /// Registers the handler before signaling readiness to the iOS side.
  void initialize() {
    if (_initialized) return;
    _initialized = true;

    if (!Platform.isIOS) return;

    _waitingForPending = true;
    _channel.setMethodCallHandler(_handleMethodCall);
    unawaited(_readPending());
  }

  Future<void> _readPending() async {
    try {
      final pending = await _channel.invokeListMethod<String>('getPending');
      if (pending != null) {
        // A new push may arrive while the startup reply is in flight.
        _pendingPayloads.insertAll(
          0,
          pending.where((payload) => payload.isNotEmpty),
        );
      }
    } catch (_) {
      developer.log(
        'CXP: could not read pending imports',
        name: 'credential_exchange',
      );
    } finally {
      _waitingForPending = false;
      _flushBuffered();
    }
  }

  /// Called by the controller once it has subscribed to [onImport].
  void markListenerReady() {
    _hasListener = true;
    _flushBuffered();
  }

  void _flushBuffered() {
    if (_waitingForPending || !_hasListener || !_importController.hasListener) {
      return;
    }
    for (final payload in _pendingPayloads) {
      _importController.add(payload);
    }
    _pendingPayloads.clear();
  }

  Future<void> _handleMethodCall(MethodCall call) async {
    if (call.method != 'onImport') {
      throw PlatformException(code: 'NOT_IMPLEMENTED');
    }
    final payload = call.arguments;
    if (payload is String && payload.isNotEmpty) {
      _pendingPayloads.add(payload);
      _flushBuffered();
    }
  }

  void dispose() {
    _importController.close();
  }
}
