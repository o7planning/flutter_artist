import 'package:flutter/material.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';

import '../../core/_core_/core.dart';
import '../../core/utils/__utils.dart';

class DebugStateDialog extends StatelessWidget {
  final PrimaryFeatureModel target;
  final bool? vertical;

  const DebugStateDialog({
    super.key,
    required this.target,
    this.vertical,
  });

  static Future<void> show({
    required BuildContext context,
    required PrimaryFeatureModel target,
    bool? vertical,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return DebugStateDialog(
          target: target,
          vertical: vertical,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isCompact = MediaQuery
        .sizeOf(context)
        .width < 680;
    final bool resolvedVertical = vertical ?? isCompact;

    return FaDialog(
      titleText: "${getClassName(target)} (${target.name})",
      preferredContentWidth: target is Scalar ? 520 : 760,
      preferredContentHeight: target is Scalar ? 320 : 460,
      contentPadding: const EdgeInsets.all(12),
      content: target.buildDebugStateView(
        vertical: resolvedVertical,
        showTitle: false,
      ),
    );
  }
}
