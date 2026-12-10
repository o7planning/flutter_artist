import 'package:flutter/material.dart';
import 'package:flutter_artist_styles/flutter_artist_styles.dart';
import 'package:flutter_left_right_container/left_right_container.dart';
import 'package:tabbed_view/tabbed_view.dart';

import '../../core/_core_/core.dart';
import '../../core/icon/icon_constants.dart';
import '../../core/utils/__utils.dart';
import '../utils/_tab_theme_utils.dart';
import '../widgets/_html_info_view.dart';
import '../widgets/_json_view.dart';
import 'widgets/_filter_criterion_view.dart';

class FilterCriteriaView extends StatefulWidget {
  final FilterModel filterModel;
  final Function() onDebugFilterModelPressed;

  const FilterCriteriaView({
    super.key,
    required this.filterModel,
    required this.onDebugFilterModelPressed,
  });

  @override
  State<StatefulWidget> createState() {
    return _FilterCriteriaViewState();
  }
}

class _FilterCriteriaViewState extends State<FilterCriteriaView> {
  FilterCriterion<Object>? _selectedFilterCriterion;
  FilterCriteria? filterCriteria;
  bool _showNormalizationTraces = false;

  final ScrollController _tracesScrollController = ScrollController();
  TabbedViewController? _controller;

  static const String normalizedJsonTabId = "Normalized JSON";
  static const String fieldBasedJsonTabId = "Field-Based JSON";
  static const String supportedCriteriaTabId = "Supported Criteria";

  @override
  void initState() {
    super.initState();
    filterCriteria = widget.filterModel.committedFilterCriteria;
    _selectedFilterCriterion = filterCriteria?.filterCriterionList.firstOrNull;
  }

