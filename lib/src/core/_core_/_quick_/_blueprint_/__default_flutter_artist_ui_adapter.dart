part of '../__quick.dart';

/// Default [FlutterArtistUiAdapter] providing FlutterArtist's standard tile
/// blueprints across Quick Launcher, Launchpad, and Workspace Switcher.
class FaDefaultUiAdapter extends FlutterArtistUiAdapter {
  const FaDefaultUiAdapter();

  @override
  FaQuickLauncherUiBlueprint get quickLauncherUiBlueprint =>
      const FaDefaultQuickLauncherUiBlueprint();

  @override
  FaLaunchpadUiBlueprint get launchpadUiBlueprint =>
      const FaDefaultLaunchpadUiBlueprint();

  @override
  FaWorkspaceSwitcherUiBlueprint get workspaceSwitcherUiBlueprint =>
      const FaDefaultWorkspaceSwitcherUiBlueprint();
}
