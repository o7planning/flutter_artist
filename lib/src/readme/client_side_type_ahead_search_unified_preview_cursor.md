# FlutterArtist — Client-Side Type-Ahead Search & Unified Preview Cursor

This document specifies the architecture, search-text resolution, indicator dot
styling, configuration, keyboard controls, and virtualized-scroll behavior of
client-side **Type-Ahead (find-as-you-type)** search and unified preview cursor
navigation inside `BlockItemsView` and `BlockItemsViewBuilder`.

---

## 1. Overview & Design Goals

Client-side Type-Ahead lets desktop and web users locate items in the currently
loaded `block.items` list immediately by typing characters—without clicking a
search box, firing a backend query, or triggering `performLoadItemDetailById()`
while browsing.

Key characteristics:

- **Zero backend round-trips:** Matches strictly against the in-memory
  `block.items` list using `Block.getItemSearchText(item)`.
- **Unified preview cursor:** `ArrowUp` / `ArrowDown` and Type-Ahead share a
  single lightweight preview pointer (`_previewCursorItemId`), decoupled from
  `block.currentItem`.
- **Explicit commit:** Moving the preview cursor scrolls the item into view and
  highlights it with a pulsing top-right dot (`_TypeAheadMatchDot`). Pressing
  `Enter` commits the previewed item via `block.refreshItemAndSetAsCurrent()`.
- **Scroll-safe UI:** A constant `Stack` wrapper prevents unmounting or
  resetting scroll position when the floating `_TypeAheadSearchBadge` appears
  or disappears.

---

## 2. How Searchable Text Is Determined (`Block.getItemSearchText`)

Type-Ahead does **not** inspect widget text rendered inside your `ListView` or
table cells. Instead, it matches strictly against the string returned by
`Block.getItemSearchText(item)` for each entity in `block.items`.

Default implementation on `Block`:

```dart
String? getItemSearchText(covariant ITEM item) {
  return item.toString();
}
```

### Why you should override it

- If your `ITEM` model does not override `toString()`, the default returns
  something like `Instance of 'CurrencyInfo'`, so typing real names or codes
  will never match.
- Even if `toString()` is overridden, it often includes internal fields (IDs,
  timestamps, enum names) that produce noisy false positives.

### Examples

Combine only the human-readable fields you want users to search:

```dart
// In Currency01aBlock:
@override
String? getItemSearchText(CurrencyInfo item) {
  return '${item.code} ${item.name}';
}
```

```dart
// In SystemLog47bBlock:
@override
String? getItemSearchText(SystemLogInfo item) {
  return '${item.id} ${item.severity} ${item.content}';
}
```

Return `null` or an empty string (`''`) if you want a specific item excluded from
Type-Ahead matching:

```dart
@override
String? getItemSearchText(CurrencyInfo item) {
  if (!item.active) return null;
  return '${item.code} ${item.name}';
}
```

> **Note:** When `accentInsensitive` is `true` (default), `_TypeAheadMatcher`
> folds diacritics via `removeDiacritics` and converts both the query and the
> text returned by `getItemSearchText()` to lowercase before matching.

---

## 3. UI Integration Examples

Wrap each findable item widget (card, list tile, or primary table cell) with
`buildFindableItemContent` so `_ItemViewRegistry` can locate, scroll to, and
attach the indicator dot to it.

### 3.1. ListView Example (`Currency01aListItemsView`)

```dart 
class Currency01aListItemsView extends BlockItemsView<Currency01aBlock> {
  const Currency01aListItemsView({
    required super.block,
    super.config,
    super.key,
  });

  @override
  Widget buildContent(BuildContext context) {
    List<CurrencyInfo> currencyInfos = block.items;
    //
    return ListView(
      padding: const EdgeInsets.all(0),
      children: currencyInfos
          .map(
            (item) => buildFindableItemContent(
              context,
              item: item,
              child: Currency01aListItem(
                currencyInfo: item,
                selected: block.isCurrentItem(item),
                onCurrencyPressed: _onCurrencyPressed,
              ),
            ),
          )
          .toList(),
    );
  }

  Future<void> _onCurrencyPressed(CurrencyInfo currencyInfo) async {
    // Write Log:
    FlutterArtist.codeFlowLogger.addMethodCall(
      ownerClassInstance: this,
      currentStackTrace: StackTrace.current,
      parameters: null,
    );
    // IMPORTANT:
    // - Call this method when the user clicks on an ITEM in the list.
    await block.refreshItemAndSetAsCurrent(item: currencyInfo);
  }
}
```

