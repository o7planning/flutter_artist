# FlutterArtist - 350ms Text Debounce, OverlayX & Keyboard Coordination

> **Single Source of Truth** for the shared input-debounce, `OverlayX` cutout shield, hook execution cycle, `Tab` / `Shift + Tab` / region-cycling flush protocol, and concurrency lock rules across `FilterModel` (`FilterPanel`) and `BaseFormModel` (`BlockFormView`, `StageFormView`, `TaskFormView`).

## 1. Uniform Rule for Filter & Form

- No per-field opt-in flag (`reactive: true`) is required.
- `_FieldOnChangedGuard` forbids widget-level `onChanged`, `onSubmitted`, and `onEditingComplete` callbacks.
- All change logic lives in model hooks:
  - `FilterModel`: `onPlainTildeCriterionChanged()` / `onOptTildeCriterionChanged()`
  - `BaseFormModel`: `onPlainPropChanged()` / `onOptPropChanged()`
- Editable (non-readOnly) `TextField`s use a 1-slot 350ms debounce window; discrete fields skip the timer, merge any pending `TextField` snapshot, seal `OverlayX`, and run immediately.

## 2. Visual & Pointer Behavior (`OverlayX` & `OverlayCursorConfig`)

- Single mutable handle (`FlutterArtistOverlayHandle`) updating one `OverlayEntry` in place (no center spinner).
- **Cutout Scrim (`_CutoutScrim`, `PathFillType.evenOdd`):** `0.0` during debounce; fades to `defaultScrimOpacity` (`0.08`) after `scrimDelay` (`120ms`) during active execution.
- **Pointer Shield (`_CutoutPointerShield`):** Passes pointer events through the active `TextField`'s rounded hole while open; blocks the full viewport when sealed (`sealCutout()`).
- **Top Progress Bar:** Slim `LinearProgressIndicator` (2px subtle during debounce, 3px active during hooks).
- **Cursor Config (`AppConfiguration.overlayCursorConfig`):** Cross-platform `OverlayCursorStyle` variants (no CSS `url()` or `SystemMouseCursors.none`).

## 3. Complete State Timeline & Keyboard Scenarios

- **Scenario A (Typing 0–350ms):** Updates the 1-slot snapshot and resets the 350ms timer; cutout stays open around the active `TextField`. Non-navigation shortcuts are blocked with throttled warning feedback (800ms cooldown); `Alt/Ctrl + L` remains active.
- **Scenario B (350ms elapses on field):** Flushes with `sealCutout: false` so the user can keep typing. Keystrokes during Stage 1–3 are queued and re-evaluated in `finally` without reopening a sealed cutout.
- **Scenario C (`Tab`, `Shift + Tab`, Region Cycle `Alt/Ctrl + \``):** Follows **Intercept -> Seal Cutout -> Flush Pending Cycle -> Conditional Jump Focus**. Focus moves only if `flushedOk == true`; on failure, focus stays on the current field.
- **Scenario D (Focus leaves via another path):** `FocusManager` listener calls `_flushPendingTextFieldIfLeft(...)` -> `_flushPendingTextFieldNow(sealCutout: true)`.
- **Scenario E (Discrete field change):** Merges pending text snapshot, seals `OverlayX`, and runs Stage 1–3 for the discrete field.
- **Scenario F (Executor busy on timer expiry):** Keeps the pending slot until `_Executor` calls `FlutterArtist._notifyExecutorIdle()`.

## 4. Programmatic Actions, Lifecycle & Multi-View Safety

- `FilterModel.query()` / `queryAll()` with `filterPatch: null` flushes pending text outside a hook cycle when `executor` is free; `discardDraftToCommitted()` restores directly from the committed map.
- `BaseFormModel.isDirty()` accounts for pending text edits.
- `saveForm()`, `submit()`, `submitViewingStage()`, and async `moveTo*Stage()` (`Future<bool>`) flush with `sealCutout: true` and abort on flush failure.
- `patchFormFields()` reconciles only patched/cascaded fields via `_reconcilePendingDebounceWithPatch()`.
- `_pendingTextFieldOwner` and `_overlayXOwner` isolate multi-view teardown and Hot Reload (`reassemble()`).

## 5. Concurrency Locks

- `isActionLocked`: `executor.isBusy || isFieldChangeCycleActive || hasPendingFieldTextDebounce`.
- `isQueryLocked`: `executor.isBusy || (_pendingFilterDebounceModels.isNotEmpty && !isFieldChangeCycleActive)`.
- `checkFormEnable()` and `_checkBeforePatchFormFields()` remain on `executor.isBusy` to avoid `AbsorbPointer` flicker and hook-patch deadlocks.