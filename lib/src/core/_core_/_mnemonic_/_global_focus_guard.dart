part of '../core.dart';

/// Global pointer, keyboard, and post-execution focus coordinator installed once
/// during [FlutterArtist.start].
///
/// Responsibilities:
/// 1. Dispatches application-wide keyboard shortcuts (`F1` Quick Launcher,
///    `F2` / `Cmd+K` / `Ctrl+K` Launchpad, `F3` Workspace Switcher for recent
///    and pinned items, `Ctrl/Alt + L` locate region, `Ctrl + \`` /
///    `Ctrl + Shift + \`` region cycling, `Ctrl/Cmd + Shift + ?` mnemonic control
///    highlight pulse, and `Ctrl/Cmd + Shift + <Key>` custom screen controls
///    via [MnemonicControl]) once a user session is active
///    ([FlutterArtist.loggedInUser] != null)—even on screens without any
///    [_FocusableViewRegion] such as a Dashboard.
/// 2. Preserves active region focus when clicking non-focusable regions (e.g.,
///    [BlockItemsView] with [ViewMouseFocusPolicy.strictNavigationOnly]), even
///    across asynchronous [ExecutionUnit] batches that display a loading overlay.
/// 3. Transfers focus to an explicit target [ActiveFocusRegion] requested by an
///    [ExecutionUnit], superseding passive focus restoration.
class _GlobalFocusGuard {
  static bool _installed = false;
  static bool _isQuickLauncherOpen = false;
  static bool _isLaunchpadOpen = false;
  static bool _isWorkspaceSwitcherOpen = false;

  static _FocusableViewRegionState? _lastValidRegion;
  static FocusNode? _lastLeafFocusNode;
  static int? _lastLeafOrdinalIndex;

  // Priority 1: Explicit target region requested by an ExecutionUnit.
  static ActiveFocusRegion? _pendingExplicitFocusRegion;

  // Priority 2: Passive fallback region captured before a pointer-triggered batch.
  static _FocusableViewRegionState? _pendingRegionAfterExecution;
  static FocusNode? _pendingLeafNodeAfterExecution;
  static int? _pendingLeafIndexAfterExecution;

  static bool _pointerDownCaptured = false;

  /// Installs the global pointer route and hardware keyboard handler once.
  /// Should be invoked during [FlutterArtist.start] after binding initialization.
  static void ensureInstalled() {
    if (_installed) return;
    _installed = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_handlePointerEvent);
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  // ***************************************************************************

  /// Requests that keyboard focus be transferred to [targetRegion] once the
  /// current execution batch finishes, the loading overlay is dismissed, and
  /// target views have rebuilt.
  static void requestFocusAfterExecution(ActiveFocusRegion targetRegion) {
    _pendingExplicitFocusRegion = targetRegion;
    _clearPassiveRestoreTarget();

    if (!FlutterArtist.executor.isBusy &&
        FlutterArtist.executor.executingXModuleId == null) {
      onExecutionQueueCompleted();
    }
  }

  // ***************************************************************************

  static void _clearPassiveRestoreTarget() {
    _pendingRegionAfterExecution = null;
    _pendingLeafNodeAfterExecution = null;
    _pendingLeafIndexAfterExecution = null;
  }

  // ***************************************************************************

