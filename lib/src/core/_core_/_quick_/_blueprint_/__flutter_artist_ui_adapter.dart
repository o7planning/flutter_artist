part of '../__quick.dart';

/// Top-level UI customization adapter for FlutterArtist.
///
/// Provide custom [FaQuickLauncherUiBlueprint], [FaLaunchpadUiBlueprint], or
/// [FaWorkspaceSwitcherUiBlueprint] implementations to override specific UI
/// tiles. Returning `null` from any builder falls back to FlutterArtist's
/// default tile implementation.
abstract class FlutterArtistUiAdapter {
  const FlutterArtistUiAdapter();

  /// Blueprint for customizing Quick Launcher (F1) tiles.
  FaQuickLauncherUiBlueprint? get quickLauncherUiBlueprint => null;

  /// Blueprint for customizing Launchpad (F2) tiles.
  FaLaunchpadUiBlueprint? get launchpadUiBlueprint => null;

  /// Blueprint for customizing Workspace Switcher (F3) tiles.
  FaWorkspaceSwitcherUiBlueprint? get workspaceSwitcherUiBlueprint => null;
}
