import 'package:flutter/material.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';
import 'package:flutter_artist_styles/flutter_artist_styles.dart';

import '../../../core/_core_/core.dart';
import '../../dialog/_debug_state_dialog.dart';
import '_debug_box.dart';
import 'debug_style_utils.dart';

/// Displays all [Block] and [Scalar] instances bound to [filterModel]
/// and indicates whether each target's last applied [FilterCriteria]
/// matches [FilterModel.committedFilterCriteria].
class FilterModelDebugBox extends BaseDebugBox {
  final FilterModel filterModel;

  const FilterModelDebugBox({
    super.key,
    required this.filterModel,
  });

  @override
  List<Widget> getChildIconLabelTexts(BuildContext context) {
    // Adjust getter names if your FilterModel exposes registered targets differently.
    final List<Block> blocks = filterModel.blocks;
    final List<Scalar> scalars = filterModel.scalars;
    final FilterCriteria? latestCriteria = filterModel.committedFilterCriteria;

    final int totalTargets = blocks.length + scalars.length;

    return [
      IconLabelText(
        label: "Bound Targets: ",
        text:
        "$totalTargets (${blocks.length} Block, ${scalars.length} Scalar)",
        labelStyle: DebugStyleUtils.getLabelStyle0(context),
        textStyle: DebugStyleUtils.getTextStyle0(context),
      ),
      if (totalTargets > 0) const Divider(height: 6),
      ...blocks.map(
            (block) =>
            _FilterTargetSyncRow(
              target: block,
              targetKind: "Block",
              targetName: block.name,
              appliedCriteria: block.filterCriteria,
              latestCriteria: latestCriteria,
              onInspectCriteria: block.filterCriteria == null
                  ? null
                  : () => block.showDebugFilterCriteriaInspector(),
            ),
      ),
      ...scalars.map(
            (scalar) =>
            _FilterTargetSyncRow(
              target: scalar,
              targetKind: "Scalar",
              targetName: scalar.name,
              appliedCriteria: scalar.filterCriteria,
              latestCriteria: latestCriteria,
              onInspectCriteria: scalar.filterCriteria == null
                  ? null
                  : () => scalar.showDebugFilterCriteriaInspector(),
            ),
      ),
    ];
  }
}

class _FilterTargetSyncRow extends StatelessWidget {
  final PrimaryFeatureModel target;
  final String targetKind;
  final String targetName;
  final FilterCriteria? appliedCriteria;
  final FilterCriteria? latestCriteria;
  final VoidCallback? onInspectCriteria;

  const _FilterTargetSyncRow({
    required this.target,
    required this.targetKind,
    required this.targetName,
    required this.appliedCriteria,
    required this.latestCriteria,
    required this.onInspectCriteria,
  });

  @override
  Widget build(BuildContext context) {
    final bool isSynced = appliedCriteria == latestCriteria;
    final String statusText = appliedCriteria == null
        ? (latestCriteria == null ? "null (Latest)" : "null (Outdated)")
        : (isSynced ? "Latest" : "Outdated");

    final Color statusColor = isSynced
        ? context.faColors.action.ink.success
        : context.faColors.action.ink.error;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Tooltip(
            message: isSynced
                ? "Using the latest committed FilterCriteria."
                : "Out of sync with FilterModel.committedFilterCriteria.",
            child: IconLabelText(
              label: "$targetName ($targetKind): ",
              text: statusText,
              labelStyle: DebugStyleUtils.getLabelStyle(context),
              textStyle: DebugStyleUtils.getTextStyle(context).copyWith(
                color: statusColor,
              ),
            ),
          ),
        ),
        if (onInspectCriteria != null)
          Tooltip(
            message: "Inspect Applied FilterCriteria",
            child: SimpleSmallIconButton(
              iconData: Icons.view_agenda,
              iconSize: 14,
              iconColor: statusColor,
              onPressed: onInspectCriteria,
            ),
          ),
        const SizedBox(width: 4),
        Tooltip(
          message: "Open $targetKind State Inspector",
          child: SimpleSmallIconButton(
            iconData: Icons.open_in_new,
            iconSize: 14,
            iconColor: Theme
                .of(context)
                .colorScheme
                .primary,
            onPressed: () {
              DebugStateDialog.show(
                context: context,
                target: target,
              );
            },
          ),
        ),
      ],
    );
  }
}
