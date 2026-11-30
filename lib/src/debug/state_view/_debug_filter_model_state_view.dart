import 'package:flutter/material.dart';

import '../../core/_core_/core.dart';
import '__debug_base_state_view.dart';
import 'options/_debug_filter_options.dart';
import 'widgets/filter_debug_box.dart';
import 'widgets/filter_model_debug_box.dart';

/// State inspector view for a [FilterModel], displaying its own filter state
/// alongside all dependent [Block] and [Scalar] targets and their criteria sync status.
class DebugFilterModelStateView extends DebugBaseStateView {
  final FilterModel filterModel;
  final DebugFilterOptions? debugFilterOptions;
  final bool showTargets;
  final bool showTitle;
  final bool vertical;

  const DebugFilterModelStateView({
    super.key,
    required this.filterModel,
    required this.vertical,
    this.showTitle = true,
    this.showTargets = true,
    required this.debugFilterOptions,
  });

  @override
  Widget build(BuildContext context) {
    return StorageSectionViewBuilder(
      ownerClassInstance: this,
      description: null,
      config: null,
      build: () {
        final List<Widget> boxes = [
          if (debugFilterOptions != null)
            FilterDebugBox(
              filterModel: filterModel,
              options: debugFilterOptions!,
            ),
          if (showTargets)
            FilterModelDebugBox(
              filterModel: filterModel,
            ),
        ];

        return buildResponsiveStateContainer(
          context: context,
          title: filterModel.name,
          showTitle: showTitle,
          vertical: vertical,
          minBoxWidth: 220,
          boxes: boxes,
        );
      },
    );
  }
}
