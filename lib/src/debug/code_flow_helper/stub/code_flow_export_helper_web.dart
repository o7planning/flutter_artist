import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

web.Blob _createTextBlob({
  required String content,
  required String mimeType,
}) {
  final Uint8List bytes = utf8.encode(content);
  return web.Blob(
    <web.BlobPart>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
}

/// Triggers a browser file download using a temporary Blob URL and anchor element.
bool downloadTextFilePlatform({
  required String content,
  required String fileName,
  required String mimeType,
}) {
  final web.Blob blob = _createTextBlob(
    content: content,
    mimeType: mimeType,
  );
  final String url = web.URL.createObjectURL(blob);
  final web.HTMLAnchorElement anchor =
      web.document.createElement('a') as web.HTMLAnchorElement;
  anchor
    ..href = url
    ..download = fileName
    ..style.display = 'none';

  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();

  // Delay revocation slightly so browsers (such as Safari) can start the download cleanly.
  Future<void>.delayed(
    const Duration(seconds: 1),
    () => web.URL.revokeObjectURL(url),
  );
  return true;
}

/// Opens UTF-8 text content in a new browser tab via a Blob URL.
bool openTextInNewTabPlatform({
  required String content,
  required String mimeType,
}) {
  final web.Blob blob = _createTextBlob(
    content: content,
    mimeType: mimeType,
  );
  final String url = web.URL.createObjectURL(blob);
  final web.Window? openedWindow = web.window.open(url, '_blank');

  if (openedWindow == null) {
    web.URL.revokeObjectURL(url);
    return false;
  }

  // Keep the Blob URL alive long enough for the newly opened tab to finish loading.
  Future<void>.delayed(
    const Duration(seconds: 60),
    () => web.URL.revokeObjectURL(url),
  );
  return true;
}
