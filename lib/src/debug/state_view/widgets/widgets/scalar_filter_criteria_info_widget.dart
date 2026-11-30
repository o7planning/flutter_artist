import 'package:flutter/material.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';
import 'package:flutter_artist_styles/flutter_artist_styles.dart';

import '../../../../core/_core_/_enums_/_enums.dart';
import '../../../../core/_core_/core.dart';
import '_base_info_widget.dart';

class ScalarFilterCriteriaInfoWidget extends BaseInfoWidget {
  final Scalar scalar;

  const ScalarFilterCriteriaInfoWidget({
    super.key,
    required this.scalar,
    required super.labelStyle,
    required super.textStyle,
  });

  bool _isLatest(
    FilterCriteria? filterModelCriteria,
    FilterCriteria? scalarCriteria,
  ) {
    return filterModelCriteria == scalarCriteria;
  }

  String _formatCriteriaStatus(
    FilterCriteria? filterModelCriteria,
    FilterCriteria? scalarCriteria,
  ) {
    final bool isLatest = _isLatest(filterModelCriteria, scalarCriteria);
    if (scalarCriteria == null) {
      return isLatest ? "null (Latest)" : "null (Outdated)";
    }
    return isLatest ? "[Not Null] (Latest)" : "[Not Null] (Outdated)";
  }

  @override
  Widget build(BuildContext context) {
    final FilterModel filterModel = scalar.registeredOrDefaultFilterModel;
    final FilterCriteria? filterModelFilterCriteria =
        filterModel.committedFilterCriteria;
    final FilterCriteria? scalarFilterCriteria = scalar.filterCriteria;
    final bool isLatest =
        _isLatest(filterModelFilterCriteria, scalarFilterCriteria);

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
              scalarFilterCriteria,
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
            iconColor: scalarFilterCriteria == null ? statusColor : statusColor,
            onPressed: scalarFilterCriteria == null
                ? null
                : () {
                    scalar.showDebugFilterCriteriaInspector();
                  },
          ),
        ),
      ],
    );
  }

  @override
  String? getButtonTooltip() {
    final FilterModel filterModel = scalar.registeredOrDefaultFilterModel;
    final FilterCriteria? filterModelFilterCriteria =
        filterModel.committedFilterCriteria;
    final FilterCriteria? scalarFilterCriteria = scalar.filterCriteria;

    if (_isLatest(filterModelFilterCriteria, scalarFilterCriteria)) {
      return "The scalar is using the latest filtering criteria.";
    }
    return "Warning: The scalar is out of sync with the latest FilterModel criteria.";
  }

  @override
  ButtonFunction? getButtonFunction() {
    final FilterCriteria? scalarFilterCriteria = scalar.filterCriteria;
    if (scalarFilterCriteria == null) {
      return null;
    }
    return ButtonFunction(
      btnType: _isLatest(
        scalar.registeredOrDefaultFilterModel.committedFilterCriteria,
        scalarFilterCriteria,
      )
          ? DebugBtnType.success
          : DebugBtnType.error,
      onPressed: (BuildContext context) {
        scalar.showDebugFilterCriteriaInspector();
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
      scalar.registeredOrDefaultFilterModel.committedFilterCriteria,
      scalar.filterCriteria,
    );
  }
}
