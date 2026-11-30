import 'package:flutter/material.dart';
import 'package:flutter_advanced_switch/flutter_advanced_switch.dart';
import 'package:flutter_artist_core/flutter_artist_core.dart';

import '../../core/icon/icon_constants.dart';
import '../../core/widgets/__widgets.dart';

/// Unified detail viewer for both error and warning log entries, including
/// summary message, detail list (`Details`), and optional `Stack Trace`.
class LogEntryInfoView extends StatefulWidget {
  final String message;
  final List<String>? details;
  final StackTrace? stackTrace;
  final IconData headerIcon;
  final Color headerIconColor;
  final Color switchActiveColor;

  const LogEntryInfoView({
    required this.message,
    this.details,
    this.stackTrace,
    required this.headerIcon,
    required this.headerIconColor,
    this.switchActiveColor = Colors.indigo,
    super.key,
  });

  factory LogEntryInfoView.fromError(ErrorInfo errorInfo) {
    return LogEntryInfoView(
      message: errorInfo.errorMessage,
      details: errorInfo.errorDetails,
      stackTrace: errorInfo.stackTrace,
      headerIcon: FaIconConstants.dataStateErrorIconData,
      headerIconColor: Colors.red,
      switchActiveColor: Colors.indigo,
    );
  }

  factory LogEntryInfoView.fromWarning(WarningInfo warningInfo) {
    return LogEntryInfoView(
      message: warningInfo.warningMessage,
      details: warningInfo.warningDetails,
      stackTrace: warningInfo.stackTrace,
      headerIcon: FaIconConstants.dataStateWarningIconData,
      headerIconColor: Colors.deepOrange,
      switchActiveColor: Colors.deepOrange,
    );
  }

  @override
  State<LogEntryInfoView> createState() => _LogEntryInfoViewState();
}

class _LogEntryInfoViewState extends State<LogEntryInfoView> {
  bool _showDetailsTab = true;

  @override
  Widget build(BuildContext context) {
    final bool hasDetails =
        widget.details != null && widget.details!.isNotEmpty;
    final bool hasStackTrace = widget.stackTrace != null;

    final bool effectiveShowDetails = hasDetails && hasStackTrace
        ? _showDetailsTab
        : hasDetails
            ? true
            : false;

    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          dense: true,
          visualDensity: const VisualDensity(
            vertical: -3,
            horizontal: -3,
          ),
          contentPadding: EdgeInsets.zero,
          horizontalTitleGap: 5,
          minVerticalPadding: 5,
          minLeadingWidth: 24,
          minTileHeight: 0,
          titleAlignment: ListTileTitleAlignment.top,
          leading: Icon(
            widget.headerIcon,
            size: 18,
            color: widget.headerIconColor,
          ),
          title: Text(
            widget.message,
            maxLines: 3,
            style: const TextStyle(
              fontSize: 13,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (hasDetails || hasStackTrace)
          Expanded(
            child: Stack(
              children: [
                if (effectiveShowDetails)
                  CustomAppContainer(
                    width: double.maxFinite,
                    height: double.maxFinite,
                    child: ListView(
                      children: widget.details!
                          .map((detail) => _buildDetailItem(detail))
                          .toList(),
                    ),
                  ),
                if (!effectiveShowDetails && hasStackTrace)
                  CustomAppContainer(
                    width: double.maxFinite,
                    height: double.maxFinite,
                    child: SingleChildScrollView(
                      child: Text(
                        widget.stackTrace.toString(),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                if (hasDetails && hasStackTrace)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: AdvancedSwitch(
                      initialValue: _showDetailsTab,
                      activeColor: widget.switchActiveColor,
                      inactiveColor: Colors.grey,
                      activeChild: const Text('Details'),
                      inactiveChild: const Text('Stack Trace'),
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      width: 130.0,
                      height: 20.0,
                      enabled: true,
                      onChanged: (dynamic checked) {
                        setState(() {
                          _showDetailsTab = checked ?? false;
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDetailItem(String detail) {
    return Material(
      child: ListTile(
        dense: true,
        visualDensity: const VisualDensity(
          vertical: -3,
          horizontal: -3,
        ),
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: 5,
        minVerticalPadding: 5,
        minLeadingWidth: 28,
        minTileHeight: 0,
        leading: const Padding(
          padding: EdgeInsets.only(left: 10),
          child: Icon(
            FaIconConstants.listItemBulletIconData,
            color: Colors.black,
            size: 16,
          ),
        ),
        title: Text(
          detail,
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
  }
}
