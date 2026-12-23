/// Fallback implementation for non-web platforms.
bool downloadTextFilePlatform({
  required String content,
  required String fileName,
  required String mimeType,
}) {
  return false;
}

/// Fallback implementation for non-web platforms.
bool openTextInNewTabPlatform({
  required String content,
  required String mimeType,
}) {
  return false;
}
