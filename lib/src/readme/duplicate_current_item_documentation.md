# Duplicate Current Item

`flutter_artist` provides a built-in **Duplicate Current Item** workflow that lets users clone the currently selected record into a new, unsaved creation-mode draft without mutating the original item.

This feature is designed to mirror desktop-grade enterprise forms (such as Oracle Forms), combining state isolation, selective field clearing, keyboard shortcuts, and clear visual feedback so users always know they are working on a new copy.

---

## 1. Overview & Behavior

When a user triggers Duplicate on a `Block` with an active `currentItem`:

1. **Preserves current field values:** Existing form field values are carried over into the new draft.
2. **Clears the selection:** `block.currentItem` is cleared so the original record is no longer selected in `BlockItemsView`.
3. **Switches to creation mode:** The form transitions to `InternalFormMode.creation` (`formModel.isNew == true`) and marks `formModel.isDuplicatedDraft == true`.
4. **Clears non-duplicable fields:** Any property declared with `copyOnDuplicate: false` is reset to `null` both in `FormModelStructure` and on the visible UI (`FormBuilderState`).
5. **Provides positive user feedback:**
   - Displays a toast notification: *"Duplicated as a new draft. Review changes and save."*
   - Renders a theme-aware banner above the form: **`Duplicated Draft · Unsaved`** (using `colorScheme.tertiaryContainer` / `onTertiaryContainer`).
   - Moves keyboard focus to the `BlockFormView` region so the user can edit immediately.

---

## 2. Controlling Which Fields Are Copied (`copyOnDuplicate`)

Every `FormPropDef` accepts a `copyOnDuplicate` flag (default: `true`). Set it to `false` for unique identifiers, server-generated timestamps, audit fields, or attached files that should not be copied to the new draft.

```dart
@override
FormModelStructure defineFormModelStructure() {
  return FormModelStructure(
    plainPropDefs: [
      PlainFormPropDef<String>(
        propName: 'id',
        copyOnDuplicate: false, // Cleared when duplicating
      ),
      PlainFormPropDef<String>(
        propName: 'code',
        copyOnDuplicate: false, // Force user to enter a new unique code
      ),
      PlainFormPropDef<String>(
        propName: 'name',
        // copyOnDuplicate defaults to true
      ),
      PlainFormPropDef<DateTime>(
        propName: 'createdAt',
        copyOnDuplicate: false,
      ),
    ],
    optPropDefs: [
      ManagedOptFormPropDef<DepartmentInfo>.singleSelection(
        propName: 'department',
        // Preserved on duplicate
      ),
    ],
  );
}
```

> **Tip:** Leaving `copyOnDuplicate: true` for reference/option properties (like `department` or `category`) lets users clone repetitive records quickly while still clearing primary keys and unique fields.

---

## 3. Enabling the Duplicate Button & Shortcut

### Control Bar Configuration

Enable the Duplicate button in `BlockControlBarConfig`:

```dart
const BlockControlBarConfig(
  allowRefreshButton: true,
  allowQueryButton: true,
  allowCreateButton: true,
  allowDuplicateButton: true, // Enable Duplicate button
  allowEditButton: true,
  allowSaveButton: true,
  allowResetFormButton: true,
  allowDeleteButton: true,
  allowBackButton: false,
  allowDebugFormModelInspectorButton: true,
)
```

### Keyboard Shortcut

The default mnemonic shortcut for Duplicate is **`Shift + D`**.

---

## 4. State Lifecycle & `isDuplicatedDraft`

`FormModelStructure` tracks `_isDuplicatedDraft` alongside `_internalFormMode`, exposed on `BaseFormModel` via:

```dart
bool get isDuplicatedDraft => _formModelStructure.isDuplicatedDraft;
```

### When is `isDuplicatedDraft` cleared?

| Action | `isDuplicatedDraft` |
| --- | --- |
| Duplicate current item | Set to `true` |
| Save succeeds (`_updateInitialFormDataAfterSaveSuccess`) | Reset to `false` |
| Reset form (`resetForm()`) | **Preserved** (`true`) so the user still knows it is a duplicated draft |
| Clear form / leave creation mode | Reset to `false` |
| Normal Create (`prepareFormToCreateItem`) | `false` |

---

## 5. Creation Mode Banner (`showCreationBanner`)

Because a toast notification disappears after ~2.2 seconds, `BaseFormViewBuilder` renders a persistent, theme-aware banner above the form whenever `formModel.isNew` is `true`:

- **Normal creation:** `New Item · Unsaved` (`primaryContainer` / `onPrimaryContainer`)
- **Duplicated draft:** `Duplicated Draft · Unsaved` (`tertiaryContainer` / `onTertiaryContainer`)

All colors are sourced strictly from `Theme.of(context).colorScheme` to ensure consistent contrast across Light and Dark modes.

### Disabling the Default Banner

If your screen provides its own custom header or status indicator, disable the built-in banner via `BlockFormViewConfig`:

```dart
const BlockFormViewConfig(
  showCreationBanner: false,
)
```

---

## 6. Inspecting Mode via `FormModel`

In your `BlockFormView` or custom widgets, you can distinguish between editing an existing item, creating a blank item, and editing a duplicated draft:

```dart
if (formModel.isDuplicatedDraft) {
  // User is editing an unsaved copy of a previous record
} else if (formModel.isNew) {
  // User is creating a brand-new record
} else {
  // User is viewing/editing an existing record
}
```