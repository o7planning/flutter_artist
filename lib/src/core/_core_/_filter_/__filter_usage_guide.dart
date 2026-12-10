// =============================================================================
// FLUTTER ARTIST - FILTER PANEL & `onChanged` USAGE GUIDE
// =============================================================================
//
// 1. WHY `onChanged` IN `FilterPanel` MUST BE KEPT SIMPLE & DECLARATIVE
// -----------------------------------------------------------------------------
// In Flutter, a widget's `onChanged` callback executes **synchronously** on
// every single UI event (every keystroke in a TextField, or every selection
// change in a Dropdown / RadioGroup).
//
// However, in FlutterArtist, data querying is **asynchronous and queue-driven**:
//   - When you type into a `FilterPanel` text field and call `filterModel.query()`
//     or `filterModel.queryAll()`, FlutterArtist does NOT fire an HTTP request
//     immediately on every keystroke.
//   - Instead, it schedules the query inside an internal coalescing container
//     (`_XShelfFilterPanelChangeContainer`) in `RootQueue`:
//       Stage 1: Update draft filter criteria & load dependent option cascades.
//       Stage 2: Wait for a resettable debounce delay (350ms while typing in a
//                TextField; 0ms for discrete selections like Radio/Dropdown).
//       Stage 3: Commit the latest draft criteria and execute the bound queries.
//
// Because `filterModel.query()` only **enqueues** a deferred execution unit
// rather than executing inline:
//   - Any code written *before* or *after* `filterModel.query()` inside
//     `onChanged` runs **immediately** on every keystroke—BEFORE the debounced
//     query actually executes!
//   - Using `await` inside `onChanged` will NOT wait for the 350ms debounced
//     result to finish before continuing to the next line.
//
// =============================================================================
// 2. ANTI-PATTERNS: WHAT NOT TO DO INSIDE `onChanged`
// =============================================================================
//
// ❌ ANTI-PATTERN 1: Putting pre/post-query business logic inside `onChanged`
// -----------------------------------------------------------------------------
// ```dart
// // BAD:
// FaFormBuilderTextField(
//   name: 'searchText~',
//   onChanged: (String? searchText) {
//     // (1) Runs immediately on EVERY keystroke ('a', 'ab', 'abc').
//     prepareSomethingBeforeQuery();
//
//     // (2) Enqueued into RootQueue; waits 350ms after typing stops.
//     filterModel.queryAll();
//
//     // (3) TRAP! Runs immediately on EVERY keystroke, BEFORE step (2) runs!
//     // Reading `block.items` here will read STALE data from the previous query.
//     updateSummaryFromQueriedItems(employeeBlock.items);
//   },
// )
// ```
//
// ❌ ANTI-PATTERN 2: Using `async / await` inside `onChanged` expecting sync flow
// -----------------------------------------------------------------------------
// ```dart
// // BAD:
// FaFormBuilderTextField(
//   name: 'searchText~',
//   onChanged: (String? searchText) async {
//     await filterModel.queryAll();
//     // TRAP! During rapid typing, the queue loop is already active and awaiting
//     // the 350ms debounce timer, so this line executes prematurely while the
//     // query is still pending.
//     showCustomNotification();
//   },
// )
// ```
//
// ❌ ANTI-PATTERN 3: Querying a Block or Scalar that belongs to ANOTHER FilterModel
// -----------------------------------------------------------------------------
// ```dart
// // BAD:
// // Inside `EmployeeFilterPanel` (bound to `EmployeeFilterModel`):
// FaFormBuilderTextField(
//   name: 'searchText~',
//   onChanged: (String? searchText) {
//     // TRAP! `departmentSummaryBlock` is bound to `DepartmentFilterModel`, NOT
//     // `EmployeeFilterModel`. Calling it from here triggers a `DevError` to
//     // prevent cross-filter state corruption and focus theft.
//     departmentSummaryBlock.query();
//   },
// )
// ```
//
// ❌ ANTI-PATTERN 4: Triggering multiple unrelated queries in one `onChanged`
// -----------------------------------------------------------------------------
// ```dart
// // BAD:
// FaFormBuilderTextField(
//   name: 'searchText~',
//   onChanged: (String? searchText) {
//     // Do NOT chain multiple independent shelf/activity operations here.
//     filterModel.queryAll();
//     otherShelf.naturalQuery();
//     someActivity.restart();
//   },
// )
// ```
//
// =============================================================================
// 3. RECOMMENDED PATTERNS: WHAT YOU SHOULD WRITE IN `onChanged`
// =============================================================================
//
// ✅ PATTERN 1: Single-line query trigger (Most common & recommended)
// -----------------------------------------------------------------------------
// Let `FilterModel` coalesce rapid keystrokes, manage the 350ms debounce delay,
// and refresh all bound visible Blocks and Scalars automatically.
//
// ```dart
// // GOOD:
// FaFormBuilderTextField(
//   name: 'searchText~',
//   label: 'Search Employee',
//   onChanged: (String? searchText) {
//     filterModel.queryAll();
//   },
// )
// ```
//
// ✅ PATTERN 2: Simple synchronous guard clause before triggering a query
// -----------------------------------------------------------------------------
// Lightweight, synchronous checks (such as minimum character length) are safe
// when placed *before* the query call with an early `return`.
//
// ```dart
// // GOOD:
// FaFormBuilderTextField(
//   name: 'searchText~',
//   label: 'Search (min 2 chars)',
//   onChanged: (String? searchText) {
//     final String trimmed = (searchText ?? '').trim();
//     if (trimmed.isNotEmpty && trimmed.length < 2) {
//       return;
//     }
//     filterModel.queryAll();
//   },
// )
// ```
//
// ✅ PATTERN 3: Querying a specific Block/Scalar owned by THIS FilterModel
// -----------------------------------------------------------------------------
// If you only want to refresh one specific `Block` or `Scalar` bound to this
// `FilterModel` (instead of all bound models), call `.query()` on that model.
//
// ```dart
// // GOOD (assuming `employeeBlock` is registered with this `filterModel`):
// FaFormBuilderRadioGroup<String>(
//   name: 'status~',
//   options: const [
//     FormBuilderFieldOption(value: 'ACTIVE', child: Text('Active')),
//     FormBuilderFieldOption(value: 'INACTIVE', child: Text('Inactive')),
//   ],
//   onChanged: (String? status) {
//     // Discrete selection -> 0ms debounce delay, executes immediately in queue.
//     employeeBlock.query();
//   },
// )
// ```
//
// ✅ PATTERN 4: Pure local UI state updates (No data query)
// -----------------------------------------------------------------------------
// Updating local widget state (such as toggling a clear icon) is completely
// synchronous and safe inside `onChanged`.
//
// ```dart
// // GOOD:
// FaFormBuilderTextField(
//   name: 'searchText~',
//   onChanged: (String? searchText) {
//     setState(() {
//       _hasSearchText = (searchText ?? '').isNotEmpty;
//     });
//     filterModel.queryAll();
//   },
// )
// ```
//
// ✅ PATTERN 5: Manual Search Button mode (No `onChanged` needed)
// -----------------------------------------------------------------------------
// When a filter form has complex criteria or requires multi-step orchestration
// before/after querying, omit `onChanged` on individual fields and trigger the
// query from a dedicated Search `Button` (`onPressed`).
//
// ```dart
// // GOOD:
// // 1. FilterPanel fields have NO `onChanged`:
// FaFormBuilderTextField(
//   name: 'searchText~',
//   label: 'Search',
// ),
//
// // 2. Dedicated Search button executes full sequential async workflow:
// ElevatedButton(
//   onPressed: () async {
//     preparePreQueryMetrics();
//     await filterModel.queryAll();
//     // Safe! Runs AFTER `queryAll()` completes in full.
//     updatePostQuerySummary(employeeBlock.items);
//   },
//   child: const Text('Search'),
// )
// ```
//
// =============================================================================
// 4. WHERE TO PUT PRE-QUERY & POST-QUERY LOGIC INSTEAD
// =============================================================================
// If you need custom logic to run once per actual query (rather than on every
// keystroke), place it in the proper lifecycle hooks instead of `onChanged`:
//
//   1. Pre-query criteria transformation / validation:
//      -> Override `FilterModel.createNewFilterCriteria(...)` or
//         `FilterModel.extractPatchValueForPlainTildeCriterion(...)`.
//
//   2. Post-query data processing / side effects:
//      -> Handle it inside `Block.performQuery(...)` (after fetching items) or
//         in your UI builder reacting to the Block's refreshed `items` / `dataState`.
//
//   3. Complex multi-step user workflows:
//      -> Trigger from an explicit `Button.onPressed` handler where `await`
//         runs sequentially from top to bottom without keystroke debouncing.
// =============================================================================
