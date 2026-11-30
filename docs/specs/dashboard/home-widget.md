# Home screen widget

## Goal
Asked 2026-11-30: write an entry without opening the app first.

## Behaviour
A 4 x 1 widget with **Expense**, **Income** and **Accounts**, each a deep link
(`hishab://app/add?type=expense`, `…income`, `/more/accounts`), the same as the
long press shortcuts, so App lock covers them. It shows **no amounts**. Texts
follow the phone's language.

## How
`QuickWidget.kt`, `res/layout/quick_widget.xml`, `res/xml/quick_widget_info.xml`.
No library. Can only be tried on a phone.
