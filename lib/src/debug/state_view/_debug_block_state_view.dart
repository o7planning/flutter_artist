import 'package:flutter/material.dart';

import '../../core/_core_/core.dart';
import '__debug_base_state_view.dart';
import 'options/_debug_block_options.dart';
import 'options/_debug_filter_options.dart';
import 'options/_debug_form_options.dart';
import 'options/_debug_pagination_options.dart';
import 'widgets/block_debug_box.dart';
import 'widgets/filter_debug_box.dart';
import 'widgets/form_debug_box.dart';
import 'widgets/pagination_debug_box.dart';

class DebugBlockStateView extends DebugBaseStateView {
  final Block block;
  final DebugFilterOptions? debugFilterOptions;
  final DebugBlockOptions? debugBlockOptions;
  final DebugFormOptions? debugFormOptions;
  final DebugPaginationOptions? debugPaginationOptions;

  final bool showTitle;
  final bool vertical;

  const DebugBlockStateView({
    super.key,
    required this.block,
    required this.vertical,
    this.showTitle = true,
    this.debugFilterOptions,
    required this.debugBlockOptions,
    required this.debugFormOptions,
    required this.debugPaginationOptions,
  });

  @override
  Widget build(BuildContext context) {
    return StorageSectionViewBuilder(
      ownerClassInstance: this,
      description: null,
      config: null,
      build: () {
        final List<Widget> boxes = [
          if (debugFilterOptions != null && block.filterModel != null)
            FilterDebugBox(
              filterModel: block.filterModel!,
              options: debugFilterOptions!,
            ),
          if (debugBlockOptions != null)
            BlockDebugBox(
              block: block,
              options: debugBlockOptions!,
            ),
          if (debugFormOptions != null && block.formModel != null)
            FormDebugBox(
              formModel: block.formModel!,
              options: debugFormOptions!,
            ),
          if (debugPaginationOptions != null)
            PaginationDebugBox(
              block: block,
              options: debugPaginationOptions!,
            ),
        ];

        return buildResponsiveStateContainer(
          context: context,
          title: block.name,
          showTitle: showTitle,
          vertical: vertical,
          boxes: boxes,
        );
      },
    );
  }
}
