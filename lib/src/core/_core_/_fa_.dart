part of 'core.dart';

final FlutterArtist = _FlutterArtist();

const _isOverlayMode = false;

class _FlutterArtist extends _Core {
  bool __appStarted = false;
  bool _navigatorStated = false;
  bool _lockAddMoreQuery = false;

  /// Public notification gateway for SnackBars and compact root-overlay toasts.
  FlutterArtistOverlayFeedback get overlayFeedback =>
      _OverlayFeedbackProxy(appConfig._overlayAdapter);

  /// Whether a global loading overlay mask is currently active.
  bool get isOverlayOpen => appConfig._overlayAdapter.isOverlayOpen;

  final deskV1 = _DeskCoreV1();

  final focusTracker = FocusTracker();

  final backstage = _Backstage();

  final userWorkspace = UserWorkspaceState();

  final mnemonicRegistry = FaMnemonicRegistry();

  _FlutterArtistNavigatorObserver? __navigatorObserver;

  _FlutterArtistNavigatorObserver get navigatorObserver {
    if (__navigatorObserver == null) {
      // IMPORTANT:
      // LOGIC: #0001
      FlutterArtist._navigatorStated = true;
      __navigatorObserver = _FlutterArtistNavigatorObserver();
    }
    return __navigatorObserver!;
  }

  final Set<RouteKey> __commonRouteKeys = {};

  late final FlutterArtistRouter router;

  bool testCaseMode = false;

  final debugRegister = _DebugRegister();

  final clock = FaSystemClock();

  final garbageCollector = _GarbageCollector();

  final garbageScheduler = _GarbageScheduler();

  late final storage = _Storage();

  final executor = _Executor();

  final backgroundExecutor = _BackgroundExecutor();

  final _rootQueue = _XRootQueue();

  late final GlobalsManager globalsManager;

  late final LocaleManager localeManager;

  late final ThemeManager themeManager;

  late final EffectiveAppConfig appConfig;

  BlockAfterQueryDirective _defaultAfterQueryDirective =
      BlockAfterQueryDirective.setAnItemAsCurrentIfNeed;

  BlockAfterQueryDirective get defaultAfterQueryDirective =>
      _defaultAfterQueryDirective;

  late final FlutterArtistNotificationService? __notificationService;

  late final Logger logger;
  late final CodeFlowLogger codeFlowLogger;

  final List<ILogListener> _logListeners = [];
  final List<INotificationListener> _notificationListeners = [];

  final List<Future<dynamic>> __futureExecutionUnitList = [];

  // ***************************************************************************
  // ***************************************************************************

  _FlutterArtist();

  // ***************************************************************************
  // ***************************************************************************

  void _addCommonRouteKey(RouteKey routeKey) {
    __commonRouteKeys.add(routeKey);
  }

  void _removeCommonRouteKey(RouteKey routeKey) {
    __commonRouteKeys.remove(routeKey);
  }

  bool isCommonRouteKey(RouteKey routeKey) {
    return __commonRouteKeys.contains(routeKey);
  }

  // ***************************************************************************

  @Deprecated("Do Not Use")
  void resetForTestOnly() {
    storage._resetForTestOnly();
  }

  @Deprecated("Do Not Use, Test Only")
  void debugSetDefaultAfterQueryDirective(
      BlockAfterQueryDirective defaultAfterQueryDirective) {
    _defaultAfterQueryDirective = defaultAfterQueryDirective;
  }

  ///
  /// GetX sample code:
  /// ```dart
  /// FlutterArtist.logout(offAllAndGotoRoute: () {
  ///    Get.offAllNamed(LoginScreen.routeName);
  /// });
  /// ```
  ///
  Future<void> logout({required Function() offAllAndGotoRoute}) async {
    logger.clear();
    storage._logout();
    userWorkspace.clear();
    await globalsManager._logout();
    offAllAndGotoRoute();
  }

  // docs: [14683].
  ILoggedInUser? get loggedInUser {
    return globalsManager.loggedInUser;
  }

  IGlobalData? get globalData {
    return globalsManager.globalData;
  }