  static bool _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return false;
    }

    // Do not trigger workspace launchers or region shortcuts before login.
    if (FlutterArtist.loggedInUser == null) {
      return false;
    }

    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    final bool isCycleLocked =
        FlutterArtist.executor.isBusy || FlutterArtist.isFieldChangeCycleActive;
    final bool isDebounceLocked = FlutterArtist.hasPendingFieldTextDebounce;

    // 1. Global F1 shortcut -> Open Quick Launcher HUD (works on any screen).
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.f1 &&
        !keyboard.isControlPressed &&
        !keyboard.isAltPressed &&
        !keyboard.isMetaPressed &&
        !keyboard.isShiftPressed) {
      if (isDebounceLocked) {
        FlutterArtist._notifyFieldDebounceBlocked();
        return true;
      }
      if (!isCycleLocked &&
          !_isQuickLauncherOpen &&
          !_isLaunchpadOpen &&
          !_isWorkspaceSwitcherOpen &&
          !FlutterArtist.navigatorObserver.topRouteIsPopupRoute) {
        _openQuickLauncher();
        return true;
      }
      return false;
    }

    // 2. Global Launchpad shortcut -> F2 or Cmd+K (macOS) / Ctrl+K (Win/Linux).
    if (event is KeyDownEvent && _isLaunchpadShortcut(event, keyboard)) {
      if (isDebounceLocked) {
        FlutterArtist._notifyFieldDebounceBlocked();
        return true;
      }
      if (!isCycleLocked &&
          !_isLaunchpadOpen &&
          !_isQuickLauncherOpen &&
          !_isWorkspaceSwitcherOpen &&
          !FlutterArtist.navigatorObserver.topRouteIsPopupRoute) {
        _openLaunchpad();
        return true;
      }
      return false;
    }

    // 3. Global F3 shortcut -> Open Workspace Switcher (Recent & Pinned items).
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.f3 &&
        !keyboard.isControlPressed &&
        !keyboard.isAltPressed &&
        !keyboard.isMetaPressed &&
        !keyboard.isShiftPressed) {
      if (isDebounceLocked) {
        FlutterArtist._notifyFieldDebounceBlocked();
        return true;
      }
      if (!isCycleLocked &&
          !_isWorkspaceSwitcherOpen &&
          !_isQuickLauncherOpen &&
          !_isLaunchpadOpen &&
          !FlutterArtist.navigatorObserver.topRouteIsPopupRoute) {
        _openWorkspaceSwitcher();
        return true;
      }
      return false;
    }

    // 4. Locate active focus region (Ctrl/Alt + L).
    if (event is KeyDownEvent &&
        MnemonicShortcut.locateRegion.matches(event, keyboard)) {
      final _FocusableViewRegionState? activeRegion =
          _RegionDispatcher.currentlyFocusedRegion;
      if (activeRegion != null && activeRegion.mounted) {
        activeRegion.flashFocusIndicator();
        return true;
      }
      return false;
    }

    // 5. Cycle between active regions on the top-most route (Ctrl + ` / Ctrl + Shift + `).
    final bool isNextRegion =
        MnemonicRegionDirection.next.matches(event, keyboard);
    final bool isPrevRegion =
        MnemonicRegionDirection.previous.matches(event, keyboard);

    if (isNextRegion || isPrevRegion) {
      if (isCycleLocked) {
        return true;
      }
      if (isDebounceLocked) {
        if (event is KeyRepeatEvent) {
          return true;
        }
        final FilterModel? pendingFilter =
            FlutterArtist._activeFilterDebounceModel;
        final BaseFormModel? pendingForm =
            FlutterArtist._activeFormDebounceModel;
        if (pendingFilter != null) {
          unawaited(
            pendingFilter
                ._flushPendingTextFieldNow(sealCutout: true)
                .then((bool flushedOk) {
              if (!flushedOk) return;
              SchedulerBinding.instance.addPostFrameCallback((_) {
                RegionTraversalUtils.cycleRegion(forward: isNextRegion);
              });
            }),
          );
        } else if (pendingForm != null) {
          unawaited(
            pendingForm
                ._flushPendingTextFieldNow(sealCutout: true)
                .then((bool flushedOk) {
              if (!flushedOk) return;
              SchedulerBinding.instance.addPostFrameCallback((_) {
                RegionTraversalUtils.cycleRegion(forward: isNextRegion);
              });
            }),
          );
        }
        return true;
      }
      return RegionTraversalUtils.cycleRegion(forward: isNextRegion);
    }

    // 6. Highlight active MnemonicControls (Ctrl/Cmd + Shift + ?).
    if (!_isQuickLauncherOpen &&
        !_isLaunchpadOpen &&
        !_isWorkspaceSwitcherOpen &&
        MnemonicControlShortcut.isPeekShortcut(event, keyboard)) {
      if (isDebounceLocked) {
        if (event is KeyDownEvent) {
          FlutterArtist._notifyFieldDebounceBlocked();
        }
        return true;
      }
      if (!isCycleLocked) {
        FlutterArtist.mnemonicRegistry.triggerPeekPulse();
      }
      return true;
    }

    // 7. Screen-level custom controls wrapped with [MnemonicControl].
    if (!_isQuickLauncherOpen &&
        !_isLaunchpadOpen &&
        !_isWorkspaceSwitcherOpen) {
      final String? pressedMnemonic = MnemonicControlShortcut.matchPressedKey(
        event,
        keyboard,
      );
      if (pressedMnemonic != null) {
        if (isDebounceLocked) {
          if (event is KeyDownEvent) {
            FlutterArtist._notifyFieldDebounceBlocked();
          }
          return true;
        }
        if (isCycleLocked) {
          return true;
        }
        FlutterArtist.mnemonicRegistry.dispatch(
          FlutterArtistCore.context,
          pressedMnemonic,
        );
        return true;
      }
    }

    return false;
  }

  // ***************************************************************************

  static bool _isLaunchpadShortcut(
    KeyDownEvent event,
    HardwareKeyboard keyboard,
  ) {
    if (event.logicalKey == LogicalKeyboardKey.f2 &&
        !keyboard.isControlPressed &&
        !keyboard.isAltPressed &&
        !keyboard.isMetaPressed &&
        !keyboard.isShiftPressed) {
      return true;
    }

    if (event.logicalKey == LogicalKeyboardKey.keyK &&
        !keyboard.isAltPressed &&
        !keyboard.isShiftPressed) {
      final bool isMacOS = defaultTargetPlatform == TargetPlatform.macOS;
      if (isMacOS && keyboard.isMetaPressed && !keyboard.isControlPressed) {
        return true;
      }
      if (!isMacOS && keyboard.isControlPressed && !keyboard.isMetaPressed) {
        return true;
      }
    }

    return false;
  }

  // ***************************************************************************

  static void _openLaunchpad() {
    if (_isLaunchpadOpen) return;

    final AppCatalog? appCatalog =
        FlutterArtist.globalsManager.permittedAppCatalog;
    if (appCatalog == null) {
      // Inform the user politely instead of silently printing and doing nothing.
      const String message =
          'Launchpad is not configured because AppCatalog is unavailable. '
          'Implement FlutterArtistAppCatalogAdapter to provide module catalog data.';
      FlutterArtist.showErrorSnackBar(
        message: message,
        errorDetails: const [
          'Provide an AppCatalog implementation via FlutterArtistAppCatalogAdapter in AppConfiguration.',
        ],
      );
      return;
    }

    final BuildContext context = FlutterArtistCore.context;
    final _FocusableViewRegionState? capturedRegion =
        _RegionDispatcher.currentlyFocusedRegion;

    _isLaunchpadOpen = true;
    LaunchpadDialog.show(
      context: context,
      catalog: appCatalog,
    ).then((CatalogItem? selected) {
      if (selected != null && context.mounted) {
        context.faRouter.to(selected.routeKey);
      } else if (capturedRegion != null && capturedRegion.mounted) {
        capturedRegion.requestRegionFocus();
      }
    }).whenComplete(() {
      _isLaunchpadOpen = false;
    });
  }

  // ***************************************************************************

  static void _openWorkspaceSwitcher() {
    if (_isWorkspaceSwitcherOpen) return;

    final AppCatalog? appCatalog =
        FlutterArtist.globalsManager.permittedAppCatalog;
    if (appCatalog == null) {
      // Inform the user when catalog data is unavailable so the user knows why it cannot open.
      const String message =
          'Workspace Switcher is not configured because AppCatalog is unavailable. '
          'Implement FlutterArtistAppCatalogAdapter to provide module catalog data.';
      FlutterArtist.showErrorSnackBar(
        message: message,
        errorDetails: const [
          'Provide an AppCatalog implementation via FlutterArtistAppCatalogAdapter in AppConfiguration.',
        ],
      );
      return;
    }

    final BuildContext context = FlutterArtistCore.context;
    final _FocusableViewRegionState? capturedRegion =
        _RegionDispatcher.currentlyFocusedRegion;

    _isWorkspaceSwitcherOpen = true;
    WorkspaceSwitcherDialog.show(
      context: context,
      catalog: appCatalog,
      workspaceState: FlutterArtist.userWorkspace,
    ).then((CatalogItem? selected) {
      if (selected != null && context.mounted) {
        context.faRouter.to(selected.routeKey);
      } else if (capturedRegion != null && capturedRegion.mounted) {
        capturedRegion.requestRegionFocus();
      }
    }).whenComplete(() {
      _isWorkspaceSwitcherOpen = false;
    });
  }

  // ***************************************************************************

  static void _openQuickLauncher() {
    final BuildContext context = FlutterArtistCore.context;
    final _FocusableViewRegionState? capturedRegion =
        _RegionDispatcher.currentlyFocusedRegion;

    final List<QuickLauncherItem> items = _buildQuickLauncherItems(
      capturedRegion: capturedRegion,
    );

    _isQuickLauncherOpen = true;
    QuickLauncherDialog.show(
      context: context,
      items: items,
    ).whenComplete(() {
      _isQuickLauncherOpen = false;
    });
  }

  // ***************************************************************************

  static List<QuickLauncherItem> _buildQuickLauncherItems({
    required _FocusableViewRegionState? capturedRegion,
  }) {
    final appCatalog = FlutterArtist.globalsManager.permittedAppCatalog;

    final List<QuickLauncherItem> items = [
      // 1. Launchpad App Grid (F2)
      if (appCatalog != null)
        QuickLauncherItem(
          icon: Icons.apps_rounded,
          label: 'Launchpad',
          tooltip: 'Open Module Launchpad (F2)',
          onSelected: () {
            _openLaunchpad();
          },
        ),

      // 2. Workspace Switcher - Recent & Pinned (F3)
      if (appCatalog != null)
        QuickLauncherItem(
          icon: Icons.history_rounded,
          label: 'Recent & Pinned',
          tooltip: 'Open Workspace Switcher (F3)',
          onSelected: () {
            _openWorkspaceSwitcher();
          },
        ),

      // 3. Keyboard Shortcuts (Always available)
      QuickLauncherItem(
        icon: Icons.keyboard_alt_outlined,
        label: 'Shortcuts',
        tooltip: 'Keyboard Shortcuts',
        onSelected: () {
          if (capturedRegion != null && capturedRegion.mounted) {
            capturedRegion.requestRegionFocus();
          }
          KeyboardShortcutsDialog.show();
        },
      ),
    ];

    // 4. Debug State (Only when focused region is tied to Block, Scalar, Prozess, or Task)
    if (FlutterArtist.canShowDebugState() &&
        (capturedRegion?.canShowDebugState ?? false)) {
      items.add(
        QuickLauncherItem(
          icon: Icons.bug_report_outlined,
          label: 'Debug State',
          tooltip: 'Debug State Inspector',
          onSelected: () {
            if (capturedRegion != null && capturedRegion.mounted) {
              capturedRegion.requestRegionFocus();
              capturedRegion.showDebugState();
            }
          },
        ),
      );
    }

    // 5. App Inspector
    if (FlutterArtist.canShowDebugAppInspector()) {
      items.add(
        QuickLauncherItem(
          icon: FaIconConstants.appIconData,
          label: 'App Inspector',
          tooltip: 'App Inspector',
          onSelected: () {
            FlutterArtist.showDebugAppInspector();
          },
        ),
      );
    }

    // 6. Module Structure Inspector
    if (FlutterArtist.canShowDebugModuleStructureInspector()) {
      items.add(
        QuickLauncherItem(
          icon: FaIconConstants.moduleStructureIconData,
          label: 'Module Structure',
          tooltip: 'Module Structure Inspector',
          onSelected: () {
            FlutterArtist.showDebugModuleStructureInspector();
          },
        ),
      );
    }

    // 7. UI Context Inspector
    if (FlutterArtist.canShowDebugUiContextInspector()) {
      items.add(
        QuickLauncherItem(
          icon: FaIconConstants.uiComponentsIconData,
          label: 'UI Context',
          tooltip: 'UI Context Inspector',
          onSelected: () {
            FlutterArtist.showDebugUiContextInspector();
          },
        ),
      );
    }

    // 8. Theme Inspector
    if (FlutterArtist.canShowDebugThemeInspector()) {
      items.add(
        QuickLauncherItem(
          icon: FaIconConstants.themeIconData,
          label: 'Theme Inspector',
          tooltip: 'Theme Inspector',
          onSelected: () {
            FlutterArtist.showDebugFaThemeInspector();
          },
        ),
      );
    }

    // 9. Network Inspector (keep total items <= 9 so the 3x3 grid stays intact)
    if (items.length < 9 && FlutterArtist.canShowDebugNetworkInspector()) {
      items.add(
        QuickLauncherItem(
          icon: FaIconConstants.debugNetworkInspectorIconData,
          label: 'Network',
          tooltip: 'Network Inspector',
          onSelected: () {
            FlutterArtist.showDebugNetworkInspector();
          },
        ),
      );
    }

    return items;
  }

  // ***************************************************************************

  static void _handlePointerEvent(PointerEvent event) {
    if (event is PointerDownEvent) {
      final _FocusableViewRegionState? activeRegion =
          _RegionDispatcher.currentlyFocusedRegion;
      final FocusNode? primary = FocusManager.instance.primaryFocus;

      if (activeRegion != null) {
        _lastValidRegion = activeRegion;
        _lastLeafFocusNode =
            (primary != null && primary != activeRegion.focusNode)
                ? primary
                : null;
        _lastLeafOrdinalIndex = _resolveOrdinalIndex(
          focusableRegionState: activeRegion,
          targetFocusNode: primary,
        );
        _pointerDownCaptured = true;
      } else {
        _pointerDownCaptured = false;
      }
    } else if (event is PointerUpEvent && _pointerDownCaptured) {
      _pointerDownCaptured = false;
      final _FocusableViewRegionState? region = _lastValidRegion;
      final FocusNode? leaf = _lastLeafFocusNode;
      final int? index = _lastLeafOrdinalIndex;

      _lastValidRegion = null;
      _lastLeafFocusNode = null;
      _lastLeafOrdinalIndex = null;

      if (region == null) return;

      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (FlutterArtist.executor.isBusy ||
            FlutterArtist.executor.executingXModuleId != null) {
          if (_pendingExplicitFocusRegion == null) {
            _pendingRegionAfterExecution = region;
            _pendingLeafNodeAfterExecution = leaf;
            _pendingLeafIndexAfterExecution = index;
          }
          return;
        }

        _tryRestoreFocus(
          candidateRegionState: region,
          candidateLeaf: leaf,
          candidateIndex: index,
        );
      });
    } else if (event is PointerCancelEvent) {
      _pointerDownCaptured = false;
      _lastValidRegion = null;
      _lastLeafFocusNode = null;
      _lastLeafOrdinalIndex = null;
    }
  }

  // ***************************************************************************

  /// Invoked by [_Executor] once all queued execution units have finished,
  /// views have been refreshed, and the blocking overlay has been removed.
  static void onExecutionQueueCompleted() {
    final ActiveFocusRegion? explicitRegion = _pendingExplicitFocusRegion;
    final _FocusableViewRegionState? passiveRegion =
        _pendingRegionAfterExecution;
    final FocusNode? passiveLeaf = _pendingLeafNodeAfterExecution;
    final int? passiveIndex = _pendingLeafIndexAfterExecution;

    _pendingExplicitFocusRegion = null;
    _clearPassiveRestoreTarget();

    if (explicitRegion == null && passiveRegion == null) return;

    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (explicitRegion != null) {
        final _FocusableViewRegionState? targetState =
            _RegionDispatcher.findEligibleRegion(explicitRegion);
        if (targetState != null) {
          targetState.requestRegionFocus();
        }
        return;
      }

      if (passiveRegion != null) {
        _tryRestoreFocus(
          candidateRegionState: passiveRegion,
          candidateLeaf: passiveLeaf,
          candidateIndex: passiveIndex,
        );
      }
    });
  }

  // ***************************************************************************

  static int? _resolveOrdinalIndex({
    required _FocusableViewRegionState focusableRegionState,
    required FocusNode? targetFocusNode,
  }) {
    if (targetFocusNode == null ||
        targetFocusNode == focusableRegionState.focusNode) {
      return null;
    }
    final List<FocusNode> nodes =
        focusableRegionState.getStableDescendantNodes();
    final int idx = nodes.indexOf(targetFocusNode);
    return idx >= 0 ? idx : null;
  }

  // ***************************************************************************

  static void _tryRestoreFocus({
    required _FocusableViewRegionState candidateRegionState,
    required FocusNode? candidateLeaf,
    required int? candidateIndex,
  }) {
    final FocusNode? currentPrimary = FocusManager.instance.primaryFocus;
    if (currentPrimary != null && currentPrimary is! FocusScopeNode) {
      return;
    }

    if (!candidateRegionState.mounted || !candidateRegionState.widget.enabled) {
      return;
    }

    final BuildContext ctx = candidateRegionState.context;

    final ModalRoute<dynamic>? route = ModalRoute.of(ctx);
    if (route != null && !route.isCurrent) {
      return;
    }

    final bool isDrawerOpen = FlutterArtist.backstage.drawer.isOpen ||
        FlutterArtist.backstage.endDrawer.isOpen;
    if (isDrawerOpen &&
        ctx.findAncestorStateOfType<DrawerControllerState>() == null) {
      return;
    }

    // Tier 1: Restore the exact FocusNode if it survived the rebuild and is still enabled.
    if (candidateLeaf != null &&
        candidateLeaf.context != null &&
        candidateLeaf.context!.mounted &&
        candidateLeaf.canRequestFocus) {
      candidateLeaf.requestFocus();
      return;
    }

    // Tier 2: Restore by stable ordinal index with nearest-enabled-neighbor fallback.
    if (candidateIndex != null) {
      candidateRegionState.restoreFocusAtIndex(candidateIndex);
      return;
    }

    // Tier 3: Initial entry fallback (first enabled field or outer region wrapper).
    candidateRegionState.requestRegionFocus();
  }
}
