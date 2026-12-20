part of '../../core.dart';


class _FilterPanelBuilder extends _ContextProviderView {
  final FilterModel filterModel;
  final Widget Function() build;

  @override
  final FilterPanelConfig config;

  const _FilterPanelBuilder({
    required super.ownerClassInstance,
    required super.description,
    required this.filterModel,
    required this.build,
    required FilterPanelConfig? config,
    super.key,
  }) : config = config ?? const FilterPanelConfig();

  @override
  State<StatefulWidget> createState() {
    return _FilterPanelBuilderState();
  }
}

class _FilterPanelBuilderState
    extends _ContextProviderViewState<_FilterPanelBuilder> {
  GlobalKey<FormBuilderState> formKey = GlobalKey<FormBuilderState>();

  Map<String, dynamic> _lastObservedValues = {};
  bool _hasObservedSnapshot = false;

  List<_ForbiddenOnChangedField> _forbiddenOnChangedFields = const [];
  String? _lastViolationReportSignature;

  _ForbiddenOnChangedContext get _guardContext =>
      _ForbiddenOnChangedContext.forFilterPanel(
        filterModel: widget.filterModel,
      );

  @override
  ContextProviderViewType get type => ContextProviderViewType.filter;

  @override
  Shelf? _getRelatedModule() {
    return widget.filterModel.shelf;
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.filterPanel;
  }

  @override
  String getUnitName() {
    return widget.filterModel.name;
  }

  @override
  String getWidgetOwnerClassName() {
    return getClassName(widget.filterModel);
  }

  @override
  FilterModel? get featureModel => widget.filterModel;

  @override
  BlockViewContext? get blockViewContext => widget.config.blockViewContext;

  @override
  ScalarViewContext? get scalarContextType => widget.config.scalarViewContext;

  @override
  ProzessViewContext? get prozessViewContext => null;

  @override
  StageViewContext? get stageViewContext => null;

  @override
  TaskViewContext? get taskViewContext => null;

  @override
  LovViewContext? get lovViewContext => null;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_handleGlobalFocusChanged);
  }

  @override
  void didUpdateWidget(covariant _FilterPanelBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.filterModel, widget.filterModel)) {
      oldWidget.filterModel._cancelPendingTextFieldDebounce(owner: this);
      _forbiddenOnChangedFields = const [];
      _lastViolationReportSignature = null;
      _lastObservedValues = {};
      _hasObservedSnapshot = false;
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    widget.filterModel._cancelPendingTextFieldDebounce(owner: this);
    // Allow Hot Reload to restore the FormBuilder immediately so fixing
    // field-level callbacks can be verified without a full page refresh.
    _forbiddenOnChangedFields = const [];
    _lastViolationReportSignature = null;
    _lastObservedValues = {};
    _hasObservedSnapshot = false;
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_handleGlobalFocusChanged);
    widget.filterModel._cancelPendingTextFieldDebounce(owner: this);
    super.dispose();
  }

  @override
  void setBuildingState({required bool isBuilding}) {
    widget.filterModel.ui._setFilterPanelBuildingState(
      widgetState: this,
      isBuilding: isBuilding,
    );
  }

  @override
  void addWidgetState({required bool isVisible}) {
    widget.filterModel.ui._addFilterPanelWidgetState(
      widgetState: this,
      isVisible: isVisible,
    );
  }

  @override
  void removeWidgetState() {
    widget.filterModel.ui._removeFilterPanelWidgetState(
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
    widget.filterModel._afterBuildFilterPanel();
  }

  void _syncObservedSnapshotFromForm() {
    final FormBuilderState? state = formKey.currentState;
    if (state == null) return;
    _lastObservedValues = Map<String, dynamic>.from(state.instantValue);
    _hasObservedSnapshot = true;
  }

  _OnChangedFieldMeta _resolveFieldMeta(String tildeCriterionName) {
    final TildeFilterCriterionModel? criterionModel = widget.filterModel
        .filterModelStructure._allCriterionModelMapX[tildeCriterionName];

    if (criterionModel is OptTildeFilterCriterionModel) {
      final String baseType =
      getTypeNameWithoutGenerics(criterionModel.dataType);
      return _OnChangedFieldMeta(
        kind: _OnChangedFieldKind.opt,
        castTypeName: criterionModel.selectionMode == OptSelectionMode.multi
            ? 'List<$baseType>?'
            : '$baseType?',
      );
    }

    if (criterionModel is PlainTildeFilterCriterionModel) {
      final String baseType =
      getTypeNameWithoutGenerics(criterionModel.dataType);
      return _OnChangedFieldMeta(
        kind: _OnChangedFieldKind.plain,
        castTypeName:
        criterionModel.isMulti ? 'List<$baseType>?' : '$baseType?',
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

    widget.filterModel._cancelPendingTextFieldDebounce(owner: this);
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
    widget.filterModel._flushPendingTextFieldIfLeft(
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

  Rect? _resolveActiveFieldGlobalRect(String tildeCriterionName) {
    if (!mounted) return null;
    final FormBuilderFieldState<dynamic, dynamic>? fieldState =
    formKey.currentState?.fields[tildeCriterionName];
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

  String? _detectChangedTildeName(Map<String, dynamic> currentValues) {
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

  @_FilterPanelChangeAnnotation()
  Future<void> _onChanged() async {
    if (_forbiddenOnChangedFields.isNotEmpty) {
      return;
    }
    if (FlutterArtist._lockAddMoreQuery ||
        widget.filterModel.lockAddMoreQuery) {
      _syncObservedSnapshotFromForm();
      return;
    }
    final bool isBuilding = widget.filterModel.ui._isWidgetStateBuilding(
      widgetState: this,
    );
    if (isBuilding) {
      return;
    }

    final FormBuilderState? state = formKey.currentState;
    if (state == null) return;

    final Map<String, dynamic> instantValues =
    Map<String, dynamic>.from(state.instantValue);
    final String? changedTildeName = _detectChangedTildeName(instantValues);
    _lastObservedValues = instantValues;
    _hasObservedSnapshot = true;

    if (changedTildeName == null) {
      return;
    }

    final FormBuilderFieldState<dynamic, dynamic>? changedField =
    state.fields[changedTildeName];
    final bool isTextInput =
        changedField != null && _isFieldEditableText(changedField);

    await widget.filterModel._handleFilterPanelFieldChanged(
      owner: this,
      changedTildeCriterionName: changedTildeName,
      isTextInput: isTextInput,
      formKeyInstantValuesInUI: instantValues,
      resolveAllowedCutoutRect: isTextInput
          ? () => _resolveActiveFieldGlobalRect(changedTildeName)
          : null,
    );
  }

  @override
  @_FilterPanelChangeAnnotation()
  Widget buildContent(BuildContext context) {
    widget.filterModel.ui._setFilterPanelBuildingState(
      widgetState: this,
      isBuilding: true,
    );
    if (_forbiddenOnChangedFields.isNotEmpty) {
      return _ForbiddenOnChangedBanner(
        guardContext: _guardContext,
        violations: _forbiddenOnChangedFields,
      );
    }
    return _buildFormBuilder(context);
  }

  @override
  String getDebugLabel() {
    return "FilterPanel(${widget.filterModel.name})";
  }

  @override
  bool hasError() {
    // Suppress the floating quick-suggestion bubble while locked so it never
    // overlaps the `details` link on compact single-field FilterPanels.
    if (_forbiddenOnChangedFields.isNotEmpty) {
      return false;
    }
    return widget.filterModel.hasError;
  }

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
      BuildContext context,
      ) {
    return [
      QuickSuggestionBarUtils.createFilterModelErrorButton(
        context,
        widget.filterModel,
      ),
      QuickSuggestionBarUtils.createFilterModelRequeryButton(
        context,
        widget.filterModel,
      ),
    ];
  }

  Widget _buildFormBuilder(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        // Block stray non-navigation typing after Tab/Shift+Tab/Ctrl+` sealed the cutout.
        if (widget.filterModel._isSealedFieldFlushActive &&
            event is KeyDownEvent) {
          return KeyEventResult.handled;
        }

        // 1. Handle Filter Mnemonic Shortcuts
        final mnemonicResult = _FilterMnemonicHandler.handleKeyEvent(
          context: context,
          filterModel: widget.filterModel,
          screenNavigationContext: widget.config.screenNavigationContext,
          event: event,
        );
        if (mnemonicResult == KeyEventResult.handled) {
          return KeyEventResult.handled;
        }

        // 2. Handle custom Tab / Shift+Tab navigation (including seal-flush-jump)
        final navResult = _FocusNavDispatcher.handleFilterKeyEvent(
          context: context,
          node: node,
          event: event,
          filterModel: widget.filterModel,
          formState: formKey.currentState,
          isCircular: widget.config.circularFocusTraversal,
        );
        if (navResult == KeyEventResult.handled) {
          return KeyEventResult.handled;
        }

        // 3. Prevent Enter on single-line filter inputs from unfocusing the FilterPanel
        final enterGuardResult =
        FormFocusTraversalUtils.preventSingleLineEnterUnfocus(event);
        if (enterGuardResult == KeyEventResult.handled) {
          return KeyEventResult.handled;
        }

        // 4. Fallback: Circular focus traversal within this FilterPanel when idle
        return FormFocusTraversalUtils.handleFormTabTraversal(
          context: context,
          node: node,
          event: event,
          isCircular: widget.config.circularFocusTraversal,
        );
      },
      child: FormBuilder(
        key: formKey,
        initialValue: widget.filterModel._initialValuesForFilterPanel(),
        onChanged: _onChanged,
        child: AbsorbPointer(
          absorbing: !widget.filterModel.isEnabled(),
          child: widget.build(),
        ),
      ),
    );
  }

  @override
  void checkAndFreeMemory() {
    FlutterArtist.storage._checkToRemoveShelf(widget.filterModel.shelf);
  }
}