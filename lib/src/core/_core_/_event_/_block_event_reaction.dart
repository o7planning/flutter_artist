part of '../core.dart';

/// Declares how a [Block] reacts to mutation events matching any member
/// of the [ProjectionFamily] groups represented by [ofTypes].
class BlockEventReaction {
  /// Representative data types whose registered [ProjectionFamily] groups
  /// will trigger this reaction.
  final Set<Type> ofTypes;

  /// Scope/granularity at which the owning [Block] reacts.
  final BlockReactionLevel reactionLevel;

  /// Origin filter indicating whether this reaction listens to internal events,
  /// external events, or both.
  final EventOrigin eventOrigin;

  /// Reacts to the union of all [ProjectionFamily] groups containing any type
  /// in [ofTypes].
  BlockEventReaction.forProjections({
    required Iterable<Type> ofTypes,
    required this.reactionLevel,
    this.eventOrigin = EventOrigin.any,
  }) : ofTypes = Set.unmodifiable(ofTypes);
}
