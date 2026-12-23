part of '../core.dart';

/// Result object holding the resolved query strategy, target item IDs,
/// and a concise explanation of why the plan was chosen.
class BlockQueryPlan<ID extends Comparable> {
  /// The resolved action to be executed by the Block runner.
  final BlockResolvedQueryAction? action;

  /// The resolved viewport synchronization strategy.
  final BlockViewportSyncStrategy? viewportSyncStrategy;

  /// Target item IDs to be queried when [action] is [BlockResolvedQueryAction.performQueryByItemIds].
  final Set<ID> targetItemIds;

  /// Short human-readable explanation of why this query plan was resolved.
  final String reason;

  const BlockQueryPlan({
    required this.action,
    this.viewportSyncStrategy,
    this.targetItemIds = const {},
    required this.reason,
  });

  const BlockQueryPlan.none({
    required this.reason,
  })  : action = null,
        viewportSyncStrategy = null,
        targetItemIds = const {};
}
