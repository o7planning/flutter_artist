import 'package:flutter/material.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';
import 'package:flutter_artist_core/flutter_artist_core.dart';
import 'package:flutter_artist_styles/flutter_artist_styles.dart';
import 'package:flutter_breadcrumb/flutter_breadcrumb.dart';
import 'package:tabbed_view/tabbed_view.dart';

import '../../core/_core_/core.dart';
import '../../core/icon/icon_constants.dart';
import '../../core/utils/__utils.dart';

import '../../core/widgets/__widgets.dart';
import '../app/_block_or_scalar.dart';
import '../filter_criteria/_filter_condition_groups_view.dart';
import '../filter_criteria/_filter_criteria_structure_criteria_base_view.dart';
import '../filter_criteria/_filter_criteria_structure_tildes_view.dart';
import '../utils/_tab_theme_utils.dart';
import '../widgets/_html_info_view.dart';
import '../widgets/_json_view.dart';
import 'widgets/_block_or_scalar_criteria_view.dart';

/// Represents the 4 progressive JSON transformation stages inside the unified
/// JSON tab of [DebugFilterModelView].
enum _FilterJsonStage {
  tildeBased(
    stepNumber: 1,
    shortLabel: 'Tilde-Based',
    fullTitle: 'Tilde-Based JSON',
  ),
  criteriaBased(
    stepNumber: 2,
    shortLabel: 'Criteria-Based',
    fullTitle: 'Criteria-Based JSON',
  ),
  fieldBased(
    stepNumber: 3,
    shortLabel: 'Field-Based',
    fullTitle: 'Field-Based JSON (Unpruned)',
  ),
  normalizedFieldBased(
    stepNumber: 4,
    shortLabel: 'Normalized',
    fullTitle: 'Normalized Field-Based JSON (Server-Ready)',
  );

  final int stepNumber;
  final String shortLabel;
  final String fullTitle;

  const _FilterJsonStage({
    required this.stepNumber,
    required this.shortLabel,
    required this.fullTitle,
  });
}

class DebugFilterModelView extends StatefulWidget {
  final FilterModel filterModel;
  final Function() onPressedShelfStructure;
  final Function() onPressedFilterCriteria;

  const DebugFilterModelView({
    required this.filterModel,
    required this.onPressedShelfStructure,
    required this.onPressedFilterCriteria,
    super.key,
  });

  @override
  State<DebugFilterModelView> createState() => _DebugFilterModelViewState();
}

class _DebugFilterModelViewState extends State<DebugFilterModelView> {
  static const double iconSize = 18;
  static const double fontSize = 13;

  _FilterJsonStage _selectedJsonStage = _FilterJsonStage.normalizedFieldBased;
  bool _showNormalizationTraces = false;

  final ScrollController _tracesScrollController = ScrollController();
  TabbedViewController? _controller;

