part of '../../core.dart';

/// Public widget binding a single button or action widget to [mnemonicKey]
/// (triggered via `Ctrl + Shift + X` on Windows/Linux or `Cmd + Shift + X` on
/// macOS on `KeyDownEvent`).
class MnemonicControl extends StatelessWidget {
  final String mnemonicKey;
  final Widget child;
  final String? description;

  /// Optional base tooltip text. When provided (and the child does not already
  /// contain its own [Tooltip]), [MnemonicControl] wraps the child in a [Tooltip]
  /// formatted with the platform shortcut suffix (e.g. `"Query User (⌘ + Shift + A)"`).
  final String? tooltip;

  final MnemonicControlConfig? config;

  const MnemonicControl({
    super.key,
    required this.mnemonicKey,
    required this.child,
    this.description,
    this.tooltip,
    this.config,
  });

  @override
  Widget build(BuildContext context) {
    return MnemonicControlBuilder(
      ownerClassInstance: this,
      description: description,
      mnemonicKey: mnemonicKey,
      tooltip: tooltip,
      config: config,
      build: () => child,
    );
  }
}
