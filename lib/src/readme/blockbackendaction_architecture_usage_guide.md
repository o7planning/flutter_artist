# FlutterArtist — `BlockBackendAction` Architecture & Usage Guide

`BlockBackendAction` lets you execute bulk, custom, or side-effect-heavy backend mutations on a `Block`—such as creating multiple items at once, removing a relationship record, recalculating server-side totals, or triggering batch workflows—without relying on a `FormModel`.

Unlike `BlockQuickItemCreationAction` (which returns a single `ITEM_DETAIL` and inserts it directly into memory), `BlockBackendAction` returns a list of affected entity IDs (`ApiResult<ListData<ID>?>`) and delegates viewport synchronization to **`BlockViewportSyncStrategy`**.

---

## 1. When to Use `BlockBackendAction`

- Executing **multi-item or batch operations** (e.g., creating multiple `SystemLog` records or adding multiple `Contributor`s to a `Project`).
- Performing **custom server-side actions** that may mutate existing rows, generate hidden side-effect rows (discounts, taxes, totals), or delete records via a dedicated endpoint.
- You still want `FlutterArtist` to handle prechecks (`isActionLocked`, `isAllowed()`), confirmation dialogs (none, default, or custom), error handling, `_BlockSyncSessionState` tracking, and external/internal event broadcasting automatically.

---

## 2. Class Contract & `BlockBackendActionConfig`

```dart
abstract class BlockBackendAction<ID extends Comparable> extends Action {
  late final BlockBackendActionConfig _config;

  BlockBackendActionConfig get config => _config;

  BlockBackendAction({
    required super.needToConfirm,
    required super.actionInfo,
  }) {
    _config = defineActionConfig();
  }

  @override
  @OverridableMethodAnnotation()
  ActionKind get actionKind;

  BlockBackendActionConfig defineActionConfig();

  Future<ApiResult<ListData<ID>?>> performBackendOperation({
    required Object? parentBlockItem,
  });

  ID? suggestNewCurrentItemId({required List<ID> itemIds}) {
    return null;
  }

  @OverridableMethodAnnotation()
  bool isAllowed({
    required Object? parentBlockItem,
  }) {
    return true;
  }
}

class BlockBackendActionConfig {
  final BlockViewportSyncStrategy? syncStrategyOnFullQueryMode;
  final BlockViewportSyncStrategy? syncStrategyOnPageableQueryMode;
  final List<Type>? broadcastEvents;

  const BlockBackendActionConfig({
    this.syncStrategyOnFullQueryMode,
    this.syncStrategyOnPageableQueryMode,
    this.broadcastEvents,
  });
}
```

### Key Members

| Member | Required / Optional | Description |
| :--- | :--- | :--- |
| `needToConfirm` | Required (`super`) | If `true`, displays a confirmation dialog before calling `performBackendOperation()`. |
| `actionInfo` | Required (`super`) | Optional message details shown in the default confirmation dialog. |
| `actionKind` | Required override | Declared abstract to force explicit classification (`creation`, `update`, `deletion`, `mix`, etc.) so confirmation dialogs and logs reflect the exact intent. |
| `defineActionConfig()` | Required override | Returns a `BlockBackendActionConfig` declaring the action's preferred viewport sync strategies for both query modes and optional `broadcastEvents`. |
| `performBackendOperation({required Object? parentBlockItem})` | Required override | Performs the remote API call and returns `ApiResult<ListData<ID>?>` containing the affected item IDs (or `null` / empty list). |
| `suggestNewCurrentItemId({required List<ID> itemIds})` | Optional override | Optionally suggests which item ID should become `currentItem` after synchronization. Defaults to `null`. |
| `isAllowed({required Object? parentBlockItem})` | Optional override | Business rule guard evaluated during `checkBeforeExecuteBackendAction()`. Defaults to `true`. |
| `createCustomConfirmation()` | Required override (from `Action`) | Return a custom confirmation builder, or `null` to use `defaultConfirmation()`. |

---

## 3. Core Concepts: Query Modes & Viewport Sync Strategies

