part of '../../core.dart';

/// Compact keyboard-driven dialog shown when multiple enabled [MnemonicControl]
/// widgets share the same [mnemonicKey] on the active screen/layer.
class _FaMnemonicConflictDialog extends StatefulWidget {
  final String mnemonicKey;
  final List<({FaMnemonicEntry entry, String label})> choices;

  const _FaMnemonicConflictDialog({
    required this.mnemonicKey,
    required this.choices,
  });

  static Future<FaMnemonicEntry?> show({
    required BuildContext context,
    required String mnemonicKey,
    required List<FaMnemonicEntry> candidates,
  }) {
    // Resolve labels eagerly here (outside any build phase) so widget build()
    // never invokes context.visitChildElements().
    final List<({FaMnemonicEntry entry, String label})> resolvedChoices =
    candidates
        .map((FaMnemonicEntry e) => (entry: e, label: e.label))
        .toList(growable: false);

    return showDialog<FaMnemonicEntry>(
      context: context,
      barrierDismissible: true,
      // Use a lighter barrier so numbered badges (1, 2, ...) on the underlying
      // buttons remain clearly visible while choosing.
      barrierColor: Colors.black26,
      builder: (BuildContext dialogContext) {
        return _FaMnemonicConflictDialog(
          mnemonicKey: mnemonicKey,
          choices: resolvedChoices,
        );
      },
    );
  }

  @override
  State<_FaMnemonicConflictDialog> createState() =>
      _FaMnemonicConflictDialogState();
}

class _FaMnemonicConflictDialogState extends State<_FaMnemonicConflictDialog> {
  final FocusNode _dialogFocusNode = FocusNode(
    debugLabel: 'FaMnemonicConflictDialogFocus',
  );

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _dialogFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _dialogFocusNode.dispose();
    super.dispose();
  }

  int? _resolveChoiceIndex(LogicalKeyboardKey key) {
    const List<LogicalKeyboardKey> digits = <LogicalKeyboardKey>[
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit8,
      LogicalKeyboardKey.digit9,
    ];
    const List<LogicalKeyboardKey> numpads = <LogicalKeyboardKey>[
      LogicalKeyboardKey.numpad1,
      LogicalKeyboardKey.numpad2,
      LogicalKeyboardKey.numpad3,
      LogicalKeyboardKey.numpad4,
      LogicalKeyboardKey.numpad5,
      LogicalKeyboardKey.numpad6,
      LogicalKeyboardKey.numpad7,
      LogicalKeyboardKey.numpad8,
      LogicalKeyboardKey.numpad9,
    ];

    final int dIdx = digits.indexOf(key);
    if (dIdx >= 0) return dIdx;

    final int nIdx = numpads.indexOf(key);
    if (nIdx >= 0) return nIdx;

    return null;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop(null);
      return KeyEventResult.handled;
    }

    final int? index = _resolveChoiceIndex(event.logicalKey);
    if (index != null && index < widget.choices.length) {
      Navigator.of(context).pop(widget.choices[index].entry);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme
        .of(context)
        .colorScheme;
    final String shortcutLabel = MnemonicControlShortcut(
      mnemonicKey: widget.mnemonicKey,
    ).shortcutLabel;
    final int visibleCount =
    widget.choices.length > 9 ? 9 : widget.choices.length;

    return Focus(
      focusNode: _dialogFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        title: Row(
          children: [
            Icon(
              Icons.keyboard_alt_outlined,
              size: 18,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Multiple Actions ($shortcutLabel)',
                style: Theme
                    .of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Press 1–$visibleCount to run, or Esc to cancel:',
                  style: Theme
                      .of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              for (int i = 0; i < visibleCount; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () =>
                        Navigator.of(context).pop(widget.choices[i].entry),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: colorScheme.outlineVariant,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                color: colorScheme.onPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.choices[i].label,
                              style: Theme
                                  .of(context)
                                  .textTheme
                                  .bodyMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
