part of '__utils.dart';

/// Utility helpers for copying text to the system clipboard with root-overlay
/// toast feedback.
class CopyUtils {
  /// Copies [text] to the clipboard and displays a brief confirmation toast via
  /// `FlutterArtist.overlayAdapter.showCopiedToast()` so it stays visible above dialogs.
  static void copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text)).then((_) {
      if (!context.mounted) return;
      FlutterArtist.overlayFeedback.showCopiedToast();
    });
  }
}