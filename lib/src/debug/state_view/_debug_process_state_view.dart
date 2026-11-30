import 'package:flutter/material.dart' hide Flow;

import '../../../flutter_artist.dart';
import '__debug_base_state_view.dart';
import 'widgets/form_debug_box.dart';
import 'widgets/process_debug_box.dart';
import 'widgets/stage_debug_box.dart';

import 'package:flutter/material.dart' hide Flow;

class DebugProzessStateView extends DebugBaseStateView {
  final Prozess prozess;
  final DebugProzessOptions? debugProzessOptions;
  final DebugStageOptions? debugStageOptions;
  final DebugFormOptions? debugFormOptions;

  final bool showTitle;
  final bool vertical;

  const DebugProzessStateView({
    super.key,
    required this.prozess,
    required this.vertical,
    this.showTitle = true,
    required this.debugProzessOptions,
    required this.debugStageOptions,
    required this.debugFormOptions,
  });

  @override
  Widget build(BuildContext context) {
    return StorageSectionViewBuilder(
      ownerClassInstance: this,
      description: null,
      config: null,
      build: () {
        final Stage? viewingStage = prozess.viewingStage;
        final List<Widget> boxes = [
          if (debugProzessOptions != null)
            ProzessDebugBox(
              prozess: prozess,
              options: debugProzessOptions!,
            ),
          if (debugStageOptions != null && viewingStage != null)
            StageDebugBox(
              stage: viewingStage,
              options: debugStageOptions!,
            ),
          if (debugFormOptions != null &&
              viewingStage != null &&
              viewingStage.formModel != null)
            FormDebugBox(
              formModel: viewingStage.formModel!,
              options: debugFormOptions!,
            ),
        ];

        return buildResponsiveStateContainer(
          context: context,
          title: prozess.name,
          showTitle: showTitle,
          vertical: vertical,
          boxes: boxes,
        );
      },
    );
  }
}
