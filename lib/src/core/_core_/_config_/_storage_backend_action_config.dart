part of '../core.dart';


/// Configuration defining how a [StorageBackendAction] broadcasts its
/// system-wide mutation events across active shelves.
class StorageBackendActionConfig {
  /// Representative entity types affected by this action.
  /// Any observing [Block] or [Scalar] matching their [ProjectionFamily]
  /// groups will be notified.
  final List<Type> broadcastEvents;

  /// Domain tags controlling which shelves can accept this action's events.
  ///
  /// Defaults to `const {'*'}` (wildcard broadcaster). Set to `const {}` to
  /// prevent broadcasting entirely, or specify tags such as `{'sales'}` to
  /// target shelves whose `reactionTags` match.
  final Set<String> broadcastTags;

  const StorageBackendActionConfig({
    this.broadcastEvents = const [],
    this.broadcastTags = const {'*'},
  });
}