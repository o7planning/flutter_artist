part of '../../core.dart';


/// Entry representing a single active mnemonic binding.
class FaMnemonicEntry {
  final String mnemonicKey;
  final String Function() resolveLabel;
  final Object owner;
  final bool Function() isActive;
  final VoidCallback? Function() resolveInvoker;

  const FaMnemonicEntry({
    required this.mnemonicKey,
    required this.resolveLabel,
    required this.owner,
    required this.isActive,
    required this.resolveInvoker,
  });

  String get label => resolveLabel();

  bool get canInvoke => isActive() && resolveInvoker() != null;

  void invoke() {
    if (!isActive()) return;
    final VoidCallback? invoker = resolveInvoker();
    invoker?.call();
  }
}
