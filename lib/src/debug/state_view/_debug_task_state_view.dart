import 'package:flutter/material.dart';

import '../../core/_core_/core.dart';
import '__debug_base_state_view.dart';
import 'options/_debug_form_options.dart';
import 'options/_debug_task_options.dart';
import 'widgets/form_debug_box.dart';
import 'widgets/task_debug_box.dart';

class DebugTaskStateView extends DebugBaseStateView {
  final Task task;
  final DebugTaskOptions? debugTaskOptions;
  final DebugFormOptions? debugFormOptions;

  final bool showTitle;
  final bool vertical;

  const DebugTaskStateView({
    super.key,
    required this.task,
    required this.vertical,
    this.showTitle = true,
    required this.debugTaskOptions,
    this.debugFormOptions,
  });

  @override
  Widget build(BuildContext context) {
    return StorageSectionViewBuilder(
      ownerClassInstance: this,
      description: null,
      config: null,
      build: () {
        final List<Widget> boxes = [
          if (debugTaskOptions != null)
            TaskDebugBox(
              task: task,
              options: debugTaskOptions!,
            ),
          if (debugFormOptions != null && task.formModel != null)
            FormDebugBox(
              formModel: task.formModel!,
              options: debugFormOptions!,
            ),
        ];

        return buildResponsiveStateContainer(
          context: context,
          title: task.name,
          showTitle: showTitle,
          vertical: vertical,
          boxes: boxes,
        );
      },
    );
  }
}
