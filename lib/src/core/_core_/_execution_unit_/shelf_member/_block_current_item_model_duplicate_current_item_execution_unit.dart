part of '../../core.dart';

@_ExecutionUnitClassAnnotation()
class _BlockCurrentItemModelDuplicateCurrentItemExecutionUnit<
        ID extends Comparable, //
        ITEM extends Identifiable<ID>,
        ITEM_DETAIL extends Identifiable<ID>>
    extends _ShelfMemberResultedExecutionUnit<
        BlockDuplicateItemResult<ID, ITEM, ITEM_DETAIL>> {
  final XBlockCurrentItemModel<ID, ITEM, ITEM_DETAIL> xBlockCurrentItemModel;

  @override
  final BlockCurrentItemModelDuplicateCurrentItemIntent<ID, ITEM, ITEM_DETAIL>
      executionIntent;

  _BlockCurrentItemModelDuplicateCurrentItemExecutionUnit({
    required this.xBlockCurrentItemModel,
    required this.executionIntent,
  }) : super(
          executionUnitType: ExecutionUnitType.blockDuplicateCurrentItem,
          executionIntent: executionIntent,
        );

  @override
  XShelf get xShelf => xBlockCurrentItemModel.xBlock.xShelf;

  @override
  int get xModuleId => xBlockCurrentItemModel.xBlock.xModuleId;

  @override
  Shelf get shelf => xBlockCurrentItemModel.blockCurrentItemModel.shelf;

  @override
  BlockCurrentItemModel get owner =>
      xBlockCurrentItemModel.blockCurrentItemModel;

  @override
  String getObjectName() {
    return xBlockCurrentItemModel.blockCurrentItemModel.name;
  }
}
