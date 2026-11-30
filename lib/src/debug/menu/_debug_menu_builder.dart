import 'package:flutter/material.dart';
import 'package:flutter_artist_styles_inspector/flutter_artist_styles_inspector.dart';

import '../../core/_core_/core.dart';
import '../../core/icon/icon_constants.dart';

class DebugMenuBuilder {
  final double menuItemIconSize;
  final Color? menuItemIconColor;

  DebugMenuBuilder.build({
    this.menuItemIconSize = 18,
    this.menuItemIconColor,
  });

  Future<void> show({
    required BuildContext context,
    RelativeRect? position,
    PopupMenuPositionBuilder? positionBuilder,
  }) async {
    final bool showLogViewer = FlutterArtist.canShowDebugLogViewer();
    final bool showAppInspector = FlutterArtist.canShowDebugAppInspector();
    final bool showModuleInspector =
        FlutterArtist.canShowDebugModuleStructureInspector();
    final bool showUiContextInspector =
        FlutterArtist.canShowDebugUiContextInspector();
    final bool showThemeInspector = FlutterArtist.canShowDebugThemeInspector();
    final bool showFaColorsInspector =
        FlutterArtist.canShowDebugFaColorsInspector();
    final bool showFlowInspector = FlutterArtist.canShowDebugFlowInspector();
    final bool showNetworkInspector =
        FlutterArtist.canShowDebugNetworkInspector();

    final bool hasInspectorSection = showAppInspector ||
        showModuleInspector ||
        showUiContextInspector ||
        showThemeInspector ||
        showFaColorsInspector;

    await showMenu(
      context: context,
      position: position,
      positionBuilder: positionBuilder,
      items: <PopupMenuEntry>[
        if (showLogViewer)
          _buildPopupMenuItem(
            iconData: FaIconConstants.errorIconData,
            iconColor: Theme.of(context).colorScheme.error,
            title: 'Log Viewer',
            trainingTooltip: null,
            onTap: () {
              _showDebugLogViewer(context);
            },
          ),
        if (showLogViewer && hasInspectorSection) _divider(),
        if (showAppInspector)
          _buildPopupMenuItem(
            iconData: FaIconConstants.appIconData,
            title: 'App Inspector',
            trainingTooltip: null,
            onTap: () {
              _showDebugAppInspector(context);
            },
          ),
        if (showModuleInspector)
          _buildPopupMenuItem(
            iconData: FaIconConstants.moduleStructureIconData,
            title: 'Module Structure Inspector',
            trainingTooltip: null,
            onTap: () {
              _showDebugModuleStructureInspector(context);
            },
          ),
        if (showUiContextInspector)
          _buildPopupMenuItem(
            iconData: FaIconConstants.uiComponentsIconData,
            title: 'UI Context Inspector',
            trainingTooltip: null,
            onTap: () {
              _showDebugUiContextInspector(context);
            },
          ),
        if (showThemeInspector)
          _buildPopupMenuItem(
            iconData: FaIconConstants.themeIconData,
            title: 'Theme Inspector',
            trainingTooltip: null,
            onTap: () {
              _showDebugThemeInspector(context);
            },
          ),
        if (showFaColorsInspector)
          _buildPopupMenuItem(
            iconData: FaIconConstants.themeIconData,
            title: 'FaColors Inspector',
            trainingTooltip: "FaColors Code Generator",
            onTap: () {
              _showDebugFaColorsInspector(context);
            },
            trainingIconData: FaIconConstants.faColorGeneratorIconData,
            trainingCallback: () {
              _showFaColorCodeGenerator(context);
            },
          ),
        if (hasInspectorSection && showFlowInspector) _divider(),
        if (showFlowInspector)
          _buildPopupMenuItem(
            iconData: FaIconConstants.flowLogIconData,
            title: 'Code Flow Inspector',
            trainingTooltip: "Clear Data",
            onTap: () {
              _showDebugFlowInspector(context);
            },
            trainingIconData: FaIconConstants.clearCodeFlowIconData,
            trainingCallback: () {
              _clearCodeFlowLogger(context);
            },
          ),
        if ((hasInspectorSection || showFlowInspector) && showNetworkInspector)
          _divider(),
        if (showNetworkInspector)
          _buildPopupMenuItem(
            iconData: FaIconConstants.debugNetworkInspectorIconData,
            title: 'Network Inspector',
            trainingTooltip: null,
            onTap: () {
              _showDebugNetworkInspector(context);
            },
          ),
      ],
    );
  }

  PopupMenuItem _buildPopupMenuItem({
    required IconData iconData,
    Color? iconColor,
    required String title,
    required Function() onTap,
    required String? trainingTooltip,
    IconData? trainingIconData,
    Color? trainingIconColor,
    VoidCallback? trainingCallback,
  }) {
    return PopupMenuItem(
      padding: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        leading: Icon(
          iconData,
          size: menuItemIconSize,
          color: iconColor ?? menuItemIconColor,
        ),
        trailing: trainingIconData == null
            ? null
            : IconButton(
                icon: Icon(
                  trainingIconData,
                  size: menuItemIconSize,
                  color: trainingIconColor,
                ),
                tooltip: trainingTooltip,
                onPressed: trainingCallback,
              ),
        title: SizedBox(
          width: 180,
          child: Text(
            title,
            maxLines: 1,
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  PopupMenuItem _divider() {
    return const PopupMenuItem(
      height: 4,
      child: Divider(height: 2),
    );
  }

  Future<void> _showDebugUiContextInspector(BuildContext context) async {
    Navigator.pop(context, null);
    await FlutterArtist.showDebugUiContextInspector();
  }

  Future<void> _showDebugNetworkInspector(BuildContext context) async {
    Navigator.pop(context, null);
    await FlutterArtist.showDebugNetworkInspector();
  }

  Future<void> _showDebugAppInspector(BuildContext context) async {
    Navigator.pop(context, null);
    await FlutterArtist.showDebugAppInspector();
  }

  Future<void> _showDebugThemeInspector(BuildContext context) async {
    Navigator.pop(context, null);
    await FlutterArtist.showDebugFaThemeInspector();
  }

  Future<void> _showDebugFaColorsInspector(BuildContext context) async {
    Navigator.pop(context, null);
    await FlutterArtist.showDebugFaColorsInspector();
  }

  void _showFaColorCodeGenerator(BuildContext context) {
    Navigator.pop(context, null);
    FaColorsGeneratorDialog.show(context);
  }

  void _clearCodeFlowLogger(BuildContext context) {
    Navigator.pop(context, null);
    FlutterArtist.codeFlowLogger.clear();
  }

  Future<void> _showDebugFlowInspector(BuildContext context) async {
    Navigator.pop(context, null);
    await FlutterArtist.showDebugFlowInspector();
  }

  Future<void> _showDebugModuleStructureInspector(BuildContext context) async {
    Navigator.pop(context, null);
    await FlutterArtist.showDebugModuleStructureInspector();
  }

  Future<void> _showDebugLogViewer(BuildContext context) async {
    Navigator.pop(context, null);
    await FlutterArtist.showDebugLogViewer();
  }
}
