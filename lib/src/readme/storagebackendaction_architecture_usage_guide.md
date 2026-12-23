# FlutterArtist — `StorageBackendAction` Architecture & Usage Guide

`StorageBackendAction` lets you execute **global, cross-cutting backend operations** that are not bound to a specific `Block` or `Shelf`—such as running a database stored procedure that updates multiple tables, executing batch administrative actions, or triggering a mutation from a global drawer/dialog.

Unlike `BlockBackendAction` (which belongs to a single `Block` and returns a list of affected entity IDs for fine-grained viewport syncing), `StorageBackendAction` executes through `FlutterArtist.storage`, returns `ApiResult<void>`, and broadcasts a **system-wide event** to all active `Shelf`s across the application.

---

## 1. When to Use `StorageBackendAction`

* Triggering a backend operation from a UI location **detached from the target `Block`** (e.g., an `EndDrawer`, global app bar button, or floating utility dialog such as `Somewhere84a`).
* Running a **stored procedure or multi-table transaction** where multiple unrelated domain tables or `Shelf`s are affected simultaneously.
* When the backend API **does not return specific mutated item IDs** (`ApiResult<void>`), and observing `Block`s / `Scalar`s should simply refresh themselves using maximum sync safety.
* You still want `FlutterArtist` to handle confirmation dialogs (none, default, or custom), error handling, execution queue ordering, and `_ReactionProcessor` scheduling automatically.

---

## 2. Class Contract & `StorageBackendActionConfig`

```dart
abstract class StorageBackendAction extends Action {
  late final StorageBackendActionConfig config;

  StorageBackendAction({
    required super.needToConfirm,
    required super.actionInfo,
  }) {
    config = defineActionConfig();
  }

  @override
  @OverridableMethodAnnotation()
  ActionKind get actionKind;

  @protected
  StorageBackendActionConfig defineActionConfig();

  @protected
  Future<ApiResult<void>> performBackendOperation();
}

class StorageBackendActionConfig {
  final List<Type> broadcastEvents;

  const StorageBackendActionConfig({
    required this.broadcastEvents,
  });
}
```

### Key Members

| Member | Required / Optional | Description |
| :--- | :--- | :--- |
| `needToConfirm` | Required (`super`) | If `true`, displays a confirmation dialog before calling `performBackendOperation()`. |
| `actionInfo` | Required (`super`) | Optional message details shown in the default confirmation dialog. |
| `actionKind` | Required override | Declared abstract to force explicit classification (`creation`, `update`, `deletion`, `mix`, etc.) so confirmation dialogs and logs reflect the exact intent. |
| `defineActionConfig()` | Required override | Returns a `StorageBackendActionConfig` declaring which domain types (`broadcastEvents`) are affected by this operation. |
| `performBackendOperation()` | Required override | Performs the remote API call and returns `ApiResult<void>`. |
| `createCustomConfirmation()` | Required override (from `Action`) | Return a custom confirmation builder, or `null` to use `defaultConfirmation()`. |

---

## 3. Core Concepts: System-Wide Broadcast & Reactions

### 3.1. `broadcastEvents` and `ProjectionFamily`

Because `StorageBackendAction` has no owning `Block`, it cannot infer which domain types were mutated. You must explicitly declare them in `StorageBackendActionConfig.broadcastEvents`:

```dart
@override
StorageBackendActionConfig defineActionConfig() {
  return const StorageBackendActionConfig(
    broadcastEvents: [ContributorInfo],
  );
}
```

Any type registered inside the same `ProjectionFamily` (for example, `ContributorInfo` and `ContributorData`) is automatically expanded during dispatch.

### 3.2. Mandatory Reactions on Observing Blocks & Scalars

`StorageBackendAction` never updates any `Block` directly. For a `Block` or `Scalar` to react and refresh after a `StorageBackendAction` succeeds, it **must** declare a matching reaction in its config:

```dart
Contributor84aBlock(
  name: Contributor84aBlock.blkName,
  description: null,
  config: BlockConfig(
    nativeQueryMode: BlockNativeQueryMode.fullQuery,
    reactions: [
      BlockEventReaction.forProjections(
        ofTypes: const [ContributorInfo],
        reactionLevel: BlockReactionLevel.block,
        eventOrigin: EventOrigin.external, // or EventOrigin.any (default)
      ),
    ],
  ),
  filterModelName: null,
  formModel: null,
  childBlocks: null,
),
```

### 3.3. Automatic MAX Sync Strategy

System-wide broadcasts carry **no specific entity IDs** (`effectedItemIds: null`). Therefore, `_EventDispatcher.broadcastSystemWide(...)` always commands every matching `Block` to use the **maximum viewport synchronization strategy**:

* Under **`BlockNativeQueryMode.fullQuery`** → forces **`BlockViewportSyncStrategy.nativeQuery`**.
* Under **`BlockNativeQueryMode.pageableQuery`** → forces **`BlockViewportSyncStrategy.effectedAndViewportItemIdsQuery`**.

