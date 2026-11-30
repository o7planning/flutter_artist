import 'package:flutter/material.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';
import 'package:flutter_artist_styles/flutter_artist_styles.dart';

import '../../../../core/_core_/_enums_/_enums.dart';
import '../../../../core/_core_/core.dart';
import '_base_info_widget.dart';

class BlockFilterCriteriaInfoWidget extends BaseInfoWidget {
  final Block block;

  const BlockFilterCriteriaInfoWidget({
    super.key,
    required this.block,
    required super.labelStyle,
    required super.textStyle,
  });

  bool _isLatest(
    FilterCriteria? filterModelCriteria,
    FilterCriteria? blockCriteria,
  ) {
    return filterModelCriteria == blockCriteria;
  }

  String _formatCriteriaStatus(
    FilterCriteria? filterModelCriteria,
    FilterCriteria? blockCriteria,
  ) {
    final bool isLatest = _isLatest(filterModelCriteria, blockCriteria);
    if (blockCriteria == null) {
      return isLatest ? "null (Latest)" : "null (Outdated)";
    }
    return isLatest ? "[Not Null] (Latest)" : "[Not Null] (Outdated)";
  }

  @override
  Widget build(BuildContext context) {
    final FilterModel filterModel = block.registeredOrDefaultFilterModel;
    final FilterCriteria? filterModelFilterCriteria =
        filterModel.committedFilterCriteria;
    final FilterCriteria? blockFilterCriteria = block.filterCriteria;
    final bool isLatest =
        _isLatest(filterModelFilterCriteria, blockFilterCriteria);

    final Color statusColor = isLatest
        ? context.faColors.action.ink.success
        : context.faColors.action.ink.error;

    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: IconLabelText(
            label: "Filter Criteria: ",
            text: _formatCriteriaStatus(
              filterModelFilterCriteria,
              blockFilterCriteria,
            ),
            labelStyle: labelStyle,
            textStyle: textStyle.copyWith(color: statusColor),
          ),
        ),
        Tooltip(
          message: getButtonTooltip() ?? "",
          child: SimpleSmallIconButton(
            iconData: Icons.view_agenda,
            iconSize: 14,
            iconColor: blockFilterCriteria == null ? statusColor : statusColor,
            onPressed: blockFilterCriteria == null
                ? null
                : () {
                    block.showDebugFilterCriteriaInspector();
                  },
          ),
        ),
      ],
    );
  }

  @override
  String? getButtonTooltip() {
    final FilterModel filterModel = block.registeredOrDefaultFilterModel;
    final FilterCriteria? filterModelFilterCriteria =
        filterModel.committedFilterCriteria;
    final FilterCriteria? blockFilterCriteria = block.filterCriteria;

    if (_isLatest(filterModelFilterCriteria, blockFilterCriteria)) {
      return "The block is using the latest filtering criteria.";
    }
    return "Warning: The block is out of sync with the latest FilterModel criteria.";
  }

  @override
  ButtonFunction? getButtonFunction() {
    final FilterCriteria? blockFilterCriteria = block.filterCriteria;
    if (blockFilterCriteria == null) {
      return null;
    }
    return ButtonFunction(
      btnType: _isLatest(
        block.registeredOrDefaultFilterModel.committedFilterCriteria,
        blockFilterCriteria,
      )
          ? DebugBtnType.success
          : DebugBtnType.error,
      onPressed: (BuildContext context) {
        block.showDebugFilterCriteriaInspector();
      },
    );
  }

  @override
  String getLabel() {
    return "Filter Criteria: ";
  }

  @override
  String? getLeftTooltip() {
    return null;
  }

  @override
  String getText() {
    return _formatCriteriaStatus(
      block.registeredOrDefaultFilterModel.committedFilterCriteria,
      block.filterCriteria,
    );
  }
}
