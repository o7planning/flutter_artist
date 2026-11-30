import 'package:flutter/material.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';
import 'package:flutter_artist_core/flutter_artist_core.dart';

import '../section/_log_entry_info_view.dart';

class ErrorViewerDialog extends StatelessWidget {
  final String title;
  final ErrorInfo errorInfo;

  const ErrorViewerDialog({
    required this.title,
    required this.errorInfo,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    FaDialog alert = FaDialog(
      titleText: title,
      contentPadding: EdgeInsets.all(8),
      preferredContentWidth: 620,
      preferredContentHeight: 360,
      content: LogEntryInfoView.fromError(errorInfo),
    );
    return alert;
  }

  static Future<void> show({
    required BuildContext context,
    String title = "Error Viewer",
    required ErrorInfo errorInfo,
  }) async {
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return ErrorViewerDialog(
          title: title,
          errorInfo: errorInfo,
        );
      },
    );
  }
}