Understanding how `BlockBackendAction` refreshes the UI requires understanding **Query Modes** (`BlockNativeQueryMode`) and **Viewport Sync Strategies** (`BlockViewportSyncStrategy`).

### 3.1. `BlockNativeQueryMode`: `fullQuery` vs `pageableQuery`

Every `Block` operates in one of two baseline querying modes configured via `BlockConfig(nativeQueryMode: ...)`:

- **`pageableQuery` (Default):**
  - Designed for **bounded, paginated datasets** (e.g., `SystemLog25aBlock` with `Pageable(pageSize: 2)`, or a `ProductBlock` with `pageSize: 10`).
  - Fetches one page at a time via `performQuery(..., pageable: pageable)`.
  - **The Pagination Problem:** If the user is viewing Page 2 (2 items) and runs an action that creates 3 new items, calling a plain `nativeQuery` re-fetches Page 2 and still returns only 2 items—potentially hiding the 3 newly created records from the user's screen.

- **`fullQuery`:**
  - Designed for **unbounded, flat master-detail lists** (e.g., `Contributor98aBlock` displaying all contributors of a selected `Project`, or `SalesOrderLineBlock` displaying all lines of an order).
  - Always passes `pageable: null` to `performQuery(...)` to load the entire dataset.
  - **The Side-Effect Problem:** If an action modifies records on the server and the backend silently recalculates totals, adds discount lines, or removes dependent entries, fetching only the returned IDs will miss those hidden server-side mutations.

---

### 3.2. `BlockViewportSyncStrategy`

```dart
enum BlockViewportSyncStrategy {
  /// Bypasses precise ID pooling and forces a clean, full-scale native query
  /// sequence to maintain strict pagination integrity.
  nativeQuery,

  /// Merges current on-screen IDs with the mutated/effected IDs, fetches the
  /// complete unified set, and overwrites the active list view.
  effectedAndViewportItemIdsQuery,

  /// Fetches only the newly mutated/effected IDs and appends/merges them
  /// directly into the existing viewport without touching unchanged items.
  effectedItemIdsQuery;
}
```

| Strategy | Backend Method Called | `ListUpdateStrategy` | Behavior |
| :--- | :--- | :--- | :--- |
| **`nativeQuery`** | `Block.performQuery(...)` | `replace` | Ignores ID lists and runs a full native query for the current filter/page. Captures all server-side side-effects, but in `pageableQuery` mode it may hide newly created items off-page. |
| **`effectedAndViewportItemIdsQuery`** | `Block.performQueryByItemIds(...)` | `replace` | Combines **`block.itemIds` (on-screen IDs) + `effectedItemIds` (mutated IDs)**, queries the unified set, and replaces the viewport. Keeps existing rows fresh and displays new items immediately without breaking page flow. |
| **`effectedItemIdsQuery`** | `Block.performQueryByItemIds(...)` | `merge` | Queries **only `effectedItemIds`** and merges them into the existing viewport. Lowest network overhead, leaves untouched rows intact. If `effectedItemIds` is empty, the query is skipped to preserve the viewport. |

---

### 3.3. `BlockViewportSyncConfig`: Floor Boundaries & The Hierarchy Inversion

Because `fullQuery` and `pageableQuery` have opposite risks, `BlockConfig.viewportSyncConfig` defines two **minimum floor boundaries**:

- **`minStrategyOnFullQueryMode`** *(default: `BlockViewportSyncStrategy.nativeQuery`)*
- **`minStrategyOnPageableQueryMode`** *(default: `BlockViewportSyncStrategy.effectedItemIdsQuery`)*

When resolving the final strategy, **FlutterArtist** evaluates priority in opposite orders depending on the active query mode:

#### Under `fullQuery` (Unbounded Flat Mode)
```text
nativeQuery (Highest — sweeps all server-side side-effects)
  └── effectedAndViewportItemIdsQuery
        └── effectedItemIdsQuery (Lowest)
              └── null (weight 0 -> upgraded to minStrategyOnFullQueryMode)
```

