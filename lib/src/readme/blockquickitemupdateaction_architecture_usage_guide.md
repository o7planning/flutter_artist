# FlutterArtist — `BlockQuickItemUpdateAction` Architecture & Usage Guide

`BlockQuickItemUpdateAction` lets you update a single existing item on a `Block` **without needing a `FormModel`**—ideal for inline row toggles (e.g., VIP checkbox in a table), quick-edit modal dialogs, or single-field updates.

---

## 1. When to Use `BlockQuickItemUpdateAction`

- Updating one or a few fields of an item directly from a `ListView` / `FaDaviTable` row (e.g., toggling a `Checkbox` or `Switch`).
- Submitting a lightweight edit dialog (e.g., renaming a code) without switching the entire `Block` into `FormMode.edit`.
- You still want `FlutterArtist` to handle prechecks (`isActionLocked`, `isAllowed()`, `errorIfItemNotInTheBlock`), confirmation dialogs, error handling, `convertItemDetailToItem()`, `needToKeepItemInList()`, and event broadcasting automatically.

---

## 2. Class Contract & `ActionKind` Design

```dart
abstract class BlockQuickItemUpdateAction<
    ID extends Comparable, //
    ITEM extends Identifiable<ID>,
    ITEM_DETAIL extends Identifiable<ID>> extends Action {
  final BlockQuickItemUpdateActionConfig config;
  final ITEM item;

  const BlockQuickItemUpdateAction({
    required this.item,
    required this.config,
    required super.needToConfirm,
    required super.actionInfo,
  });

  @override
  ActionKind get actionKind => ActionKind.update;

  Future<ApiResult<ITEM_DETAIL>> performQuickUpdateItem({
    required Object? parentBlockItem,
  });

  @OverridableMethodAnnotation()
  bool isAllowed({
    required Object? parentBlockItem,
  }) {
    return true;
  }
}

class BlockQuickItemUpdateActionConfig {
  final bool errorIfItemNotInTheBlock;

  BlockQuickItemUpdateActionConfig({required this.errorIfItemNotInTheBlock});
}
```

### Key Members

| Member | Required / Optional | Description |
| :--- | :--- | :--- |
| `item` | Required | Target `ITEM` instance being updated. |
| `config` | Required | `BlockQuickItemUpdateActionConfig(errorIfItemNotInTheBlock: ...)` controlling whether updating an item absent from `block.items` fails precheck. |
| `needToConfirm` | Required (`super`) | If `true`, shows a confirmation dialog before executing. |
| `actionInfo` | Required (`super`) | Optional message details shown in the default confirmation dialog. |
| `actionKind` | Fixed (`ActionKind.update`) | Automatically set to `ActionKind.update` so confirmation dialogs display the appropriate icon and styling. *(Unlike `BlockBackendAction` and `StorageBackendAction`, which declare `actionKind` as abstract to force explicit overrides.)* |
| `performQuickUpdateItem({required Object? parentBlockItem})` | Required override | Performs the remote API update and returns `ApiResult<ITEM_DETAIL>`. |
| `isAllowed({required Object? parentBlockItem})` | Optional override | Business rule guard evaluated during `checkBeforeQuickUpdateItem()`. Defaults to `true`. |
| `createCustomConfirmation()` | Required override (from `Action`) | Return a custom confirmation builder, or `null` to use `defaultConfirmation()`. |

---

## 3. Execution Lifecycle

When you call:

```dart
final BlockQuickItemUpdateResult<ID, ITEM, ITEM_DETAIL> result =
    await block.executeQuickItemUpdateAction(action: updateAction);
```

`Block` runs the following sequence:

1. **Precheck (`checkBeforeQuickUpdateItem`):** Verifies `!FlutterArtist.isActionLocked`, block data state readiness, item presence (when `config.errorIfItemNotInTheBlock == true`), and `action.isAllowed(parentBlockItem: parent?.currentItem)`.
2. **Confirmation (if `needToConfirm == true`):** Shows `createCustomConfirmation()` if provided, otherwise `defaultConfirmation()`. Returns `BlockQuickItemUpdatePrecheck.cancelled` if the user declines.
3. **Queue Dispatch (`_unitQuickUpdateItem`):** Calls `action.performQuickUpdateItem(parentBlockItem: parent?.currentItem)`.
4. **Shared Save Pipeline (`_processSaveActionRestResult`):**
   - Displays error snackbars/logs if the API returned an error.
   - Shows the saved toast on success.
   - Broadcasts external shelf events (`EventType.update`).
   - Calls `needToKeepItemInList(...)`:
     - If `true`: converts `ITEM_DETAIL` -> `ITEM` via `convertItemDetailToItem()`, replaces the item in the list, updates `currentItem`, and reloads `formModel` (if attached).
     - If `false`: removes the item from the list and falls back to a sibling item if it was the active `currentItem`.
   - Broadcasts internal events via `_EventDispatcher.broadcastInternal(...)`.

---

## 4. Complete Examples (`Customer43a` & `Note42a`)

### 4.1. Define an Inline Toggle Action (`Customer43aVipUpdateAction`)

```dart
class Customer43aVipUpdateAction
    extends BlockQuickItemUpdateAction<int, CustomerInfo, CustomerData> {
  final bool vip;

  final _customerRestProvider = CustomerRestProvider();

  Customer43aVipUpdateAction({
    required super.item,
    required super.config,
    required this.vip,
    required super.needToConfirm,
    required super.actionInfo,
  });

  @override
  Future<ApiResult<CustomerData>> performQuickUpdateItem({
    required Object? parentBlockItem,
  }) async {
    return await _customerRestProvider.updateVip(customerId: item.id, vip: vip);
  }

  @override
  CustomConfirmation? createCustomConfirmation() {
    return null;
  }
}
```

Trigger from a `Checkbox` inside `FaDaviTable`:

```dart
final updateAction = Customer43aVipUpdateAction(
  item: customerInfo,
  config: BlockQuickItemUpdateActionConfig(errorIfItemNotInTheBlock: true),
  vip: vip,
  needToConfirm: true,
  actionInfo:
      'Update VIP to "$vip" for Customer:\n'
      '${customerInfo.code} - ${customerInfo.name}',
);

await block.executeQuickItemUpdateAction(action: updateAction);
```

### 4.2. Trigger from a Modal Dialog (`Customer43aCodeUpdateAction`)

```dart
final updateAction = Customer43aCodeUpdateAction(
  item: widget.customer,
  config: BlockQuickItemUpdateActionConfig(errorIfItemNotInTheBlock: true),
  code: customerCode,
  needToConfirm: false,
  actionInfo: "Update code for Customer:\n${widget.customer.name}",
);

final BlockQuickItemUpdateResult result = await widget.customer43aBlock
    .executeQuickItemUpdateAction(action: updateAction);

if (result.successForFirst && context.mounted) {
  Navigator.of(context).pop();
}
```

---

## 5. Related Precheck & Execution Methods on `Block`

- `checkBeforeQuickUpdateItem({required BlockQuickItemUpdateAction action, bool checkAllow = true})`
- `executeQuickItemUpdateAction({required BlockQuickItemUpdateAction action})`