  AppCatalog? get appCatalog {
    return globalsManager.permittedAppCatalog;
  }

  ///
  /// Sets or updates the logged in User.
  ///
  /// This method will throw an error if the new user and the old user do not have the same username.
  ///
  /// ```dart
  /// if(oldLoggedInUser != null
  ///           && oldLoggedInUser!.userName != loggedInUser.userName) {
  ///    throw Exception("You need to log out before setting up a new user.");
  /// }
  /// ```
  ///
  Future<bool> _setOrUpdateLoggedInUser({
    required ExecutionTrace executionTrace,
    required ILoggedInUser loggedInUser,
    required bool requiresTheSameUser,
  }) async {
    executionTrace.addNonControllableCall(
      codeId: "#021000",
      caller: globalsManager,
      methodName: "_setOrUpdateLoggedInUserSafely",
      suffixShortDesc: "",
      parameters: {
        "loggedInUser": loggedInUser,
        "requiresTheSameUser": requiresTheSameUser,
      },
    );
    // This method never throw error.
    return await globalsManager._setOrUpdateLoggedInUserSafely(
      executionTrace: executionTrace,
      loggedInUser: loggedInUser,
      requiresTheSameUser: requiresTheSameUser,
    );
  }

  Future<void> removeStoredLoggedInUser() async {
    await globalsManager.removeStoredLoggedInUser();
  }