### 3.2. `FaDaviTable` Example (`SystemLog47bDaviTableItemsView`)

For 2D table layouts like `FaDaviTable`, wrap the **primary column's**
`cellWidget` with `buildFindableItemContent` so the dot appears once per row
and vertical scrolling reveals off-screen rows cleanly:

```dart   
class SystemLog47bDaviTableItemsView extends BlockItemsView<SystemLog47bBlock> {
  const SystemLog47bDaviTableItemsView({
    required super.block,
    super.config,
    super.key,
  });

  @override
  Widget buildContent(BuildContext context) {
    return _buildTable(context);
  }

  Widget _buildTable(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(right: 0),
      child: FaDaviTable<int, SystemLogInfo>(
        items: block.items,
        getItemId: (item) => item.id,
        sortRuleSide: SortRuleSide.blockSide,
        visibleRowsCount: 10,
        onRowTap: (SystemLogInfo systemLogInfo) {
          _onSelectSystemLog(systemLogInfo);
        },
        themeData: getDemoDaviTableThemeData<SystemLogInfo>(context),
        currentItemId: block.currentItemId,
        selectedItemIds: block.selectedItemIds.toSet(),
        checkedItemIds: block.checkedItemIds.toSet(),
        modelSettings: FaDaviTableModelSettings<SystemLogInfo>(
          columns: [
            DaviColumn(
              name: 'System Log ID',
              width: 160,
              // Wrap the primary cell with buildFindableItemContent so Type-Ahead
              // search can reveal the row vertically and render the arrival dot.
              cellWidget: (param) {
                return buildFindableItemContent(
                  context,
                  item: param.data,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('${param.data.id}'),
                  ),
                );
              },
            ),
            DaviColumn(
              name: 'Date Time',
              width: 160,
              cellValue: (param) {
                return param.data.createDateTime;
              },
            ),
            DaviColumn(
              name: 'Severity',
              width: 110,
              cellValue: (param) {
                return param.data.severity;
              },
            ),
            DaviColumn(
              name: 'Content',
              grow: 1,
              cellValue: (param) {
                return param.data.content;
              },
            ),
          ],
        ),
      ),
    );
  }

  void _onSelectSystemLog(SystemLogInfo systemLog) {
    FlutterArtist.codeFlowLogger.addMethodCall(
      ownerClassInstance: this,
      currentStackTrace: StackTrace.current,
      parameters: {"itemId": systemLog.id},
    );
    block.refreshItemAndSetAsCurrent(
      item: systemLog,
    );
  }
}
```

### 3.3. Builder-Based View Helper

When using `BlockItemsViewBuilder` instead of subclassing `BlockItemsView`,
call the static helper:

```dart
BlockItemsViewBuilder.buildFindableItemContent(
  context,
  item: item,
  child: Currency01aListItem(
    currencyInfo: item,
    selected: block.isCurrentItem(item),
    onCurrencyPressed: _onCurrencyPressed,
  ),
)
```

---

## 4. Configuring Search & Indicator Dot (`TypeAheadSearchConfig`)

Pass `TypeAheadSearchConfig` through `BlockItemsViewConfig.typeAheadConfig`.

### 4.1. General Search Configuration Example

```dart
Currency01aListItemsView(
  block: currencyBlock,
  config: const BlockItemsViewConfig(
    typeAheadConfig: TypeAheadSearchConfig(
      enabled: true,
      matchMode: TypeAheadMatchMode.allWords,
      accentInsensitive: true,
      badgeAlignment: TypeAheadBadgeAlignment.topLeft,
      enablePaste: true,
      autoResetDuration: Duration(seconds: 2),
    ),
  ),
)
```