#### Under `pageableQuery` (Bounded Paginated Mode — Default)
```text
effectedAndViewportItemIdsQuery (Highest — preserves viewport & shows new items)
  └── effectedItemIdsQuery (Incremental merge)
        └── nativeQuery (Lowest — risks hiding new items behind page offset)
              └── null (weight 0 -> upgraded to minStrategyOnPageableQueryMode)
```

**How Resolution Works:**
1. If the action's requested strategy (`syncStrategyOnFullQueryMode` or `syncStrategyOnPageableQueryMode`) is `null` or **weaker** than the Block's configured floor boundary, it is automatically **upgraded to the floor**.
2. Under `pageableQuery`, a **ceiling guard** downgrades `nativeQuery` to `effectedAndViewportItemIdsQuery` unless the Block's floor itself explicitly demands `nativeQuery`.
3. Built-in presets on `BlockViewportSyncConfig`:
   - `const BlockViewportSyncConfig()` (default): `fullQuery` floor = `nativeQuery`, `pageableQuery` floor = `effectedItemIdsQuery`.
   - `const BlockViewportSyncConfig.lenient()`: lowers both floors (`effectedItemIdsQuery` / `nativeQuery`) to minimize network traffic.
   - `const BlockViewportSyncConfig.strict()`: raises both floors (`nativeQuery` / `effectedAndViewportItemIdsQuery`) for maximum visual consistency.

---

## 4. Execution Lifecycle

When you call:

```dart
final BlockBackendActionResult<ID, ITEM, ITEM_DETAIL> result =
    await block.executeBackendAction(action: action);
```

`Block` runs the following sequence:

1. **Precheck (`checkBeforeExecuteBackendAction`):** Verifies `!FlutterArtist.isActionLocked`, block data state readiness, and `action.isAllowed(parentBlockItem: parent?.currentItem)`.
2. **Confirmation (if `needToConfirm == true`):** Shows `createCustomConfirmation()` if provided, otherwise `defaultConfirmation()`. Returns `BlockBackendActionPrecheck.cancelled` if declined.
3. **Strategy Resolution (`resolveViewportSyncStrategy2`):** Resolves the effective `BlockViewportSyncStrategy` from `nativeQueryMode`, `BlockBackendActionConfig`, and `BlockConfig.viewportSyncConfig`.
4. **Queue Dispatch (`_unitBackendAction`):**
   - Calls `action.performBackendOperation(parentBlockItem: parent?.currentItem)`.
   - Handles thrown exceptions or API errors and displays snackbars/logs.
   - Extracts `effectedItemIds = actionResult.data?.items ?? []`.
   - Calls `_updateBlockSyncSessionState(...)` with the action's strategies and `effectedItemIds`, transitioning the block from `LoadedFresh` to `LoadedStale(event())`.
   - Broadcasts external shelf events (`__broadcastEventFromBlockToOtherShelves`) and internal shelf events (`_EventDispatcher.broadcastInternal`).
5. **Follow-up Reconciliation (`_unitQuery`):**
   - `BlockExecutionCalculator` detects `LoadedStale` on a visible block and automatically queues `_BlockQueryExecutionUnit`.
   - `BlockQueryStrategyResolver` computes the final `BlockQueryPlan` (`performQuery`, `performQueryByItemIds`, or `none` if `effectedItemIds` is empty under `effectedItemIdsQuery`).
   - Executes the query (or skips it cleanly when `action == null`), clears `_blockSyncSessionState`, and transitions the block back to `LoadedFresh`.

---

## 5. Complete Examples

### 5.1. Example 1 — `SystemLog25a` (`pageableQuery` + Confirmation Modes)

In `SystemLog25aShelf`, `SystemLog25aBlock` uses the default `pageableQuery` mode with `pageSize: 2` and implements both `performQuery()` and `performQueryByItemIds()`:

```dart
SystemLog25aBlock(
  name: SystemLog25aBlock.blkName,
  description: null,
  config: BlockConfig(pageable: Pageable(pageSize: 2)),
  filterModelName: null,
  formModel: null,
  childBlocks: [],
),
```

#### Define the Action (`SystemLog25aMultiItemCreationBackendAction`)

