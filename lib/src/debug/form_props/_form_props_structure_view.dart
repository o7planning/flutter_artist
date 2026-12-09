import 'package:animated_tree_view/tree_view/tree_node.dart';
import 'package:animated_tree_view/tree_view/tree_view.dart';
import 'package:animated_tree_view/tree_view/widgets/expansion_indicator.dart';
import 'package:animated_tree_view/tree_view/widgets/indent.dart';
import 'package:flutter/material.dart';
import 'package:multi_split_view/multi_split_view.dart';

import '../../core/_core_/core.dart';
import '../../core/_core_/_enums_/_enums.dart';
import '../../core/icon/icon_constants.dart';
import '../../core/utils/__utils.dart';

import '../../core/widgets/__widgets.dart';
import '_form_model_debug_view.dart';
import 'widgets/_prop_view.dart';
import 'package:animated_tree_view/tree_view/tree_node.dart';
import 'package:animated_tree_view/tree_view/tree_view.dart';
import 'package:animated_tree_view/tree_view/widgets/expansion_indicator.dart';
import 'package:animated_tree_view/tree_view/widgets/indent.dart';
import 'package:flutter/material.dart';
import 'package:multi_split_view/multi_split_view.dart';

import '../../core/_core_/core.dart';
import '../../core/_core_/_enums_/_enums.dart';
import '../../core/icon/icon_constants.dart';
import '../../core/utils/__utils.dart';

import '../../core/widgets/__widgets.dart';
import '_form_model_debug_view.dart';
import 'widgets/_prop_view.dart';

class FormPropsStructureView extends StatefulWidget {
  final BaseFormModel formModel;

  const FormPropsStructureView({
    required super.key,
    required this.formModel,
  });

  @override
  State<StatefulWidget> createState() {
    return _FormPropsStructureViewState();
  }
}

class _FormPropsStructureViewState extends State<FormPropsStructureView> {
  final MultiSplitViewController _splitViewController =
  MultiSplitViewController();
  TreeViewController<dynamic, TreeNode<dynamic>>? _treeViewController;
  late TreeNode<dynamic> rootTreeNode;
  late TreeNode<dynamic> _currentNode;

