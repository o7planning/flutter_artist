part of '../../core.dart';

/// Public widget binding a single button or action widget to [mnemonicKey]
/// (triggered via `Ctrl + Shift + X` on Windows/Linux or `Cmd + Shift + X` on
/// macOS on `KeyDownEvent`).
class MnemonicControl extends StatelessWidget {
  final String mnemonicKey;
  final Widget child;
  final String? description;
  final MnemonicControlConfig? config;

  const MnemonicControl({
    super.key,
    required this.mnemonicKey,
    required this.child,
    this.description,
    this.config,
  });

  @override
  Widget build(BuildContext context) {
    return MnemonicControlBuilder(
      ownerClassInstance: this,
      description: description,
      mnemonicKey: mnemonicKey,
      config: config,
      build: () => child,
    );
  }
}
