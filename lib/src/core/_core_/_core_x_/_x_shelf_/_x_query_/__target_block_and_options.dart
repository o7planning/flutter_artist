part of '../../../core.dart';

class TargetBlockAndOptions {
  final Block block;
  final QueryType queryType;
  final ListUpdateStrategy? listUpdateStrategy;
  final SuggestedSelection<dynamic>? suggestedSelection;
  final BlockViewContextAvailability viewContextAvailability;
  final Pageable? pageable;

  TargetBlockAndOptions({
    required this.block,
    required this.queryType,
    required this.listUpdateStrategy,
    required this.suggestedSelection,
    this.viewContextAvailability =
        BlockViewContextAvailability.assumeItemsContextAvailable,
    required this.pageable,
  });
}