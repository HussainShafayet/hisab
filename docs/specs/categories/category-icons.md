# Category icons: more icons, emoji and photos

Phone feedback (2026-12-09): the category icons were too few (about 50).

## Behaviour
- The icon part of the category form has three tabs (`icon-tab-icons`,
  `icon-tab-emoji`, `icon-tab-photo`); it opens on the kind the category has.
- **Icons**: 211 icons in a box of their own (at most 232 high, so the colours
  stay in reach), with a search (`icon-search`) on the icon names; none match:
  *No icon has that name.* Each icon is `icon-<key>`.
- **Emoji**: a field (`emoji-input`) takes any emoji typed or pasted (the last
  one typed), and 60 common ones are one tap away (`emoji-<emoji>`).
- **Photo**: *Choose a photo* (`pick-photo`) opens the phone's file picker for
  jpg, jpeg, png, webp, gif, bmp or heic. A file over 10 MB is refused before
  it is read (*That photo is too big...*); one the phone cannot read says so
  (`photo-error`). The photo is made small (a PNG, at most 128 pixels a side)
  and kept in the database.
- Everywhere a category shows (`CategoryAvatar`) an emoji is drawn on the
  colour, and a photo fills the circle or rounded square.

## Rules
- Icon keys: an icon name from `categoryIcons`, `emoji:<emoji>`, or
  `image:<id>` of a row in `category_images`. An unknown key, or a photo that
  is gone, shows the plain category icon.
- Photos no category uses are removed when a category is saved with a photo
  or away from one.
- Schema 24 (with the goal changes) adds `category_images`. Backup format 17
  saves them as `categoryImages` (PNG in base64).
- No new package: the file picker was already there, and Flutter itself makes
  the photo small.
