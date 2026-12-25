# Add / edit category

## Goal
Making a category is visual and quick, and putting it inside another category
is a choice from a list, not a guess.

## Behaviour
- A preview at the top: the icon on its color, the name as typed ("Category
  name" until then) and where it is ("Expense · top level" or "Inside Food ›
  Groceries").
- **Name**; **Expense / Income** (fixed once the category exists, because old
  transactions depend on it).
- **Inside**: a field that opens a sheet with the places the category can go,
  as a tree with search, and "Top level" as the first row. The sheet has no
  "New category" button. Where it is now is checked.
- **Icon** and **Color** pickers.
- The Add category / Save changes button is pinned below the form.
- "Add sub-category" from the list opens the form with Inside already set and
  the parent's icon and color. A category saved from here returns its id, so
  the transaction form can choose it at once.

- **Name in Bangla (optional)** comes under the name when the app has no Bangla
  for it and it is not written in Bangla already. The lists show it when the
  app is in Bangla; in English the name stays. The preview and the sentence use
  it too. Emptying it takes it away; renaming the category takes it along.

## How the Bangla name is kept
- One setting, `category_names_bn` (JSON, lower-case name → Bangla), so it needs
  no column, goes along in a backup by itself, and goes with Delete everything.
  Two categories with the same name share it.
- `categoryLabel` asks the person's names first, then the app's. They are plain
  state like the language (`setOwnBanglaNames`): read before the first frame,
  set by the save itself, and set again by `HishabApp` when a restore brings
  others (the screens are then built again).
- Names in Bangla also work in the one-line entry and in search.

## Rules
- The places offered are `categoryParentProblem(...) == null`: not itself or
  anything inside it, same type, not archived, within five levels. The current
  parent stays offered even if it was archived since.
- Switching the type forgets the chosen place.

## Tests
- `test/features/categories/presentation/own_bangla_name_test.dart`
- `test/features/categories/presentation/categories_screen_test.dart`
  (groups "adding a category", "editing a category", "categories inside
  categories", "the category form")
- `test/features/transactions/presentation/small_screen_test.dart`

## The form leads the way (2026-12-25)

Like the entry form, one button at the bottom (`FormSaveBar`) names what is
missing and goes there, and becomes the save button once the form is ready, with
one sentence above it that says what saving does. Errors show in the same place.

The preview at the top takes the chosen color. Step: *Write the name*. The
sentence says where it goes: "Fuchka goes inside Food."
The suggestion's button moves under its words when the text is large.