```dart
class SystemLog25aMultiItemCreationBackendAction
    extends BlockBackendAction<int> {
  final bool customConfirmation;
  final _systemLogRestProvider = SystemLogRestProvider();

  SystemLog25aMultiItemCreationBackendAction({
    required super.needToConfirm,
    required super.actionInfo,
    required this.customConfirmation,
  });

  @override
  ActionKind get actionKind => ActionKind.creation;

  @override
  BlockBackendActionConfig defineActionConfig() {
    return const BlockBackendActionConfig(
      syncStrategyOnPageableQueryMode:
          BlockViewportSyncStrategy.effectedAndViewportItemIdsQuery,
    );
  }

  @override
  Future<ApiResult<ListData<int>?>> performBackendOperation({
    required Object? parentBlockItem,
  }) async {
    return await _systemLogRestProvider.createMultiSystemLogs();
  }

  @override
  int? suggestNewCurrentItemId({required List<int> itemIds}) => null;

  @override
  CustomConfirmation? createCustomConfirmation() {
    if (!customConfirmation) {
      return null;
    }
    return (BuildContext context) async {
      return await showDialog<bool>(
            context: context,
            builder: (_) => const SystemLog25aConfirmDialog(),
          ) ??
          false;
    };
  }
}
```

#### Trigger with 3 Confirmation Modes (`SystemLog25aButtons`)

```dart
// 1. Without confirmation
await block.executeBackendAction(
  action: SystemLog25aMultiItemCreationBackendAction(
    needToConfirm: false,
    customConfirmation: false,
    actionInfo: 'Create Multi SystemLogs',
  ),
);

// 2. With default confirmation dialog
await block.executeBackendAction(
  action: SystemLog25aMultiItemCreationBackendAction(
    needToConfirm: true,
    customConfirmation: false,
    actionInfo: 'Create Multi SystemLogs',
  ),
);

// 3. With custom confirmation dialog
await block.executeBackendAction(
  action: SystemLog25aMultiItemCreationBackendAction(
    needToConfirm: true,
    customConfirmation: true,
    actionInfo: 'Create Multi SystemLogs',
  ),
);
```

---

### 5.2. Example 2 — `ProjectContributor98a` (`fullQuery` Master-Detail)

In `ProjectContributor98aShelf`, `Contributor98aBlock` is a child block configured with `BlockNativeQueryMode.fullQuery`, so any `BlockBackendAction` on it automatically sweeps the full contributor list via `nativeQuery`:

```dart
Contributor98aBlock(
  name: Contributor98aBlock.blkName,
  description: null,
  config: BlockConfig(
    nativeQueryMode: BlockNativeQueryMode.fullQuery,
  ),
  filterModelName: null,
  formModel: null,
  childBlocks: null,
),
```

```dart
class RemoveContributor98aBlockBackendAction extends BlockBackendAction<int> {
  final _contributorRestProvider = ContributorRestProvider();
  final ContributorInfo contributor;

  RemoveContributor98aBlockBackendAction({
    required this.contributor,
    required super.needToConfirm,
    required super.actionInfo,
  });

  @override
  ActionKind get actionKind => ActionKind.deletion;

  @override
  Future<ApiResult<ListData<int>?>> performBackendOperation({
    required Object? parentBlockItem,
  }) async {
    ApiResult<void> voidResult = await _contributorRestProvider.delete(
      contributor.id,
    );
    return ApiResult.createListDataResultFromVoidResult<int>(
      voidResult,
      items: [contributor.id],
    );
  }

  @override
  CustomConfirmation? createCustomConfirmation() => null;

  @override
  BlockBackendActionConfig defineActionConfig() {
    return const BlockBackendActionConfig();
  }
}
```

*(Note: Because `fullQuery` defaults to `minStrategyOnFullQueryMode: BlockViewportSyncStrategy.nativeQuery`, leaving `BlockBackendActionConfig()` empty automatically triggers `performQuery()` after deletion to keep the child list completely in sync.)*

---

## 6. Related Precheck & Execution Methods on `Block`

- `checkBeforeExecuteBackendAction({required BlockBackendAction<ID> action, bool checkAllow = true})`
- `executeBackendAction({FilterPatch? filterPatch, required BlockBackendAction<ID> action})`