---

## 4. `StorageBackendAction` vs `BlockBackendAction`

| Aspect | `StorageBackendAction` | `BlockBackendAction<ID>` |
| :--- | :--- | :--- |
| **Execution entry** | `FlutterArtist.storage.executeStorageBackendAction(...)` | `block.executeBackendAction(...)` |
| **Owner / Context** | Global (no owning `Block` or `Shelf`) | Bound to a specific `Block` (receives `parentBlockItem`) |
| **Return type** | `ApiResult<void>` | `ApiResult<ListData<ID>?>` |
| **Sync strategy** | Always MAX strategy (`effectedItemIds: null`) | Fine-grained via `BlockViewportSyncStrategy` & `BlockViewportSyncConfig` |
| **Event dispatch** | `_EventDispatcher.broadcastSystemWide(...)` (bypasses `broadcastTags`/`reactionTags`) | Self-updates owning `Block`; broadcasts internal/external events if `eventBroadcastEnabled` |
| **Reaction requirement** | Required on every observing `Block` / `Scalar` | Not required for the owning `Block` itself |
| **Queue priority** | Highest priority via `XApp._getNextExecutionUnit()` | Queued inside the owning `XShelf` |

---

## 5. Execution Lifecycle

When you call:

```dart
final StorageBackendActionResult result =
    await FlutterArtist.storage.executeStorageBackendAction(action: action);
```

`FlutterArtist` executes the following sequence:

1. **Queue Dispatch (`_StorageBackendActionExecutionUnit`):** Enqueued in `XApp` with highest priority inside `_XRootQueue`.
2. **Backend Call:** Invokes `action.performBackendOperation()`.
3. **Error Handling:** If an exception is thrown or the API returns an error, logs the error, shows error feedback, and stops without broadcasting events.
4. **System-Wide Broadcast:** On success, calls `_EventDispatcher.broadcastSystemWide(eventType: ..., eventDataTypes: action.config.broadcastEvents)`.
   * Every active `Shelf` is scanned.
   * Matching `Block`s receive the event with MAX sync strategy and transition to `LoadedStale`.
   * Matching `Scalar`s receive the event and transition to `LoadedStale`.
5. **Reaction Processing (`_ReactionProcessor`):** After the storage unit finishes, `_Executor` schedules new `XShelf` reaction execution units for each active `Shelf` that has pending/stale visible members, causing them to re-query automatically.

---

## 6. Complete Example (`ProjectContributor84a`)

### 6.1. Define the Action (`AddContributors84aStorageBackendAction`)

```dart
class AddContributors84aStorageBackendAction extends StorageBackendAction {
  final _contributorRestProvider = ContributorRestProvider();
  final int projectId;

  AddContributors84aStorageBackendAction({
    required this.projectId,
    required super.needToConfirm,
    required super.actionInfo,
  });

  @override
  ActionKind get actionKind => ActionKind.creation;

  @override
  Future<ApiResult<dynamic>> performBackendOperation() async {
    return await _contributorRestProvider.addMultiContributors(projectId);
  }

  @override
  CustomConfirmation? createCustomConfirmation() {
    return null;
  }

  @override
  StorageBackendActionConfig defineActionConfig() {
    return const StorageBackendActionConfig(
      broadcastEvents: [ContributorInfo],
    );
  }
}
```

### 6.2. Configure the Observing Block (`ProjectContributor84aShelf`)

```dart
Contributor84aBlock(
  name: Contributor84aBlock.blkName,
  description: null,
  config: BlockConfig(
    nativeQueryMode: BlockNativeQueryMode.fullQuery,
    reactions: [
      BlockEventReaction.forProjections(
        ofTypes: const [ContributorInfo],
        reactionLevel: BlockReactionLevel.block,
      ),
    ],
  ),
  filterModelName: null,
  formModel: null,
  childBlocks: null,
),
```

### 6.3. Trigger from Anywhere (`Somewhere84a` EndDrawer)

```dart
Future<void> _addMultiContributor() async {
  final ProjectContributor84aShelf shelf = FlutterArtist.storage.findShelf();
  final Project84aBlock project84aBlock = shelf.findProject84aBlock();
  final ProjectInfo? projectInfo = project84aBlock.currentItem;
  if (projectInfo == null) {
    return;
  }

  final action = AddContributors84aStorageBackendAction(
    projectId: projectInfo.id,
    needToConfirm: true,
    actionInfo: 'Add Multi Contributors to Project("${projectInfo.name}")',
  );

  await FlutterArtist.storage.executeStorageBackendAction(action: action);
}
```

---

## 7. Related Execution Method on `Storage`

* `FlutterArtist.storage.executeStorageBackendAction({required StorageBackendAction action})`