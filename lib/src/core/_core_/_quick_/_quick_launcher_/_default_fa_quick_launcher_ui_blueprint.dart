part of '../__quick.dart';


/// Built-in default [FaQuickLauncherUiBlueprint] used by FlutterArtist when no
/// custom Quick Launcher tile override is provided.
class FaDefaultQuickLauncherUiBlueprint extends FaQuickLauncherUiBlueprint {
  const FaDefaultQuickLauncherUiBlueprint();

  @override
  Widget buildCommonTile(BuildContext context, {
    required int index,
    required QuickLauncherItem item,
    required double width,
    required double height,
    required bool isCompact,
    required bool isHighlighted,
    required VoidCallback onHover,
    required VoidCallback onTap,
  }) {
    return _QuickLauncherTile(
      index: index,
      item: item,
      width: width,
      height: height,
      isCompact: isCompact,
      isHighlighted: isHighlighted,
      onHover: onHover,
      onTap: onTap,
    );
  }
}