  @override
  void initState() {
    super.initState();
    //
    TreeNode formModelNode = TreeNode(
      key: "FormModel-${getClassName(widget.formModel)}",
      data: widget.formModel,
      parent: null,
    );
    _currentNode = formModelNode;
    rootTreeNode = TreeNode.root()
      ..add(formModelNode);
    //
    FormModelStructure structure = widget.formModel.formModelStructure;

    // Traverse all root option properties (both ManagedOpt and LookupOpt)
    List<OptFormPropModel> rootOptProps = structure.debugRootOptProps;
    for (OptFormPropModel optProp in rootOptProps) {
      _addOptPropCascade(formModelNode, optProp);
    }
    List<PlainFormPropModel> plainProps = structure.plainProps;
    for (PlainFormPropModel plainProp in plainProps) {
      _addPlainProp(formModelNode, plainProp);
    }
    //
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

  Widget _buildRight() {
    if (_currentNode.data is BlockFormModel) {
      return FormModelDebugView(
        formModel: _currentNode.data,
      );
    } else if (_currentNode.data is FormPropModel) {
      return FormPropView(
        formInitialDataReady: widget.formModel.formInitialDataReady,
        prop: _currentNode.data,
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
    return CustomAppContainer(
      margin: const EdgeInsets.all(5),
      padding: const EdgeInsets.all(5),
      child: TreeView.simple(
        tree: rootTreeNode,
        showRootNode: false,
        expansionBehavior: ExpansionBehavior.none,
        expansionIndicatorBuilder: (context, node) {
          return ChevronIndicator.upDown(
            tree: node,
            color: Theme
                .of(context)
                .hintColor,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.fromLTRB(0, 8, 20, 8),
            icon: Icons.keyboard_arrow_down_outlined,
          );
        },
        indentation: const Indentation(
          style: IndentStyle.squareJoint,
          thickness: 0.3,
          width: 10,
        ),
        onTreeReady: (
            TreeViewController<dynamic, TreeNode<dynamic>> controller,) {
          _treeViewController = controller;
          controller.expandAllChildren(rootTreeNode);
        },
        builder: (context, node) {
          dynamic data = node.data;
          String title;
          String? tooltip;
          bool isOpt = false;
          bool isMultiSelection = false;
          IconData prefixIconData;
          bool isDirty = false;
          bool isError = false;

          if (data is BlockFormModel ||
              data is StageFormModel ||
              data is TaskFormModel) {
            title = getClassName(data);
            prefixIconData = FaIconConstants.formModelIconData;
            isError = data.dataState.isFatalError;
          } else if (data is PlainFormPropModel) {
            title = data.propName;
            tooltip =
            "${getClassNameWithoutGenerics(data)}<${data.dataType
                .toString()}> ${data.propName}";
            prefixIconData = FaIconConstants.plainPropOrCriterionIconData;
            //
            isOpt = false;
            isMultiSelection = false;
            isDirty = data.isDirty();
            isError = data.formErrorInfo != null;
          } else if (data is OptFormPropModel) {
            title = data.propName;
            tooltip =
            "${getClassNameWithoutGenerics(data)}<${data.dataType
                .toString()}> ${data.propName}";
            prefixIconData = data is ManagedOptFormPropModel
                ? FaIconConstants.managedPropOrCriterionIconData
                : Icons.manage_search;
            //
            isOpt = true;
            isMultiSelection =
                data.selectionMode == OptSelectionMode.multi;
            isDirty = data.isDirty();
            isError = data.formErrorInfo != null;
          } else {
            prefixIconData = FaIconConstants.unknownIconData;
            title = "UNKNOWN";
          }
          return Material(
            color: _currentNode == node ? null : Colors.transparent,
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
                  Tooltip(
                    message: isError ? 'Error' : '',
                    child: Icon(
                      prefixIconData,
                      size: 16,
                      color: isError
                          ? Colors.red
                          : Theme
                          .of(context)
                          .iconTheme
                          .color,
                    ),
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
                          fontWeight: _currentNode == node
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                  if (isOpt && isMultiSelection) const SizedBox(width: 5),
                  if (isOpt && isMultiSelection)
                    const Icon(
                      FaIconConstants.multiSelectionIconData,
                      size: 16,
                      color: Colors.red,
                    ),
                  if (isDirty) const SizedBox(width: 5),
                  if (isDirty)
                    Tooltip(
                      message: "Dirty",
                      child: const Icon(
                        FaIconConstants.formPropDirtyIconData,
                        size: 16,
                        color: Colors.indigo,
                      ),
                    ),
                ],
              ),
              onTap: () {
                setState(() {
                  _currentNode = node;
                  if (node.data is FormPropModel) {
                    _onPressProp(node.data);
                  }
                });
              },
            ),
          );
        },
      ),
    );
  }

  /// Recursively adds an option property node (ManagedOpt or LookupOpt) and its children.
  void _addOptPropCascade(TreeNode currentNode,
      OptFormPropModel optProp,) {
    final String keyPrefix =
    optProp is ManagedOptFormPropModel ? "ManagedOptProp" : "LookupOptProp";
    TreeNode childNode = TreeNode(
      key: "$keyPrefix-${optProp.propName}",
      data: optProp,
    );
    currentNode.add(childNode);
    for (OptFormPropModel childOptProp in optProp.children) {
      _addOptPropCascade(childNode, childOptProp);
    }
  }

  void _addPlainProp(TreeNode currentNode, PlainFormPropModel plainProp) {
    TreeNode childNode = TreeNode(
      key: "PlainProp-${plainProp.propName}",
      data: plainProp,
    );
    currentNode.add(childNode);
  }

  void _onPressProp(FormPropModel prop) {
    print("Prop: $prop");
  }
}
