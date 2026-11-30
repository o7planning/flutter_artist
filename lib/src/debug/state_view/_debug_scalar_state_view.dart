import 'package:flutter/material.dart';

import '../../core/_core_/core.dart';
import '__debug_base_state_view.dart';
import 'options/_debug_filter_options.dart';
import 'options/_debug_scalar_options.dart';
import 'widgets/filter_debug_box.dart';
import 'widgets/scalar_debug_box.dart';

class DebugScalarStateView extends DebugBaseStateView {
  final Scalar scalar;
  final DebugFilterOptions? debugFilterOptions;
  final DebugScalarOptions? debugScalarOptions;

  final bool showTitle;
  final bool vertical;

  const DebugScalarStateView({
    super.key,
    required this.scalar,
    required this.vertical,
    this.showTitle = true,
    this.debugFilterOptions,
    required this.debugScalarOptions,
  });

  @override
  Widget build(BuildContext context) {
    return StorageSectionViewBuilder(
      ownerClassInstance: this,
      description: null,
      config: null,
      build: () {
        final List<Widget> boxes = [
          if (debugFilterOptions != null && scalar.filterModel != null)
            FilterDebugBox(
              filterModel: scalar.filterModel!,
              options: debugFilterOptions!,
            ),
          if (debugScalarOptions != null)
            ScalarDebugBox(
              scalar: scalar,
              options: debugScalarOptions!,
            ),
        ];

        return buildResponsiveStateContainer(
          context: context,
          title: scalar.name,
          showTitle: showTitle,
          vertical: vertical,
          boxes: boxes,
        );
      },
    );
  }
}
