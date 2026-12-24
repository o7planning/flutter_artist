part of '../__precheck.dart';

enum BlockItemDuplicatePrecheck implements Precheck {
  busy(
    precheckCode: PrecheckCode.busy,
    message: "Cannot duplicate item.",
    details: ["The system executor is currently busy. Please wait."],
  ),
  noForm(
    precheckCode: PrecheckCode.noForm,
    message: "Cannot duplicate item.",
    details: ["No form model is configured for this block."],
  ),
  noTarget(
    precheckCode: PrecheckCode.noTarget,
    message: "Cannot duplicate item.",
    details: ["There is no active current item to duplicate."],
  ),
  blockInNoneState(
    precheckCode: PrecheckCode.blockInNoneState,
    message: "Cannot duplicate item.",
    details: ["The block has not been initialized or loaded yet."],
  ),
  blockInPendingState(
    precheckCode: PrecheckCode.blockInPendingState,
    message: "Cannot duplicate item.",
    details: ["The block is currently in a 'pending' state."],
  ),
  blockInStaleState(
    precheckCode: PrecheckCode.blockInStaleState,
    message: "Cannot duplicate item.",
    details: ["The block data is outdated. Please refresh before duplicating."],
  ),
  shelfNotFresh(
    precheckCode: PrecheckCode.blockInStaleState,
    message: "Cannot duplicate item.",
    details: ["Another block or scalar in this shelf is not in a fresh state."],
  ),
  notAllowed(
    precheckCode: PrecheckCode.notAllowed,
    message: "Not allowed to duplicate item.",
    details: ["Application business rules do not allow creating a new item."],
  ),
  checkAllowMethodError(
    precheckCode: PrecheckCode.checkAllowMethodError,
    message: "Not allowed to duplicate item.",
    details: ["An error occurred during the duplicate permission check."],
  );

  @override
  final PrecheckCode precheckCode;

  @override
  final String message;

  @override
  final List<String>? details;

  const BlockItemDuplicatePrecheck({
    required this.precheckCode,
    required this.message,
    required this.details,
  });
}
