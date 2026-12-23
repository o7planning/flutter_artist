import 'stub/code_flow_export_helper_stub.dart'
    if (dart.library.js_interop) 'stub/code_flow_export_helper_web.dart';

/// Cross-platform helper for downloading code flow exports or opening them
/// in a new browser tab on Flutter Web.
class CodeFlowExportHelper {
  const CodeFlowExportHelper._();

  /// Downloads [content] as [fileName] with the given [mimeType].
  /// Returns `true` on supported web targets, or `false` otherwise.
  static bool downloadTextFile({
    required String content,
    required String fileName,
    required String mimeType,
  }) {
    return downloadTextFilePlatform(
      content: content,
      fileName: fileName,
      mimeType: mimeType,
    );
  }

  /// Opens [content] in a new browser tab using a UTF-8 Blob URL.
  ///
  /// Defaults to `text/plain;charset=utf-8` so browsers typically render Markdown
  /// inline in the new tab instead of forcing a file download.
  /// Returns `true` if opened, or `false` if unsupported or blocked by a popup blocker.
  static bool openTextInNewTab({
    required String content,
    String mimeType = 'text/plain;charset=utf-8',
  }) {
    return openTextInNewTabPlatform(
      content: content,
      mimeType: mimeType,
    );
  }
}