### 4.2. Indicator Dot Styling Example

Customize the arrival pulse dot rendered inside the top-right corner of the
active preview/matched item:

```dart
SystemLog47bDaviTableItemsView(
  block: systemLogBlock,
  config: const BlockItemsViewConfig(
    typeAheadConfig: TypeAheadSearchConfig(
      matchMode: TypeAheadMatchMode.containsIgnoreCase,
      // Indicator dot appearance and position.
      matchDotColor: Colors.deepOrange,
      matchDotSize: 10.0,
      matchDotTopOffset: 4.0,
      matchDotRightOffset: 8.0,
      // Plays 3 consecutive 1-second halo waves on arrival/navigation (clamped >= 1).
      matchDotPulseCount: 3,
    ),
  ),
)
```

> **Tip:** Leave `matchDotColor` as `null` to automatically follow
> `Theme.of(context).colorScheme.primary`.

### 4.3. `TypeAheadSearchConfig` Reference

| Property | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `enabled` | `bool` | `true` | Enables or disables printable character capture and paste. |
| `badgeAlignment` | `TypeAheadBadgeAlignment` | `topLeft` | Screen corner for the floating `_TypeAheadSearchBadge`. |
| `matchMode` | `TypeAheadMatchMode` | `allWords` | Matching strategy used by `_TypeAheadMatcher`. |
| `accentInsensitive` | `bool` | `true` | Folds diacritics/accents via `removeDiacritics` (`diacritic` package) before matching. |
| `customNormalizer` | `TypeAheadTextNormalizer?` | `null` | Optional `String Function(String input)` overriding default case/accent folding. |
| `autoResetDuration` | `Duration?` | `null` | Optional inactivity timeout; after elapsing, the next keystroke starts a fresh query. |
| `resetOnFocusLost` | `bool` | `true` | Declared option for clearing an active query when the view loses focus. |
| `enablePaste` | `bool` | `true` | Allows `Ctrl+V` (Windows/Linux) or `Cmd+V` (macOS) to paste the first trimmed line as the query. |
| `matchDotColor` | `Color?` | `null` | Fill color for `_TypeAheadMatchDot` (defaults to `colorScheme.primary`). |
| `matchDotSize` | `double` | `8.0` | Diameter in logical pixels of the indicator dot. |
| `matchDotTopOffset` | `double` | `5.0` | Top offset in logical pixels inside the item anchor. |
| `matchDotRightOffset` | `double` | `5.0` | Right offset in logical pixels inside the item anchor. |
| `matchDotPulseCount` | `int` | `2` | Number of 1-second radar arrival waves (clamped to `>= 1`). |

### 4.4. `TypeAheadMatchMode`

| Mode | Behavior |
| :--- | :--- |
| `allWords` *(default)* | Splits the normalized query on whitespace and requires every non-empty token to appear anywhere in the haystack, regardless of order. |
| `containsIgnoreCase` | Requires the normalized haystack to contain the contiguous normalized query. |
| `startsWithIgnoreCase` | Requires the normalized haystack to start with the normalized query. |
| `subsequence` | Linear $O(n)$ two-pointer fuzzy match: every character in the query appears in order (not necessarily adjacent). |

### 4.5. `TypeAheadBadgeAlignment`

`topLeft`, `topRight`, `bottomLeft`, `bottomRight`.

---

## 5. Keyboard & Interaction Controls

All Type-Ahead and preview-cursor shortcuts are ignored whenever primary focus
is inside an `EditableText` widget (`!_isPrimaryFocusInsideEditableText()`).

