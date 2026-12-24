part of '../../core.dart';

abstract class BaseFormViewBuilder<M extends BaseFormModel>
    extends _ContextProviderView {
  final M formModel;
  final Widget Function() build;

  @override
  FormViewConfig get config;

  const BaseFormViewBuilder({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.formModel,
    required this.build,
  });
}

abstract class _BaseFormViewBuilderState<W extends BaseFormViewBuilder<M>,
    M extends BaseFormModel> extends _ContextProviderViewState<W> {
  GlobalKey<FormBuilderState> formKey = GlobalKey<FormBuilderState>();

  Map<String, dynamic> _lastObservedValues = {};
  bool _hasObservedSnapshot = false;

  List<_ForbiddenOnChangedField> _forbiddenOnChangedFields = const [];
  String? _lastViolationReportSignature;

  @protected
  bool get hasForbiddenOnChanged => _forbiddenOnChangedFields.isNotEmpty;

  String get _containerLabel => switch (getRegionType()) {
        FocusRegionType.blockFormView => 'BlockFormView',
        FocusRegionType.taskFormView => 'TaskFormView',
        FocusRegionType.stageFormView => 'StageFormView',
        _ => 'FormView',
      };

  _ForbiddenOnChangedContext get _guardContext =>
      _ForbiddenOnChangedContext.forFormView(
        containerLabel: _containerLabel,
        modelClassName: getClassNameWithoutGenerics(widget.formModel),
        modelPathInfo: widget.formModel.pathInfo,
      );

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_handleGlobalFocusChanged);
  }

  @override
  void didUpdateWidget(covariant W oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.formModel, widget.formModel)) {
      oldWidget.formModel._cancelPendingTextFieldDebounce(owner: this);
      _forbiddenOnChangedFields = const [];
      _lastViolationReportSignature = null;
      _lastObservedValues = {};
      _hasObservedSnapshot = false;
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    widget.formModel._cancelPendingTextFieldDebounce(owner: this);
    // Allow Hot Reload to restore the FormBuilder immediately so fixing
    // field-level `onChanged` can be verified without a full page refresh.
    _forbiddenOnChangedFields = const [];
    _lastViolationReportSignature = null;
    _lastObservedValues = {};
    _hasObservedSnapshot = false;
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_handleGlobalFocusChanged);
    widget.formModel._cancelPendingTextFieldDebounce(owner: this);
    super.dispose();
  }

  @override
  String getWidgetOwnerClassName() {
    return getClassName(widget.formModel);
  }

  @override
  void setBuildingState({required bool isBuilding}) {
    widget.formModel.ui._setFormViewBuildingState(
      widgetState: this,
      isBuilding: isBuilding,
    );
  }

  @override
  void addWidgetState({required bool isVisible}) {
    widget.formModel.ui._addFormWidgetState(
      widgetState: this,
      isVisible: isVisible,
    );
  }

  @override
  void removeWidgetState() {
    widget.formModel.ui._removeFormWidgetState(
      widgetState: this,
    );
  }

  @override
  void executeAfterBuild() {
    if (!mounted || _forbiddenOnChangedFields.isNotEmpty) {
      return;
    }
    _syncObservedSnapshotFromForm();
    if (_checkAndLockForbiddenOnChanged()) {
      return;
    }
    widget.formModel._afterBuildFormView();
  }

  void _syncObservedSnapshotFromForm() {
    final FormBuilderState? state = formKey.currentState;
    if (state == null) return;
    _lastObservedValues = Map<String, dynamic>.from(state.instantValue);
    _hasObservedSnapshot = true;
  }

  _OnChangedFieldMeta _resolveFieldMeta(String propName) {
    final FormPropModel? propModel =
        widget.formModel.formModelStructure._allPropModelMapX[propName];

    if (propModel is OptFormPropModel) {
      final String baseType = getTypeNameWithoutGenerics(propModel.dataType);
      return _OnChangedFieldMeta(
        kind: _OnChangedFieldKind.opt,
        castTypeName: propModel.selectionMode == OptSelectionMode.multi
            ? 'List<$baseType>?'
            : '$baseType?',
      );
    }

    if (propModel is PlainFormPropModel) {
      final String typeStr = propModel.dataType.toString();
      return _OnChangedFieldMeta(
        kind: _OnChangedFieldKind.plain,
        castTypeName: typeStr.endsWith('?') ? typeStr : '$typeStr?',
      );
    }

    return const _OnChangedFieldMeta.unknown();
  }

  bool _checkAndLockForbiddenOnChanged() {
    final FormBuilderState? state = formKey.currentState;
    if (state == null) return false;

    final List<_ForbiddenOnChangedField> violations =
        _FieldOnChangedGuard.detectViolations(
      formState: state,
      resolveFieldMeta: _resolveFieldMeta,
    );

    if (violations.isEmpty) {
      return false;
    }

    widget.formModel._cancelPendingTextFieldDebounce(owner: this);
    _lastObservedValues = {};
    _hasObservedSnapshot = false;

    final String signature =
        violations.map((v) => '${v.fieldName}:${v.widgetTypeName}').join('|');
    if (_lastViolationReportSignature != signature) {
      _lastViolationReportSignature = signature;
      _FieldOnChangedGuard.reportViolations(
        guardContext: _guardContext,
        violations: violations,
      );
    }

    if (mounted) {
      setState(() {
        _forbiddenOnChangedFields = violations;
      });
    }
    return true;
  }

  void _handleGlobalFocusChanged() {
    if (!mounted || _forbiddenOnChangedFields.isNotEmpty) return;
    widget.formModel._flushPendingTextFieldIfLeft(
      owner: this,
      formState: formKey.currentState,
    );
  }

  bool _isFieldEditableText(
    FormBuilderFieldState<dynamic, dynamic> fieldState,
  ) {
    if (!fieldState.mounted) return false;
    final BuildContext fieldContext = fieldState.context;
    if (fieldContext.widget is EditableText) {
      return !(fieldContext.widget as EditableText).readOnly;
    }
    EditableText? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget is EditableText) {
        found = element.widget as EditableText;
        return;
      }
      element.visitChildren(visit);
    }

    fieldContext.visitChildElements(visit);
    return found != null && !found!.readOnly;
  }

  Rect? _resolveActiveFieldGlobalRect(String propName) {
    if (!mounted) return null;
    final FormBuilderFieldState<dynamic, dynamic>? fieldState =
        formKey.currentState?.fields[propName];
    if (fieldState == null || !fieldState.mounted) return null;
    final RenderObject? renderObject = fieldState.context.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize ||
        renderObject.size.isEmpty) {
      return null;
    }
    return MatrixUtils.transformRect(
      renderObject.getTransformTo(null),
      Offset.zero & renderObject.size,
    );
  }

  String? _detectChangedPropName(Map<String, dynamic> currentValues) {
    if (!_hasObservedSnapshot) {
      return null;
    }
    for (final MapEntry<String, dynamic> entry in currentValues.entries) {
      final String key = entry.key;
      final dynamic oldVal = _lastObservedValues[key];
      final dynamic newVal = entry.value;
      if (!ComparisonUtils.compareDynamicAndDynamic(oldVal, newVal)) {
        return key;
      }
    }
    for (final String oldKey in _lastObservedValues.keys) {
      if (!currentValues.containsKey(oldKey)) {
        return oldKey;
      }
    }
    return null;
  }

  Future<void> _onPopInvokedWithResult(bool didPop, dynamic result) async {
    if (didPop || !widget.formModel.isDirty()) {
      return;
    }
    _leavingDirtyForms[widget.formModel.pathInfo] = widget.formModel;

    dialogs.YesNoCancel selection = dialogs.YesNoCancel.cancel;
    try {
      selection = await dialogs.showYesNoCancelDialog(
        context: context,
        message:
            "Do you want to save changes to [${getClassName(widget.formModel)}] before closing?",
        details: "",
        defaultOption: dialogs.YesNoCancel.yes,
      );
    } finally {
      _leavingDirtyForms.remove(widget.formModel.pathInfo);
    }

    switch (selection) {
      case dialogs.YesNoCancel.yes:
        final bool savedSuccessfully = await handleSaveOnPop();
        if (!savedSuccessfully) {
          return;
        }
        if (mounted && _leavingDirtyForms.isEmpty) {
          Navigator.of(context).pop();
        }
        break;
      case dialogs.YesNoCancel.no:
        widget.formModel.resetForm();
        if (mounted && _leavingDirtyForms.isEmpty) {
          Navigator.of(context).pop();
        }
        break;
      case dialogs.YesNoCancel.cancel:
        break;
    }
  }

  Future<bool> handleSaveOnPop();

  Future<void> _onChanged() async {
    if (_forbiddenOnChangedFields.isNotEmpty) {
      return;
    }
    if (widget.formModel._changeEventLocked) {
      _syncObservedSnapshotFromForm();
      return;
    }
    final bool isBuilding = widget.formModel.ui._isWidgetStateBuilding(
      widgetState: this,
    );
    if (isBuilding) {
      return;
    }

    final FormBuilderState? state = formKey.currentState;
    if (state == null) return;

    final Map<String, dynamic> instantValues =
        Map<String, dynamic>.from(state.instantValue);
    final String? changedPropName = _detectChangedPropName(instantValues);
    _lastObservedValues = instantValues;
    _hasObservedSnapshot = true;

    if (changedPropName == null) {
      return;
    }

    final FormBuilderFieldState<dynamic, dynamic>? changedField =
        state.fields[changedPropName];
    final bool isTextInput =
        changedField != null && _isFieldEditableText(changedField);

    await widget.formModel._handleFormViewFieldChanged(
      owner: this,
      changedPropName: changedPropName,
      isTextInput: isTextInput,
      formKeyInstantValuesInUI: instantValues,
      resolveAllowedCutoutRect: isTextInput
          ? () => _resolveActiveFieldGlobalRect(changedPropName)
          : null,
    );
  }

  @override
  Widget buildContent(BuildContext context) {
    if (_forbiddenOnChangedFields.isNotEmpty) {
      return _ForbiddenOnChangedBanner(
        guardContext: _guardContext,
        violations: _forbiddenOnChangedFields,
      );
    }
    if (widget.formModel.effectivePreventUnsavedChangesLoss) {
      return PopScope(
        canPop: !widget.formModel.isDirty(),
        onPopInvokedWithResult: _onPopInvokedWithResult,
        child: _buildFormBuilder(context),
      );
    } else {
      return _buildFormBuilder(context);
    }
  }

  KeyEventResult handleFormMnemonicKeyEvent(
    BuildContext context,
    KeyEvent event,
  ) =>
      KeyEventResult.ignored;

  bool _isCircularFocusTraversal(BuildContext context) {
    final _StageFormViewSwitcherScope? scope =
        _StageFormViewSwitcherScope.maybeOf(context);
    if (scope != null) {
      return scope.circularFocusTraversal;
    }
    return widget.config.circularFocusTraversal;
  }

  Widget _buildFormBuilder(BuildContext context) {
    final bool isCircular = _isCircularFocusTraversal(context);

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        // Block stray typing/repeats after Tab/Shift+Tab/Ctrl+` sealed the cutout.
        if (widget.formModel._isSealedFieldFlushActive &&
            (event is KeyDownEvent || event is KeyRepeatEvent)) {
          return KeyEventResult.handled;
        }

        // 1. Handle Mnemonic Shortcuts first (e.g., Alt+S / Ctrl+S, Alt+U / Ctrl+U)
        final mnemonicResult = handleFormMnemonicKeyEvent(context, event);
        if (mnemonicResult == KeyEventResult.handled) {
          return KeyEventResult.handled;
        }

        // 2. Handle custom Tab / Shift+Tab navigation (including seal-flush-jump)
        final navResult = _FocusNavDispatcher.handleFormKeyEvent(
          context: context,
          node: node,
          event: event,
          formModel: widget.formModel,
          formState: formKey.currentState,
          isCircular: isCircular,
        );
        if (navResult == KeyEventResult.handled) {
          return KeyEventResult.handled;
        }

        // 3. Prevent Enter on single-line TextFields from unfocusing the form
        final enterGuardResult =
            FormFocusTraversalUtils.preventSingleLineEnterUnfocus(event);
        if (enterGuardResult == KeyEventResult.handled) {
          return KeyEventResult.handled;
        }

        // 4. Fallback: Circular focus traversal within this FormView when idle
        return FormFocusTraversalUtils.handleFormTabTraversal(
          context: context,
          node: node,
          event: event,
          isCircular: isCircular,
        );
      },
      child: FormBuilder(
        key: formKey,
        initialValue: widget.formModel._getInitialValuesForFormView(),
        autovalidateMode: widget.formModel._autovalidateModeForFormView,
        onChanged: _onChanged,
        child: _buildBody(context),
      ),
    );
  }

  // ***************************************************************************

  Widget _buildBody(BuildContext context) {
    final bool showBanner =
        widget.config.showCreationBanner && widget.formModel.isNew;

    if (!showBanner) {
      return _buildAbsorbPointer();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FormCreationModeBanner(
          isDuplicatedDraft: widget.formModel.isDuplicatedDraft,
        ),
        const SizedBox(height: 8),
        _buildAbsorbPointer(),
      ],
    );
  }

  // ***************************************************************************

  Widget _buildAbsorbPointer() {
    return AbsorbPointer(
      absorbing: !widget.formModel.isEnabled(),
      child: widget.build(),
    );
  }

  // ***************************************************************************

  void focusFirstErrorFieldSilently() {
    try {
      __focusFirstErrorField();
    } catch (e, stackTrace) {
      print("Error focusFirstErrorFieldSilently: $e");
      print(stackTrace);
    }
  }

  // ***************************************************************************

  /// Scans the entire form to identify fields with validation errors, sorts them
  /// according to their visual reading order (top-to-bottom, left-to-right),
  /// and smoothly scrolls to and focuses the first invalid field.
  void __focusFirstErrorField() {
    final formState = formKey.currentState;
    if (formState == null) return;

    final List<FocusNode> errorNodes = [];
    final Map<FocusNode, BuildContext> nodeContexts = {};

    // 1. Filter out invalid fields and resolve their actual focusable descendant FocusNodes.
    for (final field in formState.fields.values) {
      if (field.hasError) {
        final FocusNode? node = __resolveFieldFocusNode(field);
        if (node != null && node.canRequestFocus) {
          errorNodes.add(node);
          nodeContexts[node] = field.context;
        }
      }
    }
    if (errorNodes.isEmpty) return;

    // 2. Sort the error nodes based on their visual arrangement on the screen
    // to ensure the focus jumps to the visually "first" error, regardless of
    // the internal registration order within flutter_form_builder's map.
    final FocusTraversalPolicy policy =
        FocusTraversalGroup.maybeOf(context) ?? ReadingOrderTraversalPolicy();

    final FocusNode scopeNode = FocusScope.of(context);
    final List<FocusNode> sortedErrorNodes =
        policy.sortDescendants(errorNodes, scopeNode).toList();

    // 3. Scroll to the first errored field and request focus.
    if (sortedErrorNodes.isNotEmpty) {
      final FocusNode targetNode = sortedErrorNodes.first;
      final BuildContext? targetContext = nodeContexts[targetNode];

      if (targetContext != null && targetContext.mounted) {
        Scrollable.ensureVisible(
          targetContext,
          alignment: 0.1,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }

      // Defer the focus request by one frame to allow the Scrollable animation
      // to initialize properly before shifting the input focus.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (targetNode.context != null && targetNode.context!.mounted) {
          targetNode.requestFocus();
        }
      });
    }
  }

  // ***************************************************************************

  /// Resolves the actual focusable [FocusNode] owned by [field].
  ///
  /// Checks [FormBuilderFieldState.effectiveFocusNode] first, and falls back to
  /// searching descendant [Focus] widgets inside [field.context].
  FocusNode? __resolveFieldFocusNode(
    FormBuilderFieldState<dynamic, dynamic> field,
  ) {
    final FocusNode effectiveNode = field.effectiveFocusNode;
    if (effectiveNode.canRequestFocus) {
      return effectiveNode;
    }

    if (!field.context.mounted) return null;

    FocusNode? foundDescendant;
    void visitor(Element element) {
      if (foundDescendant != null) return;
      final Widget w = element.widget;
      if (w is Focus && w.focusNode != null && w.focusNode!.canRequestFocus) {
        foundDescendant = w.focusNode;
        return;
      }
      element.visitChildren(visitor);
    }

    field.context.visitChildElements(visitor);
    return foundDescendant;
  }
}
