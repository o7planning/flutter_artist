import 'package:animated_tree_view/tree_view/tree_node.dart';
import 'package:animated_tree_view/tree_view/tree_view.dart';
import 'package:animated_tree_view/tree_view/widgets/expansion_indicator.dart';
import 'package:animated_tree_view/tree_view/widgets/indent.dart';
import 'package:flutter/material.dart';
import 'package:multi_split_view/multi_split_view.dart';

import '../../core/_core_/_enums_/_enums.dart';
import '../../core/_core_/core.dart';
import '../../core/icon/icon_constants.dart';
import '../../core/utils/__utils.dart';
import '../../core/widgets/__widgets.dart';
import '_filter_model_debug_view.dart';
import 'widgets/_tilde_filter_criteria_view.dart';

class FilterCriteriaStructureTildesView extends StatefulWidget {
  final FilterModel filterModel;

  const FilterCriteriaStructureTildesView({
    required super.key,
    required this.filterModel,
  });

  @override
  State<StatefulWidget> createState() {
    return FilterCriteriaStructureTildesViewState();
  }
}

class FilterCriteriaStructureTildesViewState
    extends State<FilterCriteriaStructureTildesView> {
  final MultiSplitViewController _splitViewController =
  MultiSplitViewController();
  TreeViewController<dynamic, TreeNode<dynamic>>? _treeViewController;
  late TreeNode<dynamic> rootTreeNode;
  TreeNode<dynamic>? _currentNode;

  @override
  void initState() {
    super.initState();
    rootTreeNode = _getRootWithChildren();
    _splitViewController.areas = [
      Area(
        size: 320,
        min: 120,
        builder: (context, area) {
          return buildTreeView(context);
        },
      ),
      Area(
        size: 320,
        // flex: 1,
        min: 240,
        builder: (context, area) {
          return _buildRight();
        },
      ),
    ];
    _splitViewController.addListener(_refresh);
  }

  TreeNode _getRootWithChildren() {
    TreeNode filterModelNode = TreeNode(
      key: "FilterModel-${getClassName(widget.filterModel)}",
      data: widget.filterModel,
      parent: null,
    );
    _currentNode = filterModelNode;
    rootTreeNode = TreeNode.root()
      ..add(filterModelNode);
    //
    FilterModelStructure structure = widget.filterModel.filterModelStructure;

    // Traverse all root option tilde criteria (ManagedOpt + LookupOpt)
    List<OptTildeFilterCriterionModel> rootOptCriteria =
        structure.debugRootOptCriteria;
    for (OptTildeFilterCriterionModel optCriterion in rootOptCriteria) {
      _addOptCriterionCascade(filterModelNode, optCriterion);
    }
    List<PlainTildeFilterCriterionModel> plainCriteria =
        structure.debugPlainCriteria;
    for (PlainTildeFilterCriterionModel plainCriterion in plainCriteria) {
      _addPlainCriterion(filterModelNode, plainCriterion);
    }

    return rootTreeNode;
  }

  Widget _buildRight() {
    if (_currentNode == null) {
      return const Text("Null");
    } else if (_currentNode!.data is FilterModel) {
      return FilterModelDebugView(
        filterModel: _currentNode!.data,
      );
    } else if (_currentNode!.data is TildeFilterCriterionModel) {
      return TildeFilterCriterionView(
        criterion: _currentNode!.data,
      );
    } else {
      return const Text("TODO");
    }
  }

  void _refresh() {
    setState(() {});
  }

  @override
  void dispose() {
    super.dispose();
    _splitViewController.removeListener(_refresh);
  }

  @override
  Widget build(BuildContext context) {
    MultiSplitView multiSplitView = MultiSplitView(
      controller: _splitViewController,
    );
    return multiSplitView;
  }

  // ***************************************************************************
  // ***************************************************************************

  Widget buildTreeView(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return CustomAppContainer(
      margin: const EdgeInsets.all(5),
      padding: const EdgeInsets.all(5),
      child: TreeView.simple(
        tree: rootTreeNode,
        showRootNode: false,
        expansionBehavior: ExpansionBehavior.none,
        expansionIndicatorBuilder: (context, node) {
          return PlusMinusIndicator(
            tree: node,
            color: theme.hintColor.withValues(alpha: 0.7),
            alignment: Alignment.centerLeft,
            padding: EdgeInsets.zero,
            curve: Curves.linear,
          );
        },
        indentation: const Indentation(
          style: IndentStyle.squareJoint,
          thickness: 1,
          width: 10,
        ),
        onTreeReady: (
            TreeViewController<dynamic, TreeNode<dynamic>> controller,) {
          _treeViewController = controller;
          controller.expandAllChildren(rootTreeNode);
        },
        builder: (context, node) {
          final isSelected = _currentNode == node;
          dynamic data = node.data;
          String title;
          String? tooltip;
          bool isOpt = false;
          bool isMultiSelection = false;
          IconData prefixIconData;

          if (data is FilterModel) {
            title = getClassName(data);
            prefixIconData = FaIconConstants.filterModelIconData;
          } else if (data is PlainTildeFilterCriterionModel) {
            title = data.tildeCriterionName;
            tooltip =
            "${getClassNameWithoutGenerics(data)}<${data.dataType
                .toString()}> ${data.tildeCriterionName}";
            prefixIconData = FaIconConstants.plainPropOrCriterionIconData;
            //
            isOpt = false;
            isMultiSelection = false;
          } else if (data is OptTildeFilterCriterionModel) {
            title = data.tildeCriterionName;
            tooltip =
            "${getClassNameWithoutGenerics(data)}<${data.dataType
                .toString()}> ${data.tildeCriterionName}";
            prefixIconData = data is ManagedOptTildeFilterCriterionModel
                ? FaIconConstants.managedPropOrCriterionIconData
                : Icons.manage_search;
            //
            isOpt = true;
            isMultiSelection =
                data.selectionMode == OptSelectionMode.multi;
          } else {
            prefixIconData = FaIconConstants.unknownIconData;
            title = "UNKNOWN";
          }
          return Material(
            color: Colors.transparent,
            child: ListTile(
              dense: true,
              visualDensity: const VisualDensity(
                horizontal: -3,
                vertical: -3,
              ),
              contentPadding: const EdgeInsets.only(left: 25),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    prefixIconData,
                    size: 16,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Tooltip(
                      message: tooltip ?? "",
                      child: Text(
                        title,
                        style: TextStyle(
                          overflow: TextOverflow.ellipsis,
                          fontSize: 13,
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.onSurface,
                          fontWeight: _currentNode == node
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                  if (isOpt && isMultiSelection) const SizedBox(width: 5),
                  if (isOpt && isMultiSelection)
                    Tooltip(
                      message: "Multi Selection",
                      child: Icon(
                        FaIconConstants.multiSelectionIconData,
                        size: 16,
                        color: colorScheme.error.withValues(alpha: 0.8),
                      ),
                    ),
                ],
              ),
              onTap: () {
                setState(() {
                  _currentNode = node;
                  if (node.data is TildeFilterCriterionModel) {
                    _onPressCriterion(node.data);
                  }
                });
              },
            ),
          );
        },
      ),
    );
  }

  /// Recursively adds an option tilde criterion model node (ManagedOpt or LookupOpt).
  void _addOptCriterionCascade(TreeNode currentNode,
      OptTildeFilterCriterionModel optCriterion,) {
    final String keyPrefix = optCriterion is ManagedOptTildeFilterCriterionModel
        ? "ManagedOptCriterion"
        : "LookupOptCriterion";
    TreeNode childNode = TreeNode(
      key: "$keyPrefix-${optCriterion.tildeCriterionName}",
      data: optCriterion,
    );
    //
    currentNode.add(childNode);
    for (OptTildeFilterCriterionModel childOptCriterion
    in optCriterion.children) {
      _addOptCriterionCascade(childNode, childOptCriterion);
    }
  }

  void _addPlainCriterion(TreeNode currentNode,
      PlainTildeFilterCriterionModel plainCriterion,) {
    TreeNode childNode = TreeNode(
      key: "PlainCriterion-${plainCriterion.tildeCriterionName}",
      data: plainCriterion,
    );
    currentNode.add(childNode);
  }

  void _onPressCriterion(TildeFilterCriterionModel criterion) {
    print("Criterion: $criterion");
  }
}
