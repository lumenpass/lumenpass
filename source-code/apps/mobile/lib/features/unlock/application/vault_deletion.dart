import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lumenpass_core/lumenpass_core.dart';

import '../../../core/repository/providers.dart';
import '../../../core/services/cloud_database_service.dart';
import '../../../core/services/cloud_vault_cache.dart';
import 'database_registry.dart';

/// One-shot executor that permanently deletes a vault registered in the
/// database registry: the underlying database file (local) or the remote
/// cloud file plus its local cache copy, the vault's persisted unlock
/// secrets, and the registry entry itself.
///
/// Constructed per deletion via [createVaultDeletionProvider]; the
/// `databaseDeletionStarted` flag lets callers detect the point of no return
/// while the destructive work is in flight.
class VaultDeletion {
  VaultDeletion({required this.ref, required this.record});

  final Ref ref;
  final DatabaseRecord record;

  bool _databaseDeletionStarted = false;

  /// True once the destructive phase has begun (the remote file or local
  /// database file is about to be deleted). Callers use this to decide
  /// whether partial-failure cleanup (re-arming timers, restoring UI state)
  /// is still meaningful.
  bool get databaseDeletionStarted => _databaseDeletionStarted;

  bool get _isCloudBacked =>
      record.cloudFileId != null &&
      record.cloudFileId!.isNotEmpty &&
      (record.storageType == 'googleDrive' ||
          record.storageType == 'dropbox' ||
          record.storageType == 'oneDrive' ||
          record.storageType == 'webdav' ||
          record.storageType == 'sftp' ||
          record.storageType == 's3');

  /// Deletes the vault permanently. [closeActiveVault] is invoked
  /// synchronously first, when provided, so callers holding the vault open
  /// can dispose the in-memory session before the file disappears (a
  /// scheduled save would otherwise recreate it).
  ///
  /// Returns true when the vault was fully deleted. Throws on failure —
  /// once [databaseDeletionStarted] flips to true the deletion cannot be
  /// safely undone, so callers should not retry blindly after that point.
  Future<bool> execute({void Function()? closeActiveVault}) async {
    closeActiveVault?.call();

    // Best effort: remove biometric / PIN unlock data so secrets for a
    // deleted vault don't linger in secure storage. Never block the deletion
    // on this cleanup.
    try {
      final unlockService = ref.read(vaultUnlockServiceProvider);
      final vaultId = await resolvedVaultUnlockId(record, unlockService);
      await unlockService.clearPersistentUnlock(vaultId);
    } catch (_) {
      // Ignore — the registry entry removal below still unlists the vault.
    }

    _databaseDeletionStarted = true;

    if (_isCloudBacked) {
      await CloudDatabaseService.instance.permanentlyDeleteDatabaseFile(
        record.storageType,
        record.cloudFileId!,
      );
    }

    // Delete the on-disk copy. For local vaults this is the vault itself
    // (resolvedLocalDatabasePath heals the stale iOS app-container path);
    // for cloud-backed vaults it is the encrypted cache file.
    try {
      final localPath = await resolvedLocalDatabasePath(record);
      final file = File(localPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // The cloud file (or the absence of a local copy) is what defines the
      // vault; a missing/unlockable cache file must not fail the deletion.
    }

    await ref
        .read(databaseRegistryProvider.notifier)
        .unregisterDeletedDatabase(record.id);

    return true;
  }
}

/// Builds a [VaultDeletion] for the given record, bound to the current
/// provider container. One instance per deletion attempt.
final createVaultDeletionProvider =
    Provider<VaultDeletion Function(DatabaseRecord record)>(
      (ref) => (record) => VaultDeletion(ref: ref, record: record),
    );