  Future<void> setOrUpdateLoggedInUser(ILoggedInUser loggedInUser) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "setOrUpdateLoggedInUser",
      parameters: {
        "loggedInUser": loggedInUser,
      },
      isLibMethod: true,
    );
    await _setOrUpdateLoggedInUser(
      executionTrace: executionTrace,
      loggedInUser: loggedInUser,
      requiresTheSameUser: true,
    );
  }

  // Docs: [14841] - FlutterArtist Start.
  Future<void> start({
    required AppConfiguration appConfiguration,
    required FlutterArtistRouter router,
  }) async {
    print("[FLUTTER-ARTIST] - FlutterArtist.start() - BEGIN");

    // Install global focus & shortcut guard early so F1/F2/Cmd+K work even on screens without regions.
    _GlobalFocusGuard.ensureInstalled();

    if (__appStarted) {
      throw DebugUtils.getFatalError("App already started!");
    }
    __appStarted = true;
    //
    appConfig = EffectiveAppConfig.fromConfiguration(appConfiguration);
    this.router = router;
    // IMPORTANT: Call this before using ExecutionTrace.
    codeFlowLogger = CodeFlowLogger(
      codeFlowRetentionPeriod: appConfig.codeFlowRetentionPeriod,
    );

    final executionTrace =
        FlutterArtist.codeFlowLogger._addStartup(ownerClassInstance: this);
    try {
      await __start(executionTrace: executionTrace);
      garbageScheduler.start();
    } catch (e, _) {
      executionTrace.printToConsole();
      print("\n\n");
      __showStartupError(executionTrace: executionTrace, error: e);
      rethrow;
    }
    print("[FLUTTER-ARTIST] - FlutterArtist.start() - DONE");
  }

  Future<void> __start({
    required ExecutionTrace executionTrace,
  }) async {
    await FaIsarStorage.init();
    logger = Logger(maxStoredLogEntryCount: appConfig.maxStoredLogEntryCount);
    //
    executionTrace.addInfo(
      codeId: "#S0000",
      shortDesc: "Begin FlutterArtist Config...\n"
          "Note: You see this debug information because the <b>FlutterArtist.start()</b> method is called in <b>main.dart</b>.",
      parameters: {},
      tipDocument: TipDocument.start,
    );
    //
    executionTrace.addNonControllableCall(
      codeId: "#S0200",
      caller: storage,
      methodName: "_init",
      suffixShortDesc: "",
      parameters: {
        "appConfig": appConfig,
      },
      tipDocument: TipDocument.appConfiguration,
    );
    // This method may throw error and stop app.
    storage._init(
      executionTrace: executionTrace,
      appConfig: appConfig,
    );
    //
    // Global Manager:
    //
    executionTrace.addInfo(
      codeId: "#S0400",
      shortDesc: "Creating <b>globalsManager</b>..",
      tipDocument: TipDocument.globalData,
    );
    globalsManager = GlobalsManager._(
      loginLogoutAdapter: appConfig._loginLogoutAdapter,
      globalDataAdapter: appConfig._globalDataAdapter,
      appCatalogAdapter: appConfig._appCatalogAdapter,
    );
    executionTrace.addNonControllableCall(
      codeId: "#S0500",
      caller: globalsManager,
      methodName: "_init",
      suffixShortDesc:
          "This method will read all the user data that was previously stored in <b>Local</b>.",
      tipDocument: TipDocument.globalData,
    );
    await globalsManager._init(executionTrace);
    //
    // Theme Manager:
    //
    themeManager = ThemeManager._(
      globalsManager: globalsManager,
    );
    //
    // Locale Manager:
    //
    localeManager = LocaleManager._(
      globalsManager: globalsManager,
      localeAdapter: FlutterArtistLocaleAdapter(
        updateLocale: (Locale locale) async {
          await appConfig._updateLocale(locale: locale);
        },
      ),
    );
    //
    final ILoggedInUser? loggedInUser = FlutterArtist.loggedInUser;
    //
    if (loggedInUser != null) {
      executionTrace.addInfo(
        codeId: "#S0540",
        shortDesc: "Automatic authentication successful!",
        parameters: {
          "loggedInUser": loggedInUser,
        },
      );
      executionTrace.addNonControllableCall(
        codeId: "#S0560",
        caller: localeManager,
        methodName: "_getStoredLocalLocale",
        suffixShortDesc: "To read saved locale from <b>Local</b>...",
      );
      final Locale? locale = localeManager.storedLocale;

      executionTrace.addInfo(
        codeId: "#S0580",
        shortDesc: "Got stored @locale: ${debugObjHtml(locale)}.",
      );
    }
    //
    // Notification:
    //
    final notiAdapter = appConfig._notificationAdapter;
    if (notiAdapter == null) {
      __notificationService = null;
    } else if (notiAdapter is SimpleNotificationAdapter) {
      __notificationService = SimpleNotificationService(notiAdapter);
    } else if (notiAdapter is FirebaseNotificationAdapter) {
      __notificationService = FirebaseNotificationService(notiAdapter);
    } else if (notiAdapter is SSENotificationAdapter) {
      __notificationService = SSENotificationService(notiAdapter);
    } else {
      throw UnimplementedError("TODO: Notification: $notiAdapter");
    }
    //
    executionTrace.addInfo(
      codeId: "#S0680",
      shortDesc: "Start notificationEngine.",
    );
    //
    // IMPORTANT: No await.
    //
    if (__notificationService != null) {
      print(
          "[FLUTTER_ARTIST] ${getClassNameWithoutGenerics(__notificationService)}.initialize()");
      __notificationService.initialize();
    }
  }

  void addLogListener(ILogListener listener) {
    if (!_logListeners.contains(listener)) {
      _logListeners.add(listener);
    }
  }

  void removeLogListener(ILogListener listener) {
    _logListeners.remove(listener);
  }

  void addNotificationListener(INotificationListener listener) {
    if (!_notificationListeners.contains(listener)) {
      _notificationListeners.add(listener);
    }
  }

  void removeNotificationListener(INotificationListener listener) {
    _notificationListeners.remove(listener);
  }

  Future<dynamic> _executeExecutionUnit({
    bool showOverlay = true,
    required Future<dynamic> Function() asyncFunction,
  }) {
    Future<dynamic> future = asyncFunction();
    __futureExecutionUnitList.add(future);
    future.whenComplete(() {
      if (_isOverlayMode) {
        // Default 30:
        Future.delayed(const Duration(milliseconds: 0), () {
          __futureExecutionUnitList.remove(future);
        });
      } else {
        __futureExecutionUnitList.remove(future);
      }
    });
    if (showOverlay) {
      _showOverlayIfNeed();
    }
    return future;
  }

  void _showOverlayIfNeed() {
    if (isOverlayOpen) {
      return;
    }
    _runWithOverlay(
      asyncFunction: () async {
        await Future.doWhile(
          () => Future.delayed(
            // Default?
            const Duration(milliseconds: 0),
          ).then(
            (_) {
              return __futureExecutionUnitList.isNotEmpty;
            },
          ),
        );
      },
    );
  }

  Future<void> _runWithOverlay({
    required Future<dynamic> Function() asyncFunction,
  }) async {
    await appConfig._overlayAdapter.runWithOverlay(
      opacity: _isOverlayMode ? 0.3 : 0.02,
      asyncFunction: asyncFunction,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Opens the context-aware [KeyboardShortcutsDialog] and restores focus
  /// upon dismissal.
  static Future<void> showKeyboardShortcutsDialog({BuildContext? context}) {
    return KeyboardShortcutsDialog.show(context: context);
  }

  // ***************************************************************************
  // DEBUG INSPECTOR PRECHECKS & CAPABILITY CHECKS
  // ***************************************************************************

  Actionable<ShowDebugInspectorPrecheck> checkBeforeShowDebugInspector({
    bool requiresRecentModule = false,
  }) {
    return ShowDebugInspectorPrecheckUtils.checkBeforeShowDebugInspector(
      loggedInUser: loggedInUser,
      requiresRecentModule: requiresRecentModule,
      hasRecentModule: userWorkspace.hasRecentModule,
    );
  }

  // 1. State Inspector (Block / Scalar / Prozess / Task)
  Actionable<ShowDebugInspectorPrecheck> checkBeforeShowDebugState() {
    return checkBeforeShowDebugInspector();
  }

  bool canShowDebugState() {
    return checkBeforeShowDebugState().yes;
  }

  // 2. App Inspector
  Actionable<ShowDebugInspectorPrecheck> checkBeforeShowDebugAppInspector() {
    return checkBeforeShowDebugInspector();
  }

  bool canShowDebugAppInspector() {
    return checkBeforeShowDebugAppInspector().yes;
  }

  // 3. Module Structure Inspector
  Actionable<ShowDebugInspectorPrecheck>
      checkBeforeShowDebugModuleStructureInspector() {
    return checkBeforeShowDebugInspector(requiresRecentModule: true);
  }

  bool canShowDebugModuleStructureInspector() {
    return checkBeforeShowDebugModuleStructureInspector().yes;
  }

  // 4. UI Context Inspector
  Actionable<ShowDebugInspectorPrecheck>
      checkBeforeShowDebugUiContextInspector() {
    return checkBeforeShowDebugInspector(requiresRecentModule: true);
  }

  bool canShowDebugUiContextInspector() {
    return checkBeforeShowDebugUiContextInspector().yes;
  }

  // 5. Theme Inspector
  Actionable<ShowDebugInspectorPrecheck>
      checkBeforeShowDebugFaThemeInspector() {
    return checkBeforeShowDebugInspector();
  }

  bool canShowDebugFaThemeInspector() {
    return checkBeforeShowDebugFaThemeInspector().yes;
  }

  bool canShowDebugThemeInspector() {
    return checkBeforeShowDebugFaThemeInspector().yes;
  }

  // 6. FaColors Inspector
  Actionable<ShowDebugInspectorPrecheck>
      checkBeforeShowDebugFaColorsInspector() {
    return checkBeforeShowDebugInspector();
  }

  bool canShowDebugFaColorsInspector() {
    return checkBeforeShowDebugFaColorsInspector().yes;
  }

  // 7. Network Inspector
  Actionable<ShowDebugInspectorPrecheck>
      checkBeforeShowDebugNetworkInspector() {
    return checkBeforeShowDebugInspector();
  }

  bool canShowDebugNetworkInspector() {
    return checkBeforeShowDebugNetworkInspector().yes;
  }

  // 8. Code Flow Inspector
  Actionable<ShowDebugInspectorPrecheck> checkBeforeShowDebugFlowInspector() {
    return checkBeforeShowDebugInspector();
  }

  bool canShowDebugFlowInspector() {
    return checkBeforeShowDebugFlowInspector().yes;
  }

  // 9. Log Viewer
  Actionable<ShowDebugInspectorPrecheck> checkBeforeShowDebugLogViewer() {
    return checkBeforeShowDebugInspector();
  }

  bool canShowDebugLogViewer() {
    return logger.hasLogEntries();
  }

  // ***************************************************************************
  // DEBUG INSPECTOR LAUNCHERS
  // ***************************************************************************

  Future<Actionable<ShowDebugInspectorPrecheck>> showDebugNetworkInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugNetworkInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    await appConfig._showDebugNetworkInspector(FlutterArtistCore.context);
    return actionable;
  }

  // ***************************************************************************
  // ***************************************************************************

  // TODO: Show all active components of all shelves.
  Future<Actionable<ShowDebugInspectorPrecheck>> showDebugUiContextInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugUiContextInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    final FeatureModule module = userWorkspace._getRecentModule()!;
    return await module.showDebugUiContextInspector(
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<Actionable<ShowDebugInspectorPrecheck>> showDebugAppInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugAppInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    final BuildContext context = FlutterArtistCore.context;
    await DebugAppInspectorDialog.show(
      context: context,
      shelf: null,
    );
    return actionable;
  }

  Future<Actionable<ShowDebugInspectorPrecheck>> showDebugFaThemeInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugFaThemeInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    final BuildContext context = FlutterArtistCore.context;
    await FaThemeInspectorDialog.show(context);
    return actionable;
  }

  Future<Actionable<ShowDebugInspectorPrecheck>> showDebugFaColorsInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugFaColorsInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    final BuildContext context = FlutterArtistCore.context;
    await FaColorsInspectorDialog.show(context);
    return actionable;
  }

  Future<Actionable<ShowDebugInspectorPrecheck>> showDebugFlowInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugFlowInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    final BuildContext context = FlutterArtistCore.context;
    await CodeFlowInspectorDialog.show(context: context);
    return actionable;
  }

  Future<Actionable<ShowDebugInspectorPrecheck>>
      showDebugModuleStructureInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugModuleStructureInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    final FeatureModule module = userWorkspace._getRecentModule()!;
    return await module.showDebugModuleStructureInspector(
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  Future<Actionable<ShowDebugInspectorPrecheck>> showDebugLogViewer({
    int? logEntryId,
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugLogViewer();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    final BuildContext context = FlutterArtistCore.context;
    await LogViewerDialog.show(
      context: context,
      logger: logger,
      logEntryId: logEntryId,
    );
    return actionable;
  }

  // TODO: (Internal)
  void internalNotifyLog() {
    Future.delayed(
      Duration.zero,
      () {
        for (ILogListener listener in [..._logListeners]) {
          if (listener is State) {
            State state = listener as State;
            if (!state.mounted) {
              _logListeners.remove(listener);
              continue;
            }
          }
          listener.onLog();
        }
      },
    );
  }

  void _notifyNotification(INotificationSummary notificationSummary) {
    for (INotificationListener listener in [..._notificationListeners]) {
      if (listener is State) {
        State state = listener as State;
        if (!state.mounted) {
          _notificationListeners.remove(listener);
          continue;
        }
      }
      listener.handleNotification(notificationSummary);
    }
  }

  void showDebugMenu({
    required BuildContext context,
    RelativeRect? position,
    PopupMenuPositionBuilder? positionBuilder,
  }) {
    DebugMenuBuilder.build().show(
      context: context,
      position: position,
      positionBuilder: positionBuilder,
    );
  }

  void __showStartupError({
    required ExecutionTrace executionTrace,
    required Object error,
  }) {
    runApp(_StartupErrorViewer(executionTrace: executionTrace, error: error));
  }

  ///
  /// Very Dangerous Method. Call Internal only.
  ///
  void _clearActivitiesAndShelves() {
    // storage.__clearShelves();
    // desk.__clearActivities();
  }
}
