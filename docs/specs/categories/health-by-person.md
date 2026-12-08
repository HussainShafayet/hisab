# Health by person

Asked on 2026-12-07: "wife category under health related category add kora
jay? family member wise health er tree hole kemon?", then "default category te
health tree boshiye dao" and "merge kore dio jate problem na hoy".

## The tree
*Health* has a group for each person, so the category totals and Reports show
whose health cost how much:

- **Myself** (icon person): Medicine, Doctor, Tests, Hospital.
- **Wife**: Medicine, Doctor, Tests, Hospital, Pregnancy checkup, Delivery.
- **Husband**: Medicine, Doctor, Tests, Hospital.
- **Children**: Medicine, Doctor, Tests, Hospital, Vaccine.
- **Parents** (icon elderly): Medicine, Doctor, Tests, Hospital.
- Kept once, for everyone: Dental, Eye care.

Hospital is in each person (asked on 2026-12-08: "hospital e to family member
je kew split korle kemon hobe?"): it is the biggest health cost, so a person's
total would mean little without it. An operation goes in Hospital; there is
no Surgery category.

A person's word in a quick entry picks that person's own category: "bou
oshudh 300" goes to *Health > Wife > Medicine*, "ammu doctor 800" to *Parents
> Doctor*, "baccha hospital 5000" to *Children > Hospital* (see
transactions/quick-type.md). *Myself* comes first: a quick entry with no person in it (`medicine 200`,
`dawa 150`, `doctor 800`, `hospital 5000`) goes to Myself, the first match. The words table of
`suggestParent` points medicine, dawa, oshudh and pharmacy at *Myself >
Medicine*, doctor and daktar at *Myself > Doctor*, test, lab, xray and scan at
*Myself > Tests*, hospital, clinic, surgery and operation at *Myself >
Hospital*, and vaccine and tika at *Children > Vaccine*.

The leaves are *Doctor* and *Tests*, not *Doctor & tests*: a name with "&" is a
group of the things it names (split-and-deduplicate.md). Pregnancy checkup,
Delivery and Vaccine left *Family & gifts > Wife / Children*, which keep only
what is not about health (pocket money, baby food, diapers, toys...).

These names repeat on purpose in each person: the Look-alikes step of the
tidy-up leaves the person groups in *Family & gifts* and in *Health*, and
everything inside them, alone (`isPersonGroup`, `CategoryTidy.healthPeople`).

## Older installs (schema 23, `CategoryTidy.healthByPerson`)
On updating to schema 23 `tidyCategories` runs once more (and the wand button
runs the same step at any time). Categories are moved, not copied, so every
transaction, budget, repeating entry and challenge stays with them; when the
place already has one of that name, the two are merged.

1. *Health > Medicine* and *Health > Hospital* go into *Health > Myself*
   (made when missing); *Health > Surgery* joins *Myself > Hospital* (or
   becomes it when there is none).
2. The old *Health > Doctor & tests* is split into *Myself*: *Doctor visit*
   becomes *Doctor*, *Lab tests* becomes *Tests*. *X-ray* and *Scans* go inside
   *Myself > Tests* when something uses them, and are archived when nothing
   does. The old group is then archived when empty and unused, joins *Myself >
   Doctor* when it has entries of its own, and moves into *Myself* whole when
   the person made something inside it.
3. Medicine, Doctor (or Doctor & tests), Tests, Hospital, Surgery (into
   Hospital), Pregnancy checkup, Delivery and Vaccine inside *Family & gifts > Wife / Husband / Children* move into that
   person's group in Health (Doctor & tests becomes Doctor).
4. An install made with the defaults then gets what it lacks (Husband, Parents,
   and Medicine / Doctor / Tests / Hospital for everyone), as *Add them* does.

All the old health entries for everyone land in *Myself*: only the person knows
whose they were. The guide says to select them in Transactions and change the
category when some were for someone else. A budget on *Family & gifts* no
longer counts Pregnancy checkup, Delivery and Vaccine; one on *Health* does.

## Tests
- `test/features/categories/data/category_tidy_test.dart` (health by person)
- `test/core/database/migration_test.dart` (upgrading from version 22)
- `test/core/database/category_fixes_test.dart` (the defaults)
- `test/features/categories/data/parent_suggestion_test.dart`
- `test/features/transactions/domain/quick_entry_test.dart`
