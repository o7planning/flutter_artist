part of '_enums.dart';

enum ContextProviderViewType {
  lovItemsView(
    name: "Lov",
    iconData: FaIconConstants.lovIconData,
  ),
  pagination(
    name: "Pagination",
    iconData: FaIconConstants.paginationIconData,
  ),
  filter(
    name: "FilterModel",
    iconData: FaIconConstants.filterModelIconData,
  ),
  sort(
    name: "SortModel",
    iconData: FaIconConstants.sortModelIconData,
  ),
  controlBar(
    name: "ControlBar",
    iconData: FaIconConstants.blockControlBarIconData,
  ),
  customControlBar(
    name: "CustomControlBar",
    iconData: FaIconConstants.blockCustomControlBarIconData,
  ),
  form(
    name: "FormModel",
    iconData: FaIconConstants.formModelIconData,
  ),
  activityV1Section(
    name: "ActivityFragment",
    iconData: FaIconConstants.activityFragmentIconData,
  ),
  blockSection(
    name: "BlockFragment",
    iconData: FaIconConstants.blockFragmentIconData,
  ),
  blockItemDetailView(
    name: "BlockItemDetailView",
    iconData: FaIconConstants.blockFragmentIconData,
  ),
  blockItemsView(
    name: "BlockItemsView",
    iconData: FaIconConstants.blockItemsViewIconData,
  ),
  shelfFragment(
    name: "ShelfFragment",
    iconData: FaIconConstants.shelfFragmentIconData,
  ),
  blockControlButton(
    name: "ControlButton",
    iconData: FaIconConstants.blockControlButtonIconData,
  ),
  scalarControlButton(
    name: "Scalar Control Button",
    iconData: FaIconConstants.scalarControlButtonIconData,
  ),
  //
  scalarSection(
    name: "ScalarFragment",
    iconData: FaIconConstants.scalarFragmentIconData,
  ),
  scalarValueView(
    name: "ScalarValue",
    iconData: FaIconConstants.scalarFragmentIconData,
  ),
  loggedInUser(
    name: "LoggedInUser",
    iconData: FaIconConstants.loggedUserIconData,
  ),
  //
  executionProgressView(
    name: "Execution Progress View",
    iconData: FaIconConstants.executionProgressViewIconData,
  ),
  prozessView(
    name: "Prozess View",
    iconData: FaIconConstants.prozessViewIconData,
  ),
  prozessStageViewSwitcher(
    name: "Prozess Stages Switch View",
    iconData: FaIconConstants.prozessViewIconData,
  ),
  stageView(
    name: "Stage View",
    iconData: FaIconConstants.stageViewIconData,
  ),
  taskView(
    name: "Task View",
    iconData: FaIconConstants.taskViewIconData,
  ),
  lovSelectedItemsBar(
    name: "Lov Selected Items Bar",
    iconData: FaIconConstants.lovSelectedItemsBarIconData,
  );

  final String name;
  final IconData iconData;

  const ContextProviderViewType({required this.name, required this.iconData});
}
