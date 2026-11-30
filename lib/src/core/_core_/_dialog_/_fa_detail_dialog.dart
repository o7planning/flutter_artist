part of '../core.dart';

/// Displays detailed diagnostic or guidance messages formatted with basic
/// HTML (`<b>` and `<i>` tags) inside a scrollable dialog using
/// [HtmlSelectableRichText].
class FaDetailDialog extends StatelessWidget {
  final String title;
  final String content;
  final String closeLabel;
  final IconData? icon;
  final Color? accentColor;
  final double maxWidth;
  final double maxHeight;

  const FaDetailDialog({
    super.key,
    required this.content,
    this.title = 'Details & Resolution',
    this.closeLabel = 'Close',
    this.icon = Icons.info_outline_rounded,
    this.accentColor,
    this.maxWidth = 600,
    this.maxHeight = 460,
  });

  /// Shows [FaDetailDialog] and mirrors the convenience of snackbar helpers.
  static Future<void> show({
    required BuildContext context,
    required String content,
    String title = 'Details & Resolution',
    String closeLabel = 'Close',
    IconData? icon = Icons.info_outline_rounded,
    Color? accentColor,
    double maxWidth = 600,
    double maxHeight = 460,
    bool barrierDismissible = true,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (BuildContext dialogContext) {
        return FaDetailDialog(
          title: title,
          content: content,
          closeLabel: closeLabel,
          icon: icon,
          accentColor: accentColor,
          maxWidth: maxWidth,
          maxHeight: maxHeight,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color effectiveAccent = accentColor ?? theme.colorScheme.primary;
    final TextStyle baseTextStyle =
        theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14);

    // Restrict inline formatting to bold and italic tags as requested.
    final Map<String, TextStyle> tagStyles = <String, TextStyle>{
      'b': const TextStyle(fontWeight: FontWeight.bold),
      'i': const TextStyle(fontStyle: FontStyle.italic),
    };

    // If the project defines a custom `FaDialog` wrapper widget, wrap or
    // delegate the dialog shell here while keeping `HtmlSelectableRichText` inside.
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: maxHeight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(theme, effectiveAccent),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: HtmlSelectableRichText(
                  content,
                  style: baseTextStyle.copyWith(height: 1.5),
                  tagStyles: tagStyles,
                ),
              ),
            ),
            const Divider(height: 1),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, Color effectiveAccent) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: effectiveAccent, size: 22),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(closeLabel),
          ),
        ],
      ),
    );
  }
}
