part of '../core.dart';

class GlobalsManager extends _Core {
  int _performLoadGlobalDataCount = 0;

  int get performLoadGlobalDataCount => _performLoadGlobalDataCount;

  IGlobalData? _globalData;

  AppCatalog? _permittedAppCatalog;

  ILoggedInUser? _loggedInUser;

  ILoggedInUser? get loggedInUser => _loggedInUser;

  IGlobalData? get globalData => _globalData;

  AppCatalog? get permittedAppCatalog => _permittedAppCatalog;

  final FlutterArtistLoginLogoutAdapter loginLogoutAdapter;

  final FlutterArtistGlobalDataAdapter globalDataAdapter;

  final FlutterArtistAppCatalogAdapter? appCatalogAdapter;

  FaMetadata? _faMetadata;

  final ui = _LoggedInUserUiComponents();
  bool __initiated = false;

  GlobalsManager._({
    required this.loginLogoutAdapter,
    required this.globalDataAdapter,
    this.appCatalogAdapter,
  });

  /// Resolves the effective permitted [AppCatalog] using [appCatalogAdapter].
  /// Returns `null` when [appCatalogAdapter] is not configured.
  Future<AppCatalog?> _loadPermittedAppCatalog({
    required ExecutionTrace executionTrace,
    required ILoggedInUser loggedInUser,
    required IGlobalData globalData,
    required String loadStepCodeId,
    required String loadErrorCodeId,
    required String filterStepCodeId,
    required String filterErrorCodeId,
    required String resultCodeId,
    required bool showSnackBarOnError,
  }) async {
    final FlutterArtistAppCatalogAdapter? adapter = appCatalogAdapter;
    if (adapter == null) {
      return null;
    }

    final AppCatalog rawCatalog;
    try {
      executionTrace.addControllableCall(
        codeId: loadStepCodeId,
        caller: adapter,
        methodName: "performLoadAppCatalog",
        suffixShortDesc: "",
        parameters: {
          "loggedInUser": loggedInUser,
          "globalData": globalData,
        },
        note:
        "Loading application catalog for user ${debugObjHtml(loggedInUser)}.",
      );
      rawCatalog = await adapter.performLoadAppCatalog(
        loggedInUser: loggedInUser,
        globalData: globalData,
      );
    } catch (e, stackTrace) {
      final errorInfo = ErrorInfo.fromError(error: e, stackTrace: stackTrace);
      if (showSnackBarOnError) {
        showErrorSnackBar(
          message: errorInfo.errorMessage,
          errorDetails: errorInfo.errorDetails,
        );
      }
      executionTrace.addInfo(
        codeId: loadErrorCodeId,
        shortDesc:
        "The ${debugObjHtml(
            adapter)}.performLoadAppCatalog() method was called with an error.",
        errorInfo: errorInfo,
      );
      rethrow;
    }

    final Set<String>? allowedKeys;
    try {
      executionTrace.addControllableCall(
        codeId: filterStepCodeId,
        caller: adapter,
        methodName: "performLoadPermittedCatalogItemKeys",
        suffixShortDesc: "",
        parameters: {
          "loggedInUser": loggedInUser,
          "globalData": globalData,
        },
        note:
        "Resolving permitted CatalogItem.itemKey allow-list for ${debugObjHtml(
            loggedInUser)}.",
      );
      allowedKeys = await adapter.performLoadPermittedCatalogItemKeys(
        loggedInUser: loggedInUser,
        globalData: globalData,
      );
    } catch (e, stackTrace) {
      final errorInfo = ErrorInfo.fromError(error: e, stackTrace: stackTrace);
      if (showSnackBarOnError) {
        showErrorSnackBar(
          message: errorInfo.errorMessage,
          errorDetails: errorInfo.errorDetails,
        );
      }
      executionTrace.addInfo(
        codeId: filterErrorCodeId,
        shortDesc:
        "The ${debugObjHtml(
            adapter)}.performLoadPermittedCatalogItemKeys() method was called with an error.",
        errorInfo: errorInfo,
      );
      rethrow;
    }

    // When performLoadPermittedCatalogItemKeys() returns null, trust rawCatalog as-is;
    // otherwise filter items and prune empty group branches.
    final AppCatalog resolvedCatalog = allowedKeys == null
        ? rawCatalog
        : rawCatalog.filterByPermittedItemKeys(allowedKeys);

    executionTrace.addInfo(
      codeId: resultCodeId,
      shortDesc:
      "Resolved @permittedAppCatalog (${resolvedCatalog.referencedItems
          .length} permitted items).",
    );
    final CatalogWarningInfo? catalogWarning = resolvedCatalog.warningInfo;
    if (catalogWarning != null) {
      executionTrace.addInfo(
        codeId: "#CAT409",
        shortDesc: catalogWarning.toString(),
      );
      if (showSnackBarOnError) {
        final FlutterArtistAppCatalogAdapter adapter =
            FlutterArtist.appConfig._appCatalogAdapter;
        final String message =
            "${catalogWarning.message}. See ${getClassNameWithoutGenerics(
            adapter)}";

        _addWarningToLogger(
          module: null,
          warningMessage: message,
          warningDetails: catalogWarning.details,
          stackTrace: null,
          tipDocument: null,
        );
        showErrorSnackBar(
          message: message,
          errorDetails: catalogWarning.details,
        );
      }
    }
    return resolvedCatalog;
  }

  ///
  /// This method is called only once when FlutterArtist is started.
  ///
  Future<void> _init(ExecutionTrace executionTrace) async {
    if (__initiated) return;
    __initiated = true;
    executionTrace.addInfo(
      codeId: "#GM000",
      shortDesc:
      "Call <b>FaIsarStorage.getLatestMetadata()</b> to read user information that was previously saved locally.",
    );
    _faMetadata = await FaIsarStorage.getLatestMetadata();

    if (_faMetadata == null) {
      print("Stored @faMetadata is NULL");
      executionTrace.addInfo(
        codeId: "#GM040",
        shortDesc: "Read @faMetadata: <b>NULL</b>.",
      );
      return;
    }
    executionTrace.addInfo(
      codeId: "#GM050",
      shortDesc:
      "Prefer theme: <b>${_faMetadata!
          .themeName}</b>. Prefer locale: <b>${_faMetadata!.localeCode}</b>",
    );

    print("Read stored themeName: ${_faMetadata!.themeName}");
    FaThemeHub.instance.setThemeByName(_faMetadata!.themeName);

    executionTrace.addInfo(
      codeId: "#GM060",
      shortDesc: "Read @userName: <b>${_faMetadata!.userId}</b>.",
    );

    ILoggedInUser? loggedInUser;
    try {
      executionTrace.addNonControllableCall(
        codeId: "#GM070",
        caller: FaIsarStorage,
        methodName: "getDecryptedUserJson",
        suffixShortDesc: "",
        parameters: {
          "userId": _faMetadata!.userId,
        },
      );
      final String? loggedInUserJson =
      await FaIsarStorage.getDecryptedUserJson(_faMetadata!.userId);

      if (loggedInUserJson != null) {
        final traceStep = executionTrace.addControllableCall(
          codeId: "#GM080",
          caller: loginLogoutAdapter,
          methodName: "fromJson",
          suffixShortDesc:
          "To convert above <b>JSON String</b> to <b>${getTypeNameWithoutGenerics(
              ILoggedInUser)}</b> object.",
          parameters: {
            "jsonString": loggedInUserJson,
          },
          tipDocument: TipDocument.loginLogoutAdapter,
        );
        traceStep.setExtraInfo([loggedInUserJson]);
        //
        loggedInUser = loginLogoutAdapter.fromJson(loggedInUserJson);
        executionTrace.addInfo(
          codeId: "#GM100",
          shortDesc: "Got value: ${debugObjHtml(loggedInUser)}.",
        );
      }
    } catch (e, stackTrace) {
      ErrorInfo errorInfo = ErrorInfo.fromError(
        error: e,
        stackTrace: stackTrace,
      );
      executionTrace.addInfo(
        codeId: "#GM120",
        shortDesc:
        "The ${debugObjHtml(
            loginLogoutAdapter)}.fromJson() method was called with an error.",
        note: "You need to log in again via the login page.",
        errorInfo: errorInfo,
      );
      return;
    }
    //
    if (loggedInUser == null) {
      executionTrace.addInfo(
        codeId: "#GM140",
        shortDesc:
        "The ${debugObjHtml(
            loginLogoutAdapter)}.fromJson() method returned null.",
        note: "You need to log in again via the login page.",
      );
      return;
    }
    ILoggedInUser refreshedUser;
    try {
      executionTrace.addControllableCall(
        codeId: "#GM160",
        caller: loginLogoutAdapter,
        methodName: "performReloadLoggedInUser",
        suffixShortDesc: "",
        parameters: {
          "loggedInUser": loggedInUser,
        },
      );
      refreshedUser = await loginLogoutAdapter.performReloadLoggedInUser(
        loggedInUser: loggedInUser,
      );
    } catch (e, stackTrace) {
      final errorInfo = ErrorInfo.fromError(error: e, stackTrace: stackTrace);
      //
      executionTrace.addInfo(
        codeId: "#GM180",
        shortDesc:
        "The ${debugObjHtml(
            loginLogoutAdapter)}.performReloadLoggedInUser() method was called with an error.",
        errorInfo: errorInfo,
      );
      executionTrace.printToConsole();
      return;
    }
    if (refreshedUser.userName != loggedInUser.userName) {
      executionTrace.addInfo(
        codeId: "#GM190",
        shortDesc:
        "The ${debugObjHtml(
            loginLogoutAdapter)}.performReloadLoggedInUser() an invalid user, the username has been changed.",
      );
      executionTrace.printToConsole();
      return;
    }

    // Run third-party login hooks with the freshly reloaded user before bootstrapping data.
    try {
      executionTrace.addControllableCall(
        codeId: "#GM200",
        caller: loginLogoutAdapter,
        methodName: "addThirdPartyLogicOnLogin",
        suffixShortDesc: "",
        parameters: {
          "loggedInUser": refreshedUser,
        },
        tipDocument: TipDocument.loginLogoutAdapter,
      );
      loginLogoutAdapter.addThirdPartyLogicOnLogin(refreshedUser);
    } catch (e, stackTrace) {
      final errorInfo = ErrorInfo.fromError(error: e, stackTrace: stackTrace);
      //
      executionTrace.addInfo(
        codeId: "#GM240",
        shortDesc:
        "The ${debugObjHtml(
            loginLogoutAdapter)}.addThirdPartyLogicOnLogin() method was called with an error.",
        errorInfo: errorInfo,
      );
      executionTrace.printToConsole();
      return;
    }

    // Load Global Data into a local variable first so failed startup never leaves a zombie session.
    IGlobalData globalData;
    try {
      _performLoadGlobalDataCount++;
      executionTrace.addControllableCall(
        codeId: "#GM360",
        caller: globalDataAdapter,
        methodName: "performLoadGlobalData",
        suffixShortDesc: "",
        parameters: {
          "loggedInUser": refreshedUser,
        },
        note:
        "This method requires calling an <b>API</b> to retrieve global data for user ${debugObjHtml(
            refreshedUser)}.",
        tipDocument: TipDocument.loginLogoutAdapter,
      );
      globalData = await globalDataAdapter.performLoadGlobalData(
        loggedInUser: refreshedUser,
      );
    } catch (e, stackTrace) {
      ErrorInfo errorInfo = ErrorInfo.fromError(
        error: e,
        stackTrace: stackTrace,
      );
      executionTrace.addInfo(
        codeId: "#GM420",
        shortDesc:
        "The ${debugObjHtml(
            globalDataAdapter)}.performLoadGlobalData() method was called with an error.",
        errorInfo: errorInfo,
      );
      executionTrace.printToConsole();
      return;
    }

    // Load and filter permittedAppCatalog only after refreshedUser and globalData succeed.
    final AppCatalog? permittedAppCatalog;
    try {
      permittedAppCatalog = await _loadPermittedAppCatalog(
        executionTrace: executionTrace,
        loggedInUser: refreshedUser,
        globalData: globalData,
        loadStepCodeId: "#GM450",
        loadErrorCodeId: "#GM460",
        filterStepCodeId: "#GM470",
        filterErrorCodeId: "#GM480",
        resultCodeId: "#GM490",
        showSnackBarOnError: false,
      );
    } catch (_) {
      executionTrace.printToConsole();
      return;
    }

    // Commit session state atomically only after user, globalData, and permitted catalog succeed.
    _globalData = globalData;
    _permittedAppCatalog = permittedAppCatalog;
    await _setOrUpdateLoggedInUserSafely(
      executionTrace: executionTrace,
      loggedInUser: refreshedUser,
      requiresTheSameUser: true,
    );
    //
    executionTrace.addInfo(
      codeId: "#GM640",
      shortDesc:
      "Reading <b>Extra Global Prop Names</b> from <b>Local</b>. For example: favorite 'locale' and 'theme'.",
      note:
      "This information is stored locally when the user selects a preferred 'locale' or 'theme'.",
      tipDocument: TipDocument.locale,
    );
  }

  Future<void> removeStoredLoggedInUser() async {
    try {
      if (_loggedInUser == null) {
        return;
      }
      await FaIsarStorage.removeUser(_loggedInUser!.userName);
    } catch (e, stackTrace) {
      print("\n\n******** Error removeStoredLoggedInUser: $e ************");
      print(stackTrace);
      return;
    }
  }

  ///
  /// IMPORTANT: This method never throw an error!
  /// Store LoggedInUser data to Local.
  ///
  Future<bool> _setOrUpdateLoggedInUserSafely({
    required ExecutionTrace executionTrace,
    required ILoggedInUser loggedInUser,
    required bool requiresTheSameUser,
  }) async {
    if (requiresTheSameUser &&
        _loggedInUser != null &&
        _loggedInUser!.userName != loggedInUser.userName) {
      final errorMessage = "The new and old user must have the same 'userName' "
          "or you must log out before calling this method.";
      final List<String>? errorDetails = null;
      //
      showErrorSnackBar(
        message: errorMessage,
        errorDetails: errorDetails,
      );
      //
      executionTrace.addInfo(
        codeId: "#022020",
        shortDesc: errorMessage,
        errorInfo: ErrorInfo(
          errorMessage: errorMessage,
          errorDetails: errorDetails,
          stackTrace: null,
        ),
      );
      return false;
    }
    _loggedInUser = loggedInUser;
    // Store on local device:
    try {
      executionTrace.addControllableCall(
        codeId: "#022420",
        caller: loginLogoutAdapter,
        methodName: "toJson",
        suffixShortDesc:
        "To convert ${debugObjHtml(loggedInUser)} to <b>JSON String</b>.",
        parameters: {
          "loggedInUser": loggedInUser,
        },
        tipDocument: TipDocument.loginLogoutAdapter,
      );
      String json = loginLogoutAdapter.toJson(loggedInUser);
      //
      executionTrace.addInfo(
        codeId: "#022440",
        shortDesc: "Storing the above <b>JSON String</b> to <b>Local</b>.",
        extraInfos: [json],
      );
      print("@SAVE userJson --> Call FaIsarStorage.saveSettings()");
      await FaIsarStorage.saveSettings(
        userId: _loggedInUser!.userName,
        userJson: json,
      );
    } catch (e, stackTrace) {
      print("ERROR: $e");
      print(stackTrace);
      final warningHtmlMessage =
          "Warning: Unable to store <b>JSON String</b> to <b>Local</b>..\n"
          "This means that the login information cannot be remembered.";
      final appWarning = AppFatalErrorUtils._createAppWarning(
        HtmlUtils.removeTags(warningHtmlMessage),
      );
      //
      print(appWarning);
      //
      final errorInfo = ErrorInfo.fromError(
        error: e,
        stackTrace: stackTrace,
      );
      // This is warning.
      executionTrace.addInfo(
        codeId: "#022480",
        shortDesc: warningHtmlMessage,
        errorInfo: errorInfo,
      );
      return true;
    }
    return true;
  }

  ///
  /// IMPORTANT: This method never throw an error!
  /// Loads GlobalData and optional permittedAppCatalog before mutating active session fields.
  ///
  Future<bool> _performLoadGlobalDataAndCatalogSafely({
    required ExecutionTrace executionTrace,
    required ILoggedInUser loggedInUser,
  }) async {
    final IGlobalData loadedGlobalData;
    try {
      // Load GlobalData:
      executionTrace.addControllableCall(
        codeId: "#034240",
        caller: globalDataAdapter,
        methodName: "performLoadGlobalData",
        suffixShortDesc: "",
        parameters: {
          "loggedInUser": loggedInUser,
        },
        note:
        "You can access global data via <b>FlutterArtist.globalsManager.globalData</b>.",
        tipDocument: TipDocument.globalData,
      );
      _performLoadGlobalDataCount++;
      loadedGlobalData = await globalDataAdapter.performLoadGlobalData(
        loggedInUser: loggedInUser,
      );
      executionTrace.addInfo(
        codeId: "#034280",
        shortDesc: "Got @globalData: ${debugObjHtml(loadedGlobalData)}",
        tipDocument: TipDocument.globalData,
      );
    } catch (e, stackTrace) {
      ErrorInfo errorInfo = ErrorInfo.fromError(
        error: e,
        stackTrace: stackTrace,
      );
      showErrorSnackBar(
        message: errorInfo.errorMessage,
        errorDetails: errorInfo.errorDetails,
      );
      executionTrace.addInfo(
        codeId: "#034300",
        shortDesc:
        "The ${debugObjHtml(
            globalDataAdapter)}.performLoadGlobalData() method called with an error!",
        errorInfo: errorInfo,
      );
      return false;
    }

    final AppCatalog? resolvedPermittedCatalog;
    try {
      resolvedPermittedCatalog = await _loadPermittedAppCatalog(
        executionTrace: executionTrace,
        loggedInUser: loggedInUser,
        globalData: loadedGlobalData,
        loadStepCodeId: "#034320",
        loadErrorCodeId: "#034360",
        filterStepCodeId: "#034370",
        filterErrorCodeId: "#034380",
        resultCodeId: "#034390",
        showSnackBarOnError: true,
      );
    } catch (_) {
      return false;
    }

    _globalData = loadedGlobalData;
    _permittedAppCatalog = resolvedPermittedCatalog;
    //
    try {
      ui.refreshAllViews();
    } catch (e, stackTrace) {
      print(stackTrace);
    }
    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Internal method invoked exclusively by the framework's Task or Prozess execution units
  /// when a [SessionEstablisher] workflow completes its submission.
  ///
  /// Returns `true` if the session, global data, and permitted catalog were successfully initialized;
  /// throws an [AppError] or returns `false` if any step fails.
  Future<bool> _establishSessionFromWorkflow({
    required ExecutionTrace executionTrace,
    required Object workflowUnit,
    required ILoggedInUser? loggedInUser,
  }) async {
    // 1. Security Whitelist Verification (AppConfig Guard)
    // Ensures that arbitrary modules cannot hijack the global user session.
    if (!FlutterArtist.appConfig
        .isAuthorizedSessionEstablisher(workflowUnit.runtimeType)) {
      throw AppError(
        errorMessage:
        "Security Violation: Workflow '${getClassName(
            workflowUnit)}' attempted "
            "to establish a user session but is not registered in AppConfig.",
      );
    }

    if (loggedInUser == null) {
      final String message =
          "No authenticated user data returned from ${getClassNameWithoutGenerics(
          workflowUnit)}.";
      executionTrace.addInfo(
        codeId: "#020060",
        shortDesc: "Got value >> @loggedInUser: null.\n$message",
      );
      showErrorSnackBar(message: message, errorDetails: null);
      return false;
    }

    // 2. Log Masked Access Token for Diagnostics
    String? tokenPrefix = loggedInUser.accessToken;
    if (tokenPrefix != null) {
      tokenPrefix =
      tokenPrefix.length > 2 ? tokenPrefix.substring(0, 2) : tokenPrefix;
      tokenPrefix = "$tokenPrefix...";
    }

    executionTrace.addInfo(
      codeId: "#020100",
      shortDesc: "Got LoggedInUser: ${debugObjHtml(loggedInUser)}."
          "\n - @accessToken: <b>$tokenPrefix</b>.",
    );

    // 3. Trigger Third-Party Login Adapters (Analytics, Push Notifications, etc.)
    try {
      executionTrace.addControllableCall(
        codeId: "#022060",
        caller: loginLogoutAdapter,
        methodName: "addThirdPartyLogicOnLogin",
        suffixShortDesc: "",
        parameters: {"loggedInUser": loggedInUser},
        tipDocument: TipDocument.loginLogoutAdapter,
      );
      loginLogoutAdapter.addThirdPartyLogicOnLogin(loggedInUser);
    } catch (e, stackTrace) {
      final errorInfo = ErrorInfo.fromError(error: e, stackTrace: stackTrace);
      executionTrace.addInfo(
        codeId: "#022080",
        shortDesc:
        "The ${debugObjHtml(
            loginLogoutAdapter)}.addThirdPartyLogicOnLogin() method threw an error.",
        errorInfo: errorInfo,
      );
      executionTrace.printToConsole();
      return false;
    }

    // 4. Bootstrap Global Application Data and permittedAppCatalog before persisting session.
    // If either fails, login is treated as unsuccessful without persisting partial session state.
    bool loaded = await _performLoadGlobalDataAndCatalogSafely(
      executionTrace: executionTrace,
      loggedInUser: loggedInUser,
    );
    if (!loaded) {
      _globalData = null;
      _permittedAppCatalog = null;
      executionTrace.printToConsole();
      return false;
    }

    // 5. Safely Update LoggedInUser in RAM & Persistent Storage once bootstrap succeeds.
    executionTrace.addNonControllableCall(
      codeId: "#020200",
      caller: this,
      methodName: "_setOrUpdateLoggedInUserSafely",
      suffixShortDesc: "",
      parameters: {
        "loggedInUser": loggedInUser,
        "requiresTheSameUser": false,
      },
    );

    bool saved = await _setOrUpdateLoggedInUserSafely(
      executionTrace: executionTrace,
      loggedInUser: loggedInUser,
      requiresTheSameUser: false,
    );
    if (!saved) {
      executionTrace.printToConsole();
      return false;
    }

    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> _logout() async {
    if (_loggedInUser != null) {
      await FaIsarStorage.removeUser(_loggedInUser!.userName);
    }
    try {
      loginLogoutAdapter.addThirdPartyLogicOnLogout();
    } catch (e, stackTrace) {
      print("ERROR in addThirdPartyLogicOnLogout: $e");
      print(stackTrace);
    }
    _loggedInUser = null;
    _globalData = null;
    _permittedAppCatalog = null;
    ui.refreshAllViews();
  }
}