  @override
  void dispose() {
    _tracesScrollController.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildFilterModelBar(context),
        const SizedBox(height: 5),
        Expanded(
          child: _buildTabContainer(),
        ),
      ],
    );
  }

  Widget _buildTabContainer() {
    final FilterModelStructure filterModelStructure =
        widget.filterModel.filterModelStructure;

    final Map<String, dynamic> initial1Value =
        filterModelStructure.debugInitialCriteriaValues;
    final Map<String, dynamic> currentValue =
        filterModelStructure.debugCurrentCriteriaValues;

    final String initial1Json = FaMapUtils.toJson(map: initial1Value);
    final String currentJson = FaMapUtils.toJson(map: currentValue);

    final ConditionGroupModelImpl rootFilterCriteriaGroupModel =
        filterModelStructure.rootConditionGroupModel;

    final String conditionJsonX =
        rootFilterCriteriaGroupModel.toFilterCriteriaGroupXVal().toJson();

    final FilterConditionGroupVal conditionGroupVal =
        rootFilterCriteriaGroupModel.toFilterCriteriaGroupVal();

    final String conditionJsonBase = conditionGroupVal.toCriterionBasedJson();

    final String conditionJsonField =
        conditionGroupVal.toFieldBasedJson(throwIfError: false);

    final FilterFieldNormalizationResult normalizedResult =
        conditionGroupVal.toNormalizedFieldBasedResult(throwIfError: false);

    final List<TabData> tabs = [
      TabData(
        id: "Criteria",
        text: ' Criteria',
        closable: false,
        leading: (context, status) => Icon(
          Icons.shopping_bag_outlined,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: iconSize,
        ),
        view: _buildTabFilterModelStructureBase(),
      ),
      TabData(
        id: "Tildes",
        text: ' Tildes',
        closable: false,
        leading: (context, status) => Icon(
          Icons.shopping_bag_outlined,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: iconSize,
        ),
        view: _buildTabFilterCriteriaStructure(),
      ),
      TabData(
        id: "Conditions",
        text: ' Conditions',
        closable: false,
        leading: (context, status) => Icon(
          FaIconConstants.conditionGroupIconData,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: iconSize,
        ),
        view: _buildTabFilterModelStructureGroupsView(),
      ),
      TabData(
        id: "Initial",
        text: ' Initial',
        closable: false,
        leading: (context, status) => Icon(
          Icons.list,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: iconSize,
        ),
        view: _buildTabContent(
          infoAsHtml: "Initial Filter values",
          json: initial1Json,
        ),
      ),
      TabData(
        id: "Current",
        text: ' Current',
        closable: false,
        leading: (context, status) => Icon(
          Icons.list,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: iconSize,
        ),
        view: _buildTabContent(
          infoAsHtml: "The current values of the filter (Will be passed to the "
              "<b>${getClassName(widget.filterModel)}.createNewFilterCriteria()</b> method).",
          json: currentJson,
        ),
      ),
      TabData(
        id: "JSON",
        text: ' JSON',
        closable: false,
        leading: (context, status) => Icon(
          Icons.data_object,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: iconSize,
        ),
        view: _buildUnifiedJsonTab(
          tildeBasedJson: conditionJsonX,
          criteriaBasedJson: conditionJsonBase,
          fieldBasedJson: conditionJsonField,
          normalizedResult: normalizedResult,
        ),
      ),
      TabData(
        id: "--",
        text: ' ',
        closable: false,
        leading: (context, status) => Icon(
          FaIconConstants.usageIconData,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: iconSize,
        ),
        view: _buildFormEventListenerInfo(),
      ),
    ];

    final int preservedIndex = _controller?.selectedIndex ?? 0;
    _controller?.dispose();
    _controller = TabbedViewController(tabs);
    if (preservedIndex >= 0 && preservedIndex < tabs.length) {
      _controller!.selectedIndex = preservedIndex;
    }

    final TabbedViewThemeData themeData =
        TabThemeUtils.getTabbedViewThemeData(context);

    return TabbedViewTheme(
      data: themeData,
      child: TabbedView(controller: _controller!),
    );
  }

  Widget _buildUnifiedJsonTab({
    required String tildeBasedJson,
    required String criteriaBasedJson,
    required String fieldBasedJson,
    required FilterFieldNormalizationResult normalizedResult,
  }) {
    final String activeJson = switch (_selectedJsonStage) {
      _FilterJsonStage.tildeBased => tildeBasedJson,
      _FilterJsonStage.criteriaBased => criteriaBasedJson,
      _FilterJsonStage.fieldBased => fieldBasedJson,
      _FilterJsonStage.normalizedFieldBased => normalizedResult.toJson(),
    };

    final String infoAsHtml = switch (_selectedJsonStage) {
      _FilterJsonStage.tildeBased =>
        "<b>1. Tilde-Based JSON:</b> Combines the condition structure with current raw values "
            "keyed by UI control names (<code>tildeCriterionName</code>, e.g., <code>album~1</code>). "
            "Useful for verifying widget-to-model bindings.",
      _FilterJsonStage.criteriaBased =>
        "<b>2. Criteria-Based JSON:</b> Maps condition nodes to logical criterion base names "
            "(<code>criterionBaseName</code>) with raw values and configured "
            "<code>EmptyConditionPolicy</code> rules prior to field conversion.",
      _FilterJsonStage.fieldBased =>
        "<b>3. Field-Based JSON (Unpruned):</b> Maps conditions to backend field names "
            "(<code>fieldName</code>) after <code>toFieldValue()</code> conversion, retaining "
            "empty values and <code>emptyPolicy</code> metadata for debugging. "
            "<i>Do not send directly to the server—use <b>Normalized Field-Based JSON</b> instead.</i>",
      _FilterJsonStage.normalizedFieldBased =>
        "<b>4. Normalized Field-Based JSON (Server-Ready):</b> Pruned and simplified from "
            "<b>Field-Based JSON</b> by applying <code>EmptyConditionPolicy</code> rules "
            "(omitting empty leaves, rewriting <code>isNull</code>/<code>isEmptyOrNull</code>, "
            "and unwrapping single-child groups). <b>This is the canonical payload sent to the server.</b>",
    };

    return Padding(
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildJsonPipelineBar(
            context,
            normalizedResult: normalizedResult,
          ),
          const SizedBox(height: 8),
          HtmlInfoView(
            infoAsHtml: infoAsHtml,
            style: const TextStyle(fontSize: 13),
          ),
          if (_selectedJsonStage == _FilterJsonStage.normalizedFieldBased &&
              _showNormalizationTraces &&
              normalizedResult.traces.isNotEmpty) ...[
            const SizedBox(height: 6),
            _buildNormalizationTracesBox(context, normalizedResult.traces),
          ],
          const Divider(height: 10),
          Expanded(
            child: JsonView(json: activeJson),
          ),
        ],
      ),
    );
  }

  Widget _buildJsonPipelineBar(
    BuildContext context, {
    required FilterFieldNormalizationResult normalizedResult,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final List<_FilterJsonStage> stages = _FilterJsonStage.values;

    return Container(
      width: double.maxFinite,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: context.faColors.divider.subtle,
          width: 0.5,
        ),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 6,
        children: [
          for (int i = 0; i < stages.length; i++) ...[
            _buildStageChip(context, stages[i]),
            if (i < stages.length - 1)
              Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
          ],
          if (_selectedJsonStage == _FilterJsonStage.normalizedFieldBased) ...[
            const SizedBox(width: 8),
            _buildNormalizedStatusBadge(context, normalizedResult),
            if (normalizedResult.traces.isNotEmpty) ...[
              const SizedBox(width: 4),
              _buildTracesToggleChip(
                context,
                stepCount: normalizedResult.traces.length,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildStageChip(BuildContext context, _FilterJsonStage stage) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isSelected = _selectedJsonStage == stage;

    return InkWell(
      onTap: () {
        if (_selectedJsonStage != stage) {
          setState(() {
            _selectedJsonStage = stage;
          });
        }
      },
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primary
              : colorScheme.surface.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected
                ? colorScheme.primary
                : colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Text(
          '${stage.stepNumber}. ${stage.shortLabel}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildNormalizedStatusBadge(
    BuildContext context,
    FilterFieldNormalizationResult result,
  ) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final String label;
    final Color badgeColor;
    final IconData icon;

    if (result.isContradiction) {
      label = 'CONTRADICTION (FALSE)';
      badgeColor = colorScheme.error;
      icon = Icons.block_rounded;
    } else if (result.isUnfiltered) {
      label = 'UNFILTERED ({})';
      badgeColor = colorScheme.tertiary;
      icon = Icons.filter_alt_off_outlined;
    } else {
      label = 'SERVER-READY';
      badgeColor = colorScheme.primary;
      icon = Icons.check_circle_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: badgeColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: badgeColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTracesToggleChip(
    BuildContext context, {
    required int stepCount,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isExpanded = _showNormalizationTraces;

    return Tooltip(
      message: isExpanded
          ? 'Hide normalization steps'
          : 'Show normalization steps ($stepCount)',
      child: InkWell(
        onTap: () {
          setState(() {
            _showNormalizationTraces = !_showNormalizationTraces;
          });
        },
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isExpanded
                ? colorScheme.secondaryContainer
                : colorScheme.surface.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isExpanded
                  ? colorScheme.secondary
                  : colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.tune_rounded,
                size: 13,
                color: isExpanded
                    ? colorScheme.onSecondaryContainer
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                'Steps ($stepCount)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isExpanded
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                isExpanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 15,
                color: isExpanded
                    ? colorScheme.onSecondaryContainer
                    : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _resolveTraceActionColor(BuildContext context, String action) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return switch (action) {
      'COLLAPSE_TO_FALSE' ||
      'EVAL_ALWAYS_FALSE' ||
      'FORBID_EMPTY_ERROR' =>
        colorScheme.error,
      'CONVERT_TO_IS_NULL' ||
      'CONVERT_TO_IS_EMPTY_OR_NULL' =>
        colorScheme.tertiary,
      'UNWRAP_SINGLE_CHILD' ||
      'COLLAPSE_TO_TRUE' ||
      'EVAL_ALWAYS_TRUE' =>
        colorScheme.primary,
      _ => colorScheme.secondary,
    };
  }

  Widget _buildNormalizationTracesBox(
    BuildContext context,
    List<FilterNormalizationTrace> traces,
  ) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.maxFinite,
      constraints: const BoxConstraints(maxHeight: 135),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Scrollbar(
        controller: _tracesScrollController,
        child: SingleChildScrollView(
          controller: _tracesScrollController,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < traces.length; i++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i < traces.length - 1 ? 4 : 0,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i + 1}. ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Courier',
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: _resolveTraceActionColor(
                            context,
                            traces[i].action,
                          ).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          traces[i].action,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Courier',
                            color: _resolveTraceActionColor(
                              context,
                              traces[i].action,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          traces[i].reason,
                          style: TextStyle(
                            fontSize: 11,
                            color:
                                colorScheme.onSurface.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabFilterModelStructureGroupsView() {
    return FilterConditionGroupsView(
      key: const Key("FilterModelStructureGroupsView"),
      filterModel: widget.filterModel,
    );
  }

  Widget _buildTabFilterModelStructureBase() {
    return FilterModelStructureCriteriaBaseView(
      key: const Key("FilterModelStructureCriteriaBaseView"),
      filterModel: widget.filterModel,
    );
  }

  Widget _buildTabFilterCriteriaStructure() {
    return FilterCriteriaStructureTildesView(
      key: const Key("FilterCriteriaStructureView"),
      filterModel: widget.filterModel,
    );
  }

  Widget _buildTabContent({
    required String infoAsHtml,
    required String json,
  }) {
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          HtmlInfoView(
            infoAsHtml: infoAsHtml,
            style: const TextStyle(fontSize: 13),
          ),
          const Divider(height: 10),
          Expanded(
            child: JsonView(json: json),
          ),
        ],
      ),
    );
  }

  Widget _buildFormEventListenerInfo() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            HtmlInfoView(
              infoAsHtml:
                  "List and status of <b>Block(s)</b> and <b>Scalar(s)</b> using this filter:",
              style: const TextStyle(fontSize: 13),
            ),
            const Divider(height: 10),
            ...widget.filterModel.blocks.map(
              (block) => BlockOrScalarCriteriaView(
                blockOrScalar: BlockOrScalar.block(block),
              ),
            ),
            ...widget.filterModel.scalars.map(
              (scalar) => BlockOrScalarCriteriaView(
                blockOrScalar: BlockOrScalar.scalar(scalar),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterModelBar(BuildContext context) {
    return CustomAppContainer(
      width: double.maxFinite,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: BreadCrumb(
              divider: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 3),
                child: Icon(
                  Icons.arrow_forward_ios,
                  size: 12,
                ),
              ),
              overflow: ScrollableOverflow(
                keepLastDivider: false,
                reverse: false,
                direction: Axis.horizontal,
              ),
              items: [
                BreadCrumbItem(
                  content: InkWell(
                    onTap: widget.onPressedShelfStructure,
                    child: IconLabelText(
                      style: const TextStyle(fontSize: fontSize),
                      icon: Image.asset(
                        "packages/flutter_artist/static-rs/shelf.png",
                        width: 24,
                        height: 20,
                      ),
                      label: '',
                      text: getClassName(widget.filterModel.shelf),
                    ),
                  ),
                ),
                BreadCrumbItem(
                  content: IconLabelText(
                    style: const TextStyle(fontSize: fontSize),
                    icon: const Icon(
                      FaIconConstants.filterModelIconData,
                      size: iconSize,
                    ),
                    label: '',
                    text: getClassName(widget.filterModel),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Tooltip(
            message: "Debug Filter Criteria Inspector",
            child: SimpleSmallIconButton(
              iconData: FaIconConstants.filterCriteriaIconData,
              iconSize: 18,
              onPressed: widget.onPressedFilterCriteria,
            ),
          ),
        ],
      ),
    );
  }
}