| Input | Condition | Behavior |
| :--- | :--- | :--- |
| Printable character | No `Ctrl`/`Alt`/`Meta` modifier | Appends character to `_typeAheadQuery` and highlights the first match. Leading whitespace is ignored so pressing `Space` on an idle list does not open a blank badge. |
| `Ctrl+V` / `Cmd+V` | `enablePaste == true` | Reads plain-text clipboard, takes the first non-empty trimmed line, and replaces the active query. |
| `ArrowDown` / `ArrowUp` | No modifiers | Moves the unified preview cursor without fetching item details. When a query is active, cycles through `_typeAheadMatches` with wrap-around (or re-pulses the dot for a single match). When the query is empty, steps through `block.items` clamped at boundaries. |
| `Backspace` / `Delete` | Active query (`_typeAheadQuery.isNotEmpty`) | Trims the last character from `_typeAheadQuery`; clears preview when empty. |
| `Enter` / `NumpadEnter` | Active query or visible preview dot | Dismisses the badge (keeping viewport anchored on the target item) and commits it via `block.refreshItemAndSetAsCurrent()` if the executor is idle. |
| `Esc` | Active query or visible preview dot | Clears `_typeAheadQuery` and snaps the preview cursor back to `block.currentItem`. |

### Interaction with other shortcuts & state updates

- When `block.items` or `block.currentItem` changes externally (after a query,
  mouse tap, or `PgUp`/`PgDn`), `_syncBlockSnapshotIfChanged()` automatically
  clears the active query and resets the preview cursor to the new `currentItem`.
- Triggering a `_BlockMnemonicHandler` shortcut (e.g., `PgUp`/`PgDn`, `Home`/`End`,
  or action mnemonics) also clears any active Type-Ahead query.

---

## 6. Internal Architecture

```text
BlockItemsView / BlockItemsViewBuilder
  └── _ItemViewScope (InheritedWidget: registry, highlightedDotItemId, pulseSeq, config)
        └── _ItemViewAnchor (per item: registers BuildContext, renders _TypeAheadMatchDot)
              └── _ActiveItemHighlightMarker (prevents duplicate dots on nested same-ID anchors)
  └── _TypeAheadSearchBadge (floating HUD shown only when _typeAheadQuery.isNotEmpty)
```

### 6.1. Key Components

- **`_TypeAheadMatcher`:** Normalizes text via `customNormalizer` or
  `removeDiacritics` + `toLowerCase()`, pre-splits whitespace tokens for
  `allWords`, and evaluates all four `TypeAheadMatchMode` strategies.
- **`_ItemViewRegistry`:** Tracks mounted `BuildContext`s grouped by `item.id`
  (`_MountedItemGroup`), supporting both 1-to-1 layouts (`ListView`, `GridView`,
  `WaterfallFlow`) and 1-to-many table cells (e.g., Davi rows).
- **`_TypeAheadMatchDot`:** Plays a `matchDotPulseCount`-wave arrival halo pulse
  (1 second per wave) whenever focus moves or re-pulses, then settles into a
  steady dot.
- **`_TypeAheadSearchBadge`:** Displays the query, match counter (`active/total`
  or `0/0` in error container colors when empty), previous/next buttons when
  `totalMatches > 1`, and a clear (`×`) button.

### 6.2. Virtualized & 2D Viewport Reveal Algorithm

`_ItemViewRegistry.revealItem()` brings off-screen or virtualized items into
view as follows:

1. **Fast path (mounted):** Resolves the primary-axis `ScrollableState` via
   ancestors (1D scrollables) or descendants (2D viewports like Davi where the
   vertical `Scrollable` is a sibling of the cell viewport).
   - For standard 1D `RenderAbstractViewport`, uses `position.ensureVisible(...)`.
   - For 2D tables, computes the cell offset directly against the `Scrollable`
     `RenderBox` and snaps cleanly to `minScrollExtent` / `maxScrollExtent` for
     first/last items.
2. **Virtualized path (unmounted):**
   - **Boundary snap:** For index `0` or `last`, jumps directly to
     `minScrollExtent` / `maxScrollExtent` in 1 frame.
   - **Monotonic bracket search:** For interior items, estimates offset from
     mounted index bounds with up to `maxSteps = 8` frames, applying a bisection
     guard (`edgeMargin = 0.15 * bracketSpan`) from step 1 onward so
     skewed-height layouts converge reliably in $O(\log N)$ steps.