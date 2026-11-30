import 'package:flutter/material.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';

import '../../../core/_core_/core.dart';
import '../options/_debug_filter_options.dart';
import '_debug_box.dart';
import 'debug_style_utils.dart';
import 'widgets/class_def_viewable_info_widget.dart';

class FilterDebugBox extends BaseDebugBox {
  final FilterModel filterModel;
  final DebugFilterOptions options;

  const FilterDebugBox({
    super.key,
    required this.filterModel,
    required this.options,
  });

  @override
  List<Widget> getChildIconLabelTexts(BuildContext context) {
    FilterModelStructure structure = filterModel.filterModelStructure;
    List<ManagedOptTildeFilterCriterionModel> optCriteria =
        structure.allManagedOptCriteria;
    //
    List<Widget> list1 = [
      if (options.showClassDefinition)
        ClassDefViewableInfoWidget(
          classDefViewable: filterModel,
          labelStyle: DebugStyleUtils.getLabelStyle0(context),
          textStyle: DebugStyleUtils.getTextStyle0(context),
        ),
      if (options.showFilterUiActive)
        IconLabelText(
          label: "Filter UI Active?: ",
          text: "${filterModel.ui.hasVisibleViews()}",
          labelStyle: DebugStyleUtils.getLabelStyle0(context),
          textStyle: DebugStyleUtils.getTextStyle0(context),
        ),
      if (options.showInitiatedAtLeastOnce)
        IconLabelText(
          label: "Initiated At Least Once?: ",
          text: "${filterModel.initiatedAtLeastOnce}",
          labelStyle: DebugStyleUtils.getLabelStyle0(context),
          textStyle: DebugStyleUtils.getTextStyle0(context),
        ),
      // if (options.showFilterEnable)
      //   IconLabelText(
      //     label: "Filter Enable?: ",
      //     text: "${filterModel.isEnabled()}",
      //     labelStyle: labelStyle0,
      //     textStyle: getTextStyle0(context),
      //   ),
      if (options.showFilterDataState)
        IconLabelText(
          label: "Filter State: ",
          text: filterModel.committedDataState.toBriefInfo(),
          labelStyle: DebugStyleUtils.getLabelStyle(context),
          textStyle: DebugStyleUtils.getTextStyle(context),
        ),
      // if (options.showFilterMode)
      //   IconLabelText(
      //     label: "Filter Mode: ",
      //     text: filterModel.filterMode.name.toString(),
      //     labelStyle: getLabelStyle(context),
      //     textStyle: getTextStyle(context),
      //   ),
      if (options.showFilterLoadCount)
        IconLabelText(
          label: "Filter Load Count: ",
          text: filterModel.debug.loadCount.toString(),
          labelStyle: DebugStyleUtils.getLabelStyle(context),
          textStyle: DebugStyleUtils.getTextStyle(context),
        ),
      if (options.showFilterActivityCount)
        IconLabelText(
          label: "Filter Activity Count: ",
          text: filterModel.debug.filterActivityCount.toString(),
          labelStyle: DebugStyleUtils.getLabelStyle(context),
          textStyle: DebugStyleUtils.getTextStyle(context),
        ),
      // if (options.showFilterDirty)
      //   IconLabelText(
      //     label: "Filter Dirty: ",
      //     text: filterModel.isDirty().toString(),
      //     labelStyle: labelStyle0,
      //     textStyle: textStyle0,
      //   ),
    ];

    List<Widget> list2 = [
      if (options.showFilterCriteria && optCriteria.isNotEmpty)
        ...optCriteria.map(
              (optCriterion) =>
              IconLabelText(
                label: "Load Count (${optCriterion.tildeCriterionName}): ",
                text: optCriterion.loadCount.toString(),
                labelStyle: DebugStyleUtils.getLabelStyle0(context),
                textStyle: DebugStyleUtils.getTextStyle0(context),
              ),
        ),
    ];
    return [
      ...list1,
      if (options.showFilterCriteria &&
          optCriteria.isNotEmpty &&
          list1.isNotEmpty)
        Divider(),
      if (options.showFilterCriteria && optCriteria.isNotEmpty) ...list2,
    ];
  }
}
