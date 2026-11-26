part of '../../core.dart';

enum LovExecutionAction {
  none,
  query,
  clearItems,
}

class LovNextUnitInput {
  final LovDataState dataState;
  final LovExecutionIntent? currentIntent;
  final QueryHint queryHint;
  final bool isVisible;
  final bool queried;
  final String modelName;

  const LovNextUnitInput({
    required this.dataState,
    required this.currentIntent,
    required this.queryHint,
    required this.isVisible,
    required this.queried,
    required this.modelName,
  });
}

class LovNextUnitOutput {
  final LovExecutionAction action;
  final MissingIntentType? missingIntent;
  final bool preserveCurrentIntent;
  final String debugInfo;

  const LovNextUnitOutput({
    required this.action,
    this.missingIntent,
    this.preserveCurrentIntent = false,
    required this.debugInfo,
  });
}

class LovExecutionCalculator {
  static LovNextUnitOutput calculate(LovNextUnitInput input) {
    final state = input.dataState;
    final intent = input.currentIntent;
    final hint = input.queryHint;

    String buildInfo(String branch) {
      return "$branch, ${input.modelName}, _executionIntent: $intent, "
          "dataState: ${state.toBriefInfo()}, "
          "queryHint: $hint, isVisibleX: ${input.isVisible}";
    }

    // =========================================================================
    // 1. DATA STATE = PENDING
    // =========================================================================
    if (state.isPending) {
      final bool shouldQuery =
          (hint == QueryHint.force || input.isVisible) && !input.queried;
      if (shouldQuery) {
        final bool isQueryIntent = intent is LovQueryIntent;
        return LovNextUnitOutput(
          action: LovExecutionAction.query,
          missingIntent:
              isQueryIntent ? null : MissingIntentType.dataLoadOrQuery,
          preserveCurrentIntent: !isQueryIntent && intent != null,
          debugInfo: buildInfo("LovModel (1.1)"),
        );
      } else {
        return LovNextUnitOutput(
          action: LovExecutionAction.none,
          debugInfo: buildInfo("LovModel (1.2)"),
        );
      }
    }

    // =========================================================================
    // 2. DATA STATE = STALE
    // =========================================================================
    else if (state.isLoadedStale) {
      final bool shouldQuery =
          (hint == QueryHint.force || input.isVisible) && !input.queried;
      if (shouldQuery) {
        final bool isQueryIntent = intent is LovQueryIntent;
        return LovNextUnitOutput(
          action: LovExecutionAction.query,
          missingIntent:
              isQueryIntent ? null : MissingIntentType.dataLoadOrQuery,
          preserveCurrentIntent: !isQueryIntent && intent != null,
          debugInfo: buildInfo("LovModel (2.1)"),
        );
      } else {
        return LovNextUnitOutput(
          action: LovExecutionAction.none,
          debugInfo: buildInfo("LovModel (2.2)"),
        );
      }
    }

    // =========================================================================
    // 3. DATA STATE = FRESH
    // =========================================================================
    else if (state.isLoadedFresh) {
      // 3.0. Intercept terminal Done intent
      if (intent is LovDoneIntent) {
        return LovNextUnitOutput(
          action: LovExecutionAction.none,
          debugInfo: buildInfo("LovModel (3.0)"),
        );
      }

      // 3.1. Force re-query explicitly requested
      if (hint == QueryHint.force) {
        final bool isQueryIntent = intent is LovQueryIntent;
        return LovNextUnitOutput(
          action: LovExecutionAction.query,
          missingIntent:
              isQueryIntent ? null : MissingIntentType.dataLoadOrQuery,
          preserveCurrentIntent: !isQueryIntent && intent != null,
          debugInfo: buildInfo("LovModel (3.1)"),
        );
      }

      // 3.2. Handle active execution intents
      if (intent != null) {
        if (intent is LovDoneIntent) {
          return LovNextUnitOutput(
            action: LovExecutionAction.none,
            debugInfo: buildInfo("LovModel (3.2.1)"),
          );
        } else if (intent is LovNullIntent) {
          return LovNextUnitOutput(
            action: LovExecutionAction.none,
            debugInfo: buildInfo("LovModel (3.2.2)"),
          );
        } else if (intent is LovQueryIntent) {
          return LovNextUnitOutput(
            action: LovExecutionAction.query,
            debugInfo: buildInfo("LovModel (3.2.3)"),
          );
        } else if (intent is LovClearItemsIntent) {
          return LovNextUnitOutput(
            action: LovExecutionAction.clearItems,
            debugInfo: buildInfo("LovModel (3.2.4)"),
          );
        } else {
          return LovNextUnitOutput(
            action: LovExecutionAction.none,
            debugInfo: buildInfo("LovModel (3.2.5)"),
          );
        }
      }

      // 3.3. Idle state when dataset is fresh and no LOV-level intent is active
      return LovNextUnitOutput(
        action: LovExecutionAction.none,
        debugInfo: buildInfo("LovModel (3.3)"),
      );
    }

    // =========================================================================
    // 4. UNHANDLED / FALLTHROUGH STATE
    // =========================================================================
    return LovNextUnitOutput(
      action: LovExecutionAction.none,
      debugInfo: buildInfo("LovModel (4.1)"),
    );
  }
}