  @override
  void dispose() {
    _tracesScrollController.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCriteriaShortDocument(
            filterModelClassName:
            getClassNameWithoutGenerics(widget.filterModel),
            criteriaClassName: getClassNameWithoutGenerics(filterCriteria),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _buildTabs(),
          ),
        ],
      ),
    );
  }

  Widget _buildCriteriaShortDocument({
    required String filterModelClassName,
    required String criteriaClassName,
  }) {
    return HtmlInfoView(
      infoAsHtml: "The <b>$criteriaClassName</b> object is created by the "
          "<b>$filterModelClassName.createNewFilterCriteria()</b> method and stored in "
          "<b>$filterModelClassName.committedFilterCriteria</b> (accessible via <b>filterCriteria</b> "
          "on bound Blocks, Scalars, and LovModels). "
          "Note: This property can be <b>null</b> if there is an error in <b>$filterModelClassName</b>.",
      style: const TextStyle(fontSize: 13),
    );
  }

  Widget _buildLeftRightFilterCriterion() {
    return LeftRightContainer(
      style: LeftRightContainerStyle(
        startPadding: const EdgeInsets.all(5),
        endPadding: const EdgeInsets.all(5),
      ),
      spacing: 20,
      fixedSizeWidth: 260,
      minSideWidth: 240,
      fixedSide: FixedSide.end,
      start: ListView(
        children: (filterCriteria?.filterCriterionList ?? [])
            .map(
              (c) => FilterCriterionView(
            filterCriterion: c,
            selected: c.filterCriterionName ==
                _selectedFilterCriterion?.filterCriterionName,
            onPressed: (FilterCriterion<Object> filterCriterion) {
              setState(() {
                _selectedFilterCriterion = filterCriterion;
              });
            },
          ),
        )
            .toList(),
      ),
      end: _buildFilterCriterionValue(),
    );
  }

  Widget _buildFilterCriterionValue() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel("Criterion Base Name:"),
        Text(
          _selectedFilterCriterion?.filterCriterionName ?? "-",
          style: TextStyle(
            fontSize: 13,
            color: context.faColors.action.ink.primary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              "Data Type: ",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: context.faColors.action.ink.primary,
              ),
            ),
            Text(
              _selectedFilterCriterion == null
                  ? "-"
                  : "<${_selectedFilterCriterion!.rawDataTypeName}>",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: context.faColors.ink.highlight,
              ),
            ),
          ],
        ),
        Divider(height: 20, color: context.faColors.divider.subtle),
        _buildSectionLabel("Field Name:"),
        Text(
          _selectedFilterCriterion?.filterFieldName ?? "-",
          style: TextStyle(
            fontSize: 13,
            fontFamily: 'Courier',
            color: context.faColors.ink.code,
          ),
        ),
        const Spacer(),
        SizedBox(
          width: double.maxFinite,
          child: ElevatedButton.icon(
            onPressed: widget.onDebugFilterModelPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: context.faColors.action.fill.highlight,
              foregroundColor: context.faColors.action.ink.highlight,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            icon: Icon(FaIconConstants.filterModelDebugIconData, size: 16),
            label: const Text(
              "Debug Filter Model Inspector",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: context.faColors.ink.label,
        ),
      ),
    );
  }

  Widget _buildTabs() {
    final List<TabData> tabs = [
      TabData(
        id: normalizedJsonTabId,
        text: ' Normalized JSON',
        closable: false,
        leading: (context, status) => Icon(
          Icons.auto_fix_high_outlined,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: 16,
        ),
        view: _buildNormalizedJsonContent(),
      ),
      TabData(
        id: fieldBasedJsonTabId,
        text: ' Field-Based JSON',
        closable: false,
        leading: (context, status) => Icon(
          Icons.data_object,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: 16,
        ),
        view: _buildFieldBasedJsonContent(),
      ),
      TabData(
        id: supportedCriteriaTabId,
        text: ' Supported Criteria',
        closable: false,
        leading: (context, status) => Icon(
          Icons.policy_outlined,
          color: TabThemeUtils.getTabIconColor(context, status),
          size: 16,
        ),
        view: _buildLeftRightFilterCriterion(),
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

  Widget _buildNormalizedJsonContent() {
    final FilterCriteria? fc = filterCriteria;
    final List<FilterNormalizationTrace> traces =
        fc?.fieldNormalizationTraces ?? const [];

    return Padding(
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: HtmlInfoView(
                  infoAsHtml:
                  "<b>Canonical server-ready JSON</b> (<code>filterCriteria.normalizedFieldBasedJSON</code>) "
                      "after applying <code>EmptyConditionPolicy</code> pruning and single-child group unwrapping.",
                  style: TextStyle(fontSize: 12),
                ),
              ),
              if (fc != null) ...[
                const SizedBox(width: 8),
                _buildCriteriaStateBadge(context, fc),
              ],
              if (traces.isNotEmpty) ...[
                const SizedBox(width: 6),
                _buildTracesToggleChip(
                  context,
                  stepCount: traces.length,
                ),
              ],
            ],
          ),
          if (_showNormalizationTraces && traces.isNotEmpty) ...[
            const SizedBox(height: 6),
            _buildNormalizationTracesBox(context, traces),
          ],
          const Divider(height: 10),
          Expanded(
            child: JsonView(json: fc?.normalizedFieldBasedJSON ?? ""),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldBasedJsonContent() {
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HtmlInfoView(
            infoAsHtml:
            "<b>Unpruned field-based JSON</b> (<code>filterCriteria.fieldBasedJSON</code>) "
                "retaining empty values and <code>emptyPolicy</code> rules prior to normalization.",
            style: TextStyle(fontSize: 12),
          ),
          const Divider(height: 10),
          Expanded(
            child: JsonView(json: filterCriteria?.fieldBasedJSON ?? ""),
          ),
        ],
      ),
    );
  }

  Widget _buildCriteriaStateBadge(BuildContext context, FilterCriteria fc) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final String label;
    final Color badgeColor;

    if (fc.isContradiction) {
      label = 'CONTRADICTION (FALSE)';
      badgeColor = colorScheme.error;
    } else if (fc.isUnfiltered) {
      label = 'UNFILTERED ({})';
      badgeColor = colorScheme.tertiary;
    } else {
      label = 'SERVER-READY';
      badgeColor = colorScheme.primary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: badgeColor,
        ),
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
      constraints: const BoxConstraints(maxHeight: 120),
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
                            color: colorScheme.onSurface.withValues(alpha: 0.85),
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
}