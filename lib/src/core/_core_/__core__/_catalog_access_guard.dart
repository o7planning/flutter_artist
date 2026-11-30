part of '../core.dart';

/// Route guard that verifies whether a target route is permitted by the
/// active [AppCatalog] (`FlutterArtist.globalsManager.permittedAppCatalog`).
///
/// - When `permittedAppCatalog` is `null`, access is allowed so apps that do
///   not configure a catalog continue working without disruption.
/// - When `permittedAppCatalog` is non-null, access is granted only if a
///   matching [CatalogItem] exists (or if the path is explicitly exempted).
/// - When denied, it notifies the user and keeps the current route intact by
///   returning `null` from [redirect].
class CatalogAccessGuard extends FaRouteGuard {
  /// Optional route paths that remain accessible even when not listed in
  /// [AppCatalog] (e.g., `{'/login','/logout'}`).
  final Set<String> exemptPaths;

  /// Optional custom hook to notify the user when access is denied.
  /// Defaults to displaying a snackbar via [FlutterArtist.showErrorSnackBar].
  final void Function(String targetPath, FaRouteState state)? onAccessDenied;

  CatalogAccessGuard({
    this.exemptPaths = const {},
    this.onAccessDenied,
  });

  @override
  Future<bool> canActivate(FaRouteState state) async {
    final String targetPath = _resolveTargetPath(state);

    // Allow empty/unresolved paths rather than treating them as denied routes.
    if (targetPath.isEmpty) {
      return true;
    }

    final String normalizedTarget = _normalizePath(targetPath);
    if (_isExemptPath(normalizedTarget)) {
      return true;
    }

    final AppCatalog? catalog =
        FlutterArtist.globalsManager.permittedAppCatalog;
    // Allow navigation when no permitted catalog has been established.
    if (catalog == null) {
      return true;
    }

    final bool isPermitted = _isRouteInCatalog(catalog, normalizedTarget);
    if (!isPermitted) {
      _notifyDenied(targetPath, state);
    }
    return isPermitted;
  }

  @override
  Future<String?> redirect(FaRouteState state) async {
    // Return null so the router stays on the current route instead of redirecting.
    return null;
  }

  String _resolveTargetPath(FaRouteState state) {
    if (state.path.isNotEmpty) {
      return state.path;
    }
    if (state.matchedPath != null && state.matchedPath!.isNotEmpty) {
      return state.matchedPath!;
    }
    return '';
  }

  bool _isExemptPath(String normalizedTarget) {
    for (final String exempt in exemptPaths) {
      if (_normalizePath(exempt) == normalizedTarget) {
        return true;
      }
    }
    return false;
  }

  bool _isRouteInCatalog(AppCatalog catalog, String normalizedTarget) {
    // Check items referenced in the catalog tree (falls back to all items if
    // neither groups nor rootItemKeys are configured).
    for (final CatalogItem item in catalog.referencedItems) {
      if (_normalizePath(item.routeKey) == normalizedTarget) {
        return true;
      }
    }
    return false;
  }

  String _normalizePath(String rawPath) {
    if (rawPath.isEmpty) return '';
    final String parsedPath = Uri
        .parse(rawPath)
        .path;
    if (parsedPath.length > 1 && parsedPath.endsWith('/')) {
      return parsedPath.substring(0, parsedPath.length - 1);
    }
    return parsedPath;
  }

  void _notifyDenied(String targetPath, FaRouteState state) {
    final ExecutionTrace executionTrace =
    FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: 'canActivate',
      parameters: {
        'targetPath': targetPath,
      },
      isLibMethod: true,
    );

    final String message =
        'Access denied: Route "$targetPath" is not permitted in AppCatalog.';
    executionTrace.addInfo(
      codeId: '#CAT403',
      shortDesc: message,
    );

    if (onAccessDenied != null) {
      onAccessDenied!(targetPath, state);
      return;
    }

    FlutterArtist.showErrorSnackBar(
      message: message,
      errorDetails: [
        'Target route: $targetPath',
        'Current user: ${FlutterArtist.loggedInUser?.userName ?? "guest"}',
      ],
    );
  }
}
