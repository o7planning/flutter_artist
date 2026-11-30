part of '../../core.dart';

/// Callback signature invoked when a registered mnemonic action is triggered.
typedef FaMnemonicInvokeCallback = void Function();

/// Optional conflict resolver hook when multiple enabled actions share the
/// same [mnemonicKey] on the active layer (e.g. opening a `QuickDialog`).
typedef FaMnemonicConflictHandler = Future<void> Function(
    BuildContext context,
    String mnemonicKey,
    List<FaMnemonicEntry> candidates,
    );
