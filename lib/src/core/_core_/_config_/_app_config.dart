part of '../core.dart';

class EffectiveAppConfig {
  final String appName;
  final List<ProjectionFamily> projectionFamilies;
  final List<FaTheme> additionalThemes;
  final Duration garbageCollectionInterval;
  final Duration notificationFetchInterval;
  final Duration codeFlowRetentionPeriod;
  final int maxStoredLogEntryCount;
  final DebugOptions debugOptions;
  final ConsoleDebugOptions consoleDebugOptions;
  final OverlayCursorConfig overlayCursorConfig;

  final Future<void> Function({required Locale locale}) _updateLocale;
  final Function() _registerActivities;
  final Function() _registerShelves;
  final ShowDebugNetworkInspector _showDebugNetworkInspector;
  final FlutterArtistOverlayAdapter _overlayAdapter;

  /// The immutable, whitelisted set of types permitted to establish global sessions.
  final Set<Type> authorizedSessionEstablishers;

  final FlutterArtistLoginLogoutAdapter _loginLogoutAdapter;
  final FlutterArtistNotificationAdapter? _notificationAdapter;
  final FlutterArtistGlobalDataAdapter _globalDataAdapter;
  final FlutterArtistAppCatalogAdapter _appCatalogAdapter;
  final FlutterArtistUiAdapter? _uiAdapter;

  FlutterArtistUiAdapter? get uiAdapter => _uiAdapter;

  // Private constructor so only the framework can instantiate it
  EffectiveAppConfig._({
    required this.appName,
    required this.projectionFamilies,
    required this.additionalThemes,
    required this.garbageCollectionInterval,
    required this.notificationFetchInterval,
    required this.codeFlowRetentionPeriod,
    required this.maxStoredLogEntryCount,
    required this.debugOptions,
    required this.consoleDebugOptions,
    required this.overlayCursorConfig,
    //
    required Future<void> Function({required Locale locale}) updateLocale,
    required Function() registerActivities,
    required Function() registerShelves,
    required ShowDebugNetworkInspector showDebugNetworkInspector,
    required FlutterArtistOverlayAdapter overlayAdapter,
    required this.authorizedSessionEstablishers,
    required FlutterArtistLoginLogoutAdapter loginLogoutAdapter,
    required FlutterArtistNotificationAdapter? notificationAdapter,
    required FlutterArtistGlobalDataAdapter globalDataAdapter,
    required FlutterArtistAppCatalogAdapter appCatalogAdapter,
    required FlutterArtistUiAdapter? uiAdapter,
  })  : _updateLocale = updateLocale,
        _registerActivities = registerActivities,
        _registerShelves = registerShelves,
        _showDebugNetworkInspector = showDebugNetworkInspector,
        _overlayAdapter = overlayAdapter,
        _loginLogoutAdapter = loginLogoutAdapter,
        _notificationAdapter = notificationAdapter,
        _globalDataAdapter = globalDataAdapter,
        _appCatalogAdapter = appCatalogAdapter,
        _uiAdapter = uiAdapter;

  /// Factory to capture and freeze the configuration state at startup.
  factory EffectiveAppConfig.fromConfiguration(AppConfiguration config) {
    return EffectiveAppConfig._(
      appName: config.appName,
      // Deep copy or freeze the list to prevent external mutations
      authorizedSessionEstablishers:
          Set.unmodifiable(config.authorizedSessionEstablishers()),
      projectionFamilies: List.unmodifiable(config.projectionFamilies()),
      additionalThemes: List.unmodifiable(config.additionalThemes()),
      garbageCollectionInterval: config.garbageCollectionInterval,
      notificationFetchInterval: config.notificationFetchInterval,
      codeFlowRetentionPeriod: config.codeFlowRetentionPeriod,
      maxStoredLogEntryCount: config.maxStoredLogEntryCount,
      debugOptions: config.debugOptions,
      consoleDebugOptions: config.consoleDebugOptions,
      overlayCursorConfig: config.overlayCursorConfig,
      //
      updateLocale: config.updateLocale,
      registerActivities: config.registerActivities,
      registerShelves: config.registerShelves,
      showDebugNetworkInspector: config.showDebugNetworkInspector,
      overlayAdapter: config.overlayAdapter,
      loginLogoutAdapter: config.loginLogoutAdapter,
      notificationAdapter: config.notificationAdapter,
      globalDataAdapter: config.globalDataAdapter,
      appCatalogAdapter: config.appCatalogAdapter,
      uiAdapter: config.uiAdapter,
    );
  }

  /// Verifies if the given [loginableModule] (Task or Prozess Type) is legally
  /// allowed to alter the global user session.
  bool isAuthorizedSessionEstablisher(Type loginableModule) {
    return authorizedSessionEstablishers.contains(loginableModule);
  }
}
