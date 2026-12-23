# FlutterArtist — `BlockQuickItemCreationAction` Architecture & Usage Guide

`BlockQuickItemCreationAction` lets you create a new item on a `Block` **without needing a `FormModel`**—ideal for lightweight modal dialogs, floating action button (FAB) quick-create workflows, or one-click creation actions.

---

## 1. When to Use `BlockQuickItemCreationAction`

- Creating an item from a simple dialog (e.g., a quick note with title + content) without declaring a full `BlockFormModel` or `BlockFormView`.
- Triggering creation directly from a `FloatingActionButton`, toolbar button, or context menu.
- You still want `FlutterArtist` to handle prechecks (`isActionLocked`, `isAllowed()`), confirmation dialogs, error handling, `convertItemDetailToItem()`, `needToKeepItemInList()`, child block invalidation, and external/internal event broadcasting automatically.

---

## 2. Class Contract & `ActionKind` Design

```dart
abstract class BlockQuickItemCreationAction<
    ID extends Comparable, //
    ITEM extends Identifiable<ID>,
    ITEM_DETAIL extends Identifiable<ID>> extends Action {
  const BlockQuickItemCreationAction({
    required super.needToConfirm,
    required super.actionInfo,
  });

  @override
  ActionKind get actionKind => ActionKind.creation;

  Future<ApiResult<ITEM_DETAIL>> performQuickCreateItem({
    required Object? parentBlockItem,
  });

  @OverridableMethodAnnotation()
  bool isAllowed({
    required Object? parentBlockItem,
  }) {
    return true;
  }
}
```

### Key Members

| Member | Required / Optional | Description |
| :--- | :--- | :--- |
| `needToConfirm` | Required (`super`) | If `true`, displays a confirmation dialog before calling `performQuickCreateItem()`. |
| `actionInfo` | Required (`super`) | Optional message details shown in the default confirmation dialog. |
| `actionKind` | Fixed (`ActionKind.creation`) | Automatically set to `ActionKind.creation` so confirmation dialogs display the appropriate icon and styling. *(Unlike `BlockBackendAction` and `StorageBackendAction`, which declare `actionKind` as abstract to force explicit overrides.)* |
| `performQuickCreateItem({required Object? parentBlockItem})` | Required override | Performs the remote API call and returns `ApiResult<ITEM_DETAIL>`. |
| `isAllowed({required Object? parentBlockItem})` | Optional override | Business rule guard evaluated during `checkBeforeQuickCreateItem()`. Defaults to `true`. |
| `createCustomConfirmation()` | Required override (from `Action`) | Return a custom confirmation builder, or `null` to use `defaultConfirmation()`. |

---

## 3. Execution Lifecycle

When you call:

```dart
final BlockQuickItemCreationResult<ID, ITEM, ITEM_DETAIL> result =
    await block.executeQuickItemCreationAction(action: createAction);
```

`Block` runs the following sequence:

1. **Precheck (`checkBeforeQuickCreateItem`):** Verifies `!FlutterArtist.isActionLocked`, block data state readiness, and `action.isAllowed(parentBlockItem: parent?.currentItem)`.
2. **Confirmation (if `needToConfirm == true`):** Shows `createCustomConfirmation()` if provided, otherwise `defaultConfirmation()`. Returns `BlockQuickItemCreationPrecheck.cancelled` if the user declines.
3. **Queue Dispatch (`_unitQuickCreateItem`):** Calls `action.performQuickCreateItem(parentBlockItem: parent?.currentItem)`.
4. **Shared Save Pipeline (`_processSaveActionRestResult`):**
   - Displays error snackbars/logs if the API returned an error.
   - Shows the saved toast on success.
   - Broadcasts external shelf events (`EventType.creation`).
   - Calls `needToKeepItemInList(...)`:
     - If `true`: converts `ITEM_DETAIL` -> `ITEM` via `convertItemDetailToItem()`, inserts it into the list, sets it as `currentItem`, and clears child blocks to `pending`.
     - If `false`: skips adding it to the current list.
   - Broadcasts internal events via `_EventDispatcher.broadcastInternal(...)`.

---

## 4. Complete Example (`Note42a`)

### 4.1. Define the Action (`Note42aQuickItemCreationAction`)

```dart
class Note42aQuickItemCreationAction
    extends BlockQuickItemCreationAction<int, NoteInfo, NoteData> {
  final String title;
  final String content;

  final _noteRestProvider = NoteRestProvider();

  Note42aQuickItemCreationAction({
    required this.title,
    required this.content,
    required super.needToConfirm,
    required super.actionInfo,
  });

  @override
  Future<ApiResult<NoteData>> performQuickCreateItem({
    required Object? parentBlockItem,
  }) async {
    return await _noteRestProvider.quickCreateNote(
      title: title,
      content: content,
    );
  }

  @override
  CustomConfirmation? createCustomConfirmation() {
    return null;
  }
}
```

### 4.2. Trigger from a Dialog (`Note42aInputDialog`)

```dart
final createAction = Note42aQuickItemCreationAction(
  title: title,
  content: content,
  needToConfirm: false,
  actionInfo: 'Create a new note',
);

final BlockQuickItemCreationResult result = await widget.note42aBlock
    .executeQuickItemCreationAction(action: createAction);

if (result.successForFirst && context.mounted) {
  Navigator.of(context).pop();
}
```

---

## 5. Related Precheck & Execution Methods on `Block`

- `checkBeforeQuickCreateItem({required BlockQuickItemCreationAction action, bool checkAllow = true})`
- `executeQuickItemCreationAction({required BlockQuickItemCreationAction action})`