import 'package:flutter/material.dart';

import '../../../core/ui/app_snack_bar.dart';
import '../../../core/ui/lumen_brand_chrome.dart';

/// Confirmation + progress dialog for permanently deleting a vault.
///
/// Shows a destructive confirmation first. Once confirmed, [onDelete] runs
/// while the dialog shows an in-progress state. Resolves to `true` only when
/// [onDelete] completes successfully; if it fails before the vault's
/// underlying file deletion has begun ([databaseDeletionStarted] still
/// false), the error is shown and the dialog resolves to `false` so the
/// caller can restore its pre-deletion state.
Future<bool> showDeleteVaultDialog(
  BuildContext context, {
  required String vaultName,
  required bool isLocal,
  required Future<void> Function() onDelete,
  required bool Function() databaseDeletionStarted,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    // Destructive flow: never dismissible by tapping the barrier.
    barrierDismissible: false,
    builder: (dialogContext) => _ConfirmDeleteVaultDialog(
      vaultName: vaultName,
      isLocal: isLocal,
      onDelete: onDelete,
      databaseDeletionStarted: databaseDeletionStarted,
    ),
  );
  return confirmed ?? false;
}

class _ConfirmDeleteVaultDialog extends StatefulWidget {
  const _ConfirmDeleteVaultDialog({
    required this.vaultName,
    required this.isLocal,
    required this.onDelete,
    required this.databaseDeletionStarted,
  });

  final String vaultName;
  final bool isLocal;
  final Future<void> Function() onDelete;
  final bool Function() databaseDeletionStarted;

  @override
  State<_ConfirmDeleteVaultDialog> createState() =>
      _ConfirmDeleteVaultDialogState();
}

class _ConfirmDeleteVaultDialogState extends State<_ConfirmDeleteVaultDialog> {
  bool _deleting = false;
  String? _error;

  bool get _deletionBegun => widget.databaseDeletionStarted();

  Future<void> _confirm() async {
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await widget.onDelete();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      if (_deletionBegun) {
        // The vault file was already being destroyed when the failure
        // occurred — the deletion cannot be undone, so treat it as done and
        // surface what went wrong (e.g. the registry update failed).
        AppSnackBar.error(
          context,
          'The vault was deleted, but some cleanup steps failed: '
          '${_shortError(e)}',
        );
        Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _deleting = false;
        _error = _shortError(e);
      });
    }
  }

  String _shortError(Object e) {
    final text = e.toString();
    const prefix = 'Exception: ';
    if (text.startsWith(prefix)) return text.substring(prefix.length);
    return text;
  }

  String get _description {
    if (widget.isLocal) {
      return 'This permanently deletes "${widget.vaultName}" and its '
          '.kdbx file from this device. Entries cannot be recovered, even '
          'with your master password.';
    }
    return 'This permanently deletes "${widget.vaultName}" from your cloud '
          'storage. Entries cannot be recovered, even with your master '
          'password.';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_deleting,
      child: AlertDialog(
        title: Text(_deleting ? 'Deleting vault…' : 'Delete vault?'),
        content: _deleting
            ? Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                  SizedBox(width: 14),
                  Expanded(child: Text('Removing the vault permanently…')),
                ],
              )
            : Text(
                _error == null
                    ? _description
                    : '$_description\n\n$_error',
              ),
        actions: [
          LumenGlassButton.secondary(
            label: 'Cancel',
            compact: true,
            onPressed: _deleting ? null : () => Navigator.of(context).pop(false),
          ),
          const SizedBox(width: 6),
          FilledButton(
            onPressed: _deleting ? null : _confirm,
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
