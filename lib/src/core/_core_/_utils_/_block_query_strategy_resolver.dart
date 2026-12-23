part of '../core.dart';

/// Centralized strategy resolver calculating execution plans and target ID sets
/// for a [Block] based on its current [BlockDataState], query mode, UI context,
/// and execution hints.
class BlockQueryStrategyResolver {
  /// Resolves the exact query execution plan for a given [block].
  static BlockQueryPlan<ID> resolveQueryPlan<ID extends Comparable>({
    required Block<
            ID, //
            Identifiable<ID>,
            Identifiable<ID>,
            FilterCriteria>
        block,
    required DebugBlockSyncSessionState<ID>? syncSessionState,
    required QueryHint queryHint,
    required bool provideItemsContext,
  }) {
    return resolveQueryPlanInternal<ID>(
      dataState: block.dataState,
      nativeQueryMode: block.effectiveConfig.nativeQueryMode,
      itemIds: block.items.map((i) => i.id).toList(),
      config: block.effectiveConfig,
      syncSessionState: syncSessionState,
      queryHint: queryHint,
      provideItemsContext: provideItemsContext,
    );
  }

  /// Resolves the exact query execution plan using explicit runtime parameters.
  static BlockQueryPlan<ID> resolveQueryPlanInternal<ID extends Comparable>({
    required BlockDataState dataState,
    required BlockNativeQueryMode nativeQueryMode,
    required List<ID> itemIds,
    required BlockEffectiveConfig config,
    required DebugBlockSyncSessionState<ID>? syncSessionState,
    required QueryHint queryHint,
    required bool provideItemsContext,
  }) {
    // -------------------------------------------------------------------------
    // 1. UNINITIALIZED STATE (BlockDataStateNone): Skip execution
    // -------------------------------------------------------------------------
    if (dataState.isNone) {
      return const BlockQueryPlan.none(
        reason: 'Block dataState is none (uninitialized context).',
      );
    }

    // -------------------------------------------------------------------------
    // 2. EVALUATE EFFECTIVE FORCE RE-QUERY DEMAND
    // -------------------------------------------------------------------------
    final bool effectiveForce = queryHint == QueryHint.force ||
        (provideItemsContext &&
            (dataState.isPending || dataState.isLoadedStale));

    if (!effectiveForce) {
      return BlockQueryPlan.none(
        reason:
            'No query demand (queryHint=${queryHint.name}, provideItemsContext=$provideItemsContext, dataState=${dataState.toBriefInfo()}).',
      );
    }

    // -------------------------------------------------------------------------
    // 3. EXPLICIT FETCH / COLD QUERY (syncSessionState == null)
    // -------------------------------------------------------------------------
    if (syncSessionState == null) {
      return const BlockQueryPlan(
        action: BlockResolvedQueryAction.performQuery,
        viewportSyncStrategy: BlockViewportSyncStrategy.nativeQuery,
        reason:
            'No sync session attached (explicit or cold query) -> run nativeQuery.',
      );
    }

    final BlockViewportSyncConfig syncConfig = config.viewportSyncConfig;

    // -------------------------------------------------------------------------
    // 4. PENDING STATE (Cold Query with Prior Accumulated Events)
    // -------------------------------------------------------------------------
    if (dataState.isPending) {
      if (nativeQueryMode == BlockNativeQueryMode.fullQuery) {
        return const BlockQueryPlan(
          action: BlockResolvedQueryAction.performQuery,
          viewportSyncStrategy: BlockViewportSyncStrategy.nativeQuery,
          reason:
              'Block is pending in fullQuery mode -> run nativeQuery to load baseline.',
        );
      }

      final Set<ID> accumulatedEffectedIds =
          syncSessionState.getEffectedItemIds();

      if (accumulatedEffectedIds.isEmpty) {
        return const BlockQueryPlan(
          action: BlockResolvedQueryAction.performQuery,
          viewportSyncStrategy: BlockViewportSyncStrategy.nativeQuery,
          reason:
              'Block is pending in pageableQuery mode with no effected item IDs -> run nativeQuery.',
        );
      } else {
        return BlockQueryPlan(
          action: BlockResolvedQueryAction.performQueryByItemIds,
          viewportSyncStrategy: BlockViewportSyncStrategy.effectedItemIdsQuery,
          targetItemIds: accumulatedEffectedIds,
          reason:
              'Block is pending in pageableQuery mode with ${accumulatedEffectedIds.length} effected item ID(s) -> query by IDs.',
        );
      }
    }

    // -------------------------------------------------------------------------
    // 5. LOADED STATE (Event-Driven Re-query / Viewport Reconcile)
    // -------------------------------------------------------------------------
    if (dataState.isLoaded) {
      final List<BlockReceivedEventInfo<ID>> receivedEvents =
          syncSessionState.receivedEventInfos;

      final BlockViewportSyncStrategy? resolvedStrategy =
          BlockViewportSyncStrategy.resolveViewportSyncStrategy(
        nativeQueryMode: nativeQueryMode,
        syncConfig: syncConfig,
        receivedEventInfos: receivedEvents,
      );

      switch (resolvedStrategy) {
        case null:
        case BlockViewportSyncStrategy.nativeQuery:
          return BlockQueryPlan(
            action: BlockResolvedQueryAction.performQuery,
            viewportSyncStrategy: BlockViewportSyncStrategy.nativeQuery,
            reason:
                'Resolved strategy is ${resolvedStrategy?.name ?? 'null'} -> run nativeQuery.',
          );

        case BlockViewportSyncStrategy.effectedItemIdsQuery:
          final Set<ID> effectedIds = syncSessionState.getEffectedItemIds();

          if (effectedIds.isEmpty) {
            return const BlockQueryPlan.none(
              reason:
                  'Resolved strategy is effectedItemIdsQuery, but effectedItemIds is empty -> skip query to preserve viewport.',
            );
          }

          return BlockQueryPlan(
            action: BlockResolvedQueryAction.performQueryByItemIds,
            viewportSyncStrategy:
                BlockViewportSyncStrategy.effectedItemIdsQuery,
            targetItemIds: effectedIds,
            reason:
                'Resolved strategy is effectedItemIdsQuery -> query ${effectedIds.length} effected item ID(s).',
          );

        case BlockViewportSyncStrategy.effectedAndViewportItemIdsQuery:
          final List<ID> currentBlockItemIds = itemIds;
          final Set<ID> performQueryIds =
              syncSessionState.getPerformQueryItemIds(currentBlockItemIds);

          if (performQueryIds.isEmpty) {
            return const BlockQueryPlan(
              action: BlockResolvedQueryAction.performQuery,
              viewportSyncStrategy: BlockViewportSyncStrategy.nativeQuery,
              reason:
                  'Resolved strategy is effectedAndViewportItemIdsQuery, but combined ID pool is empty -> fallback to nativeQuery.',
            );
          }

          return BlockQueryPlan(
            action: BlockResolvedQueryAction.performQueryByItemIds,
            viewportSyncStrategy:
                BlockViewportSyncStrategy.effectedAndViewportItemIdsQuery,
            targetItemIds: performQueryIds,
            reason:
                'Resolved strategy is effectedAndViewportItemIdsQuery -> query ${performQueryIds.length} combined ID(s).',
          );
      }
    }

    return BlockQueryPlan.none(
      reason: 'Unhandled dataState: ${dataState.toBriefInfo()}.',
    );
  }
}
