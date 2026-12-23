part of '../core.dart';

/// Declares how a [Scalar] reacts to mutation events matching any member
/// of the [ProjectionFamily] groups represented by [ofTypes].
class ScalarEventReaction {
  /// Representative data types whose registered [ProjectionFamily] groups
  /// will trigger this reaction.
  final Set<Type> ofTypes;

  /// Scope/granularity at which the owning [Scalar] reacts.
  /// Defaults to [ScalarReactionLevel.scalar].
  final ScalarReactionLevel reactionLevel;

  /// Origin filter indicating whether this reaction listens to internal events,
  /// external events, or both.
  final EventOrigin eventOrigin;

  /// Reacts to the union of all [ProjectionFamily] groups containing any type
  /// in [ofTypes].
  ScalarEventReaction.forProjections({
    required Iterable<Type> ofTypes,
    this.reactionLevel = ScalarReactionLevel.scalar,
    this.eventOrigin = EventOrigin.any,
  }) : ofTypes = Set.unmodifiable(ofTypes);
}
