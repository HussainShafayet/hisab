# Modes: Simple, Standard and Full

**Main goal: the app is easy for the person.** Every choice below is made for
that first: fewer things on the screen, no question that is not needed, and
names that say who the mode is for.

**Status:** All four steps are built. Step 1: the registry, `featuresOf`, the
two settings, the providers. Step 2: More (its list, search and recent
chips), the Home sections and cards, the Home shortcut buttons, the customize
sheet and the Settings rows all follow the features that are on. Step 3: the
screens inside (add form, list, Reports, Budget, Accounts, Categories, Loans,
Backup) and the alerts follow them too (see *What step 3 gates*). Step 4: the
Modes page, the way in from More and Home, a new install starting in Simple with
one offer later, and the guide (see *What step 4 does*). A phone with no saved
mode is Full, so a person who had the app sees no change. The table of
which feature belongs to which mode is a proposal for the owner to change.

## Why
Taka Gelo Koi has grown to loans, goals, zakat, trips, investments, gold, split
a bill, challenges, audits and more. Someone who only wants to write down what
they spend opens More and sees all of it. A mode puts the app at the size of
the person: a new person starts **Simple**, and can go up whenever they want.

## What a mode is
- A mode decides **what is offered** (entries on More, cards on Home, optional
  parts of the add form, rows in Settings). It never deletes or changes data,
  and nothing stops working in the background.
- Three modes, each containing the one before it: **Simple** (সহজ),
  **Standard** (মাঝারি) and **Full** (পুরো). See Names.
- **Custom**: in Settings the person can switch single features on or off,
  whatever the mode. The mode then reads *Medium, 2 changed* and the choices
  are kept when the mode is changed again.

## Names
The owner chose these (2026-12-12), from five sets of names: they say how much
of the app is there, and nothing about the person.

| Shown as | Bangla | A line under the name | In code and in the saved setting |
|---|---|---|---|
| Simple | সহজ | *Write down what you spend and earn. Nothing else.* | `simple` |
| Standard | মাঝারি | *Plan bills, loans and goals too.* | `medium` |
| Full | পুরো | *Everything the app can do.* | `advanced` |

The rest of this spec, the table of features and the code say Simple, Medium and
Advanced: they are the code names of Simple, Standard and Full. The words on a
screen are the ones in this table (and in `bn_modes.dart` for the Bangla). The
saved names do not change, so a name can be changed later without touching a
saved setting.

## Rules
1. **Used means shown.** A feature that already has data stays on, in every
   mode: loans that exist, recurring rules, goals, investments, trips, a zakat
   day. Going down from Advanced to Simple hides what is not in use and says
   what it kept and why (*Stays on because it has your data: Loans, Recurring*). So a
   due bill or a loan reminder is never hidden *by a mode*. The person can still
   hide such a feature by hand (its switch on the Modes page, or nothing else):
   the switch asks first (*Hide Loans?*), says that the data stays saved, and
   says what also changes: the reminders of Loans, Credit cards, Zakat,
   Recurring and the daily reminder stop (`reminder_sync.dart` follows the
   feature), rules that add themselves keep adding, and a carry over that is on
   keeps working. The choice is `-loans`, kept like any hand choice. Turning it
   on again takes the choice away, because the mode and the data give it.
2. **Routes are never blocked.** A notification, the home-screen widget or a
   launcher shortcut that points at a screen opens it, mode or not. A mode
   removes the ways in, not the screens.
3. **Existing phones keep everything.** The saved mode is missing on a phone
   that had the app before modes, and *missing means Advanced*. Only a new
   install is asked (see First run). A backup made before modes restores as
   Advanced for the same reason.
4. **Instant and lossless.** Changing the mode needs no restart. Raising it
   brings back what was put away.
5. **Home is both.** What Home shows is the cards the mode offers minus the
   ones the person put away with *Choose what Home shows*. That sheet lists only
   the cards the mode offers.
6. **Fun mode stays its own switch** (Takka, jokes, motion, sounds). Hide
   income, hide balances and app lock are privacy, not features: they are in
   every mode.

## Which feature starts in which mode
"Starts in" is the lowest mode that has it. The Bangla names of the features are
the ones in the app already.

| Feature | Where it shows | Starts in |
|---|---|---|
| Add income, expense, transfer; calculator keypad, quick categories, note suggestions, the one-line quick type | Add form | Simple |
| Accounts: cash, bank, mobile wallet; opening balances; below-zero warning | More, Home | Simple |
| Categories (the ready tree, add, edit, icons) | More | Simple |
| Transactions list, month switch, search | Tab | Simple |
| Budget: month budget and category budgets; budget alerts (nearly used, crossed) | Tab, alerts | Simple |
| Reports: where the money went, month by month | Tab | Simple |
| Home: balance, wallet strip, quick entries, safe to spend, today and this week, recent, Get started | Home | Simple |
| Backup and export, automatic backup, Google Drive backup and its first question | More, Home | Simple |
| Settings, Help & guide, What's new, language, theme, text size | More | Simple |
| Launcher shortcuts and the home-screen widget | Phone | Simple |
| Search filters (by account, category, amount, date) | Search | Medium |
| Paste an SMS; Add several; Split over categories; Photo of the receipt | Add form | Medium |
| Recurring rent, bills and salary; their reminders | More, Home | Medium |
| Loans (dhar / baki): parts, charges, reminders | More, Home | Medium |
| Savings goals and festival funds | More, Home | Medium |
| Credit cards: limit, bill day, bill reminders | Accounts, alerts | Medium |
| Budget extras: carry over, pace, *Can I afford it?* | Budget, Home | Medium |
| Reports extras: by account, income by category, savings rate, the year view | Reports | Medium |
| How long your money lasts | Home | Medium |
| Home shortcuts row | Home | Medium |
| Top spending on Home (`homeTopSpending`; in Reports in every mode) | Home | Medium |
| Bazar list with remembered prices | More | Medium |
| Zakat and its yearly reminder | More, alerts | Medium |
| CSV import | Backup | Medium |
| Daily reminder, alert sounds, notification history (the bell) | Settings, Home | Medium |
| Dollar spending on a card (USD, the rate) | Add form, Accounts | Advanced |
| Investments, a share of a profit, someone else's money in one | More, Home | Advanced |
| Gold & silver | More | Advanced |
| Trips & events (tags); Split a bill | More, Add form | Advanced |
| Bazar list from a Google Form | Bazar | Advanced |
| How it felt: the marks and the card | Add form, Home | Advanced |
| Insights & habits, Month wrapped, Challenges, Badges and streaks; habit and wrapped alerts | More, Home, alerts | Advanced |
| Check the balance and its weekly nudge, Entries to check | More, alerts | Advanced |
| Choosing several transactions, bulk edit, merge and tidy categories, CSV import tools | Lists, Categories, Backup | Advanced |

Splitting a bill makes loans, so Split a bill needs Loans: turning it on turns
Loans on, and turning Loans off with Split a bill on says so first.

## Screens
- **First run** (new install only): no question. The app starts in Simple (see
  Decision 3). After twenty entries Home offers once to look at more.
- **Settings > Modes** (a new first page of the Settings menu, `SettingsPage.modes`):
  the three modes as radio cards, each with what it adds. Picking one changes
  the mode at once and a message says what came or went (*Standard mode is on.
  Added: Loans, Goals, Recurring and 9 more.* / *Simple mode is on. Put away:
  ...*) with **Undo**; picking the mode that is on says nothing. When some
  features were changed by hand, the card of the mode that is on says so
  (*2 features changed by hand*) with *Use the mode only*. Under the cards *Pick
  features one by one*: the groups (Money, Plans and shopping, Trips and
  sharing, Faith, For fun, Entering, Reports, Home, Tools, Alerts) are folded,
  each saying *N of M on*. A group opens to its switches, each with a line on
  what the feature is (`featureHelp`) and *Starts in Standard mode / Full
  mode*. A feature that has data shows *Has your data, so it is on*; its switch
  works and asks first (Rule 1); when it was hidden by hand it says *Hidden.
  Your data is saved.*
- **More** has a folded part before its last row, **Turned off** (*N features
  you can turn on*): the entries the mode does not show, and the ones hidden by
  hand, each with its line and a *Turn on* button. *Turn on* switches on only
  that feature (what it needs comes with it), says *Loans is on.* with an *Open*
  button, and the entry is in its group at once. The part stays open when a
  group is added above it. It is not there when nothing is off (Full).
  In Simple and Medium More ends with a quiet row *More features: change
  mode*. The search on More (`More list` spec) finds what the mode offers, and
  under *Turned off* the features that are off, with the same button.
- **Choose what Home shows** gets the same row at its end.
- **Help & guide** keeps every topic visible so a person can learn what is
  there; a topic whose feature is off carries a small chip (*Medium*,
  *Advanced*) and a *Turn on* button.
- **What's new**: one line when the version ships. Existing phones get no
  question and lose nothing.

## How it is built
- `AppFeature` (enum, one value per row above) in
  `lib/features/settings/domain/app_features.dart`, each with its group, the
  lowest `FeatureMode`, whether it has a switch (what is always there has none)
  and what it needs (`requires`: splitting a bill needs loans, dollars need a
  credit card, CSV tools need CSV import, the bazar Google Form needs bazar).
- `FeatureOverrides.set(feature, on, mode, inUse:)` treats a feature that has
  data as given by the mode, so hiding it is a choice (`-loans`) and showing it
  again takes the choice away. `turnedOn` and `turnedOff` pass it on;
  `turnFeatureOn(ref, feature)` reads what is in use itself.
- `FeatureUsage` (`settings/data/feature_usage.dart`) says what has data
  (Rule 1): loans, recurring rules, goals, investments, trips, bazar items, gold,
  challenges, a CSV import, a credit card that is not archived, dollars, a
  feeling written on an entry, a zakat choice, the bazar Google Form, a budget
  that carries over, the daily reminder. A tool with nothing to keep (Insights,
  Add several, bulk edit) is never "in use".
- `FeatureMode { simple, medium, advanced }` and the pure function
  `featuresOf(mode, overrides, inUse) -> Set<AppFeature>`: the mode's set, plus
  or minus the overrides, plus what is in use. No Flutter, easy to test.
- Two settings, in the backup (the person's choices, not device settings):
  `feature_mode` (`simple`, `medium`, `advanced`; missing = advanced) and
  `feature_overrides` (comma separated, `+zakat,-bazar`).
- `featureOnProvider(AppFeature)` (a family) and `featuresProvider`
  (`presentation/providers/feature_providers.dart`), watching the two settings
  and `featuresInUseProvider`, which follows the database and only emits when
  the set changes. Until it is known what is in use, every feature counts as
  on, so nothing in use is put away for a moment at start.
- One place per surface reads it; nothing else knows the modes:
  - **More**: the entry list is filtered (and the search on More).
  - **Home**: `HomeSection` gets a feature for each section; the hidden set the
    screen uses is `homeHidden` plus the sections of features that are off.
  - **Add form**: the buttons and fields for SMS, Add several, dollars, tag and
    feeling are built only when their feature is on.
  - **Budget and Reports**: the extra cards and tabs.
  - **Settings**: rows of an off feature are left out.
  - **Alerts and reminders**: `reminder_sync.dart` sends the reminders of
    recurring rules, loans, credit cards, zakat and the daily one only while
    their feature is on. They are on when there is data (Rule 1), unless the
    person hid the feature by hand. The alert kinds of a feature that was never
    used are not sent.
- Routes keep working (Rule 2): there is no route guard.

## Tests (planned)
- `featuresOf`: each mode holds the one below it; overrides add and remove;
  Rule 1 keeps a feature that has data; a missing mode gives Advanced; Split a
  bill pulls Loans in.
- The registry: every `AppFeature` has a group, a mode and a Bangla name; every
  More entry and every `HomeSection` is tied to a feature (so a new screen
  cannot be added without a mode).
- Widget tests: Simple hides Loans on More and the Home plans card; Advanced
  shows them; a phone with loans in Simple still shows Loans; changing the mode
  changes Home at once; the first-run sheet appears once on a new install and
  never on a phone that had the app.
- The test helper `pumpAppWithDatabase` sets the mode to Advanced unless a test
  says otherwise, so the existing tests keep what they see.
- The Bangla coverage test (new texts in `bn_modes.dart`).
- `test/features/settings/presentation/modes_clearer_test.dart`: folded groups
  with the count, a line and the start mode for every switch, the message and
  Undo of a mode change (up, down, same mode), the changed-by-hand line on the
  card, Turned off on More (Turn on, Open, Full has none, hidden by hand, the
  search), hiding a feature with data (More, the loan stays, the choice goes
  away when turned on), the loan reminders stop and come back, and 320 / 360 dp
  with text x1 and x2. `feature_choices_test.dart` covers `inUse`.

## Steps (each one a milestone, each ends with tests and its spec)
1. Registry, `featuresOf`, the two settings, providers. No screen changes.
2. More list, the search on More, Home sections, Settings rows. **Built.**
3. Add form, Budget and Reports, alerts. **Built.**
4. Settings > Modes, a new install in Simple and the offer on Home, the *More
   features* rows, guide chips, Bangla, user guide (English and Bangla).
   **Built.** What's new is left for the release that ships it.

## What step 4 does
- **Settings > Modes** is the first page of the Settings menu
  (`SettingsPage.modes`). Three cards (*Simple mode*, *Standard mode*, *Full
  mode*) each with its line and what it adds; tapping one changes the mode at
  once and keeps the choices made by hand. *Stays on because it has your data: …*
  names what the mode would put away but has data in it. When some features
  were changed by hand it says *N features changed by hand* with *Use the mode
  only* to clear them. Under that, *Pick features one by one*: a switch for
  each of the 31 features, in folded groups (see Screens). A feature with data
  is on and can be hidden after a question (Rule 1). Turning a feature off that
  another needs (Loans for Split a bill) asks first and turns the other off too. A
  hand choice that equals what the mode gives is not kept, so *changed by
  hand* counts real changes only.
- **The way in:** the quiet row *More features: change mode* ends More (also
  under the search results) and *Choose what Home shows*. It shows the mode
  now and is not shown in Full.
- **A new install starts in Simple:** the real `AppDatabase()` saves Simple when
  it creates the database (`startInLight`), and *Delete all data* does the
  same, as it puts back "what a new install has". A phone that had the app
  before has no saved mode, which is Full. A backup restore brings the mode of
  the backup, or none (Full) for one made before modes.
- **The offer on Home:** in Simple, with no feature picked by hand, after
  twenty entries, once, a card *Want more from Taka Gelo Koi?* with *Take a
  look* (opens the Modes page) and *Not now*. Either puts it away for good
  (`mode_asked`, which travels in a backup, unlike `drive_asked`). It sits in
  Home's attention bar. Only the entries count (not 14 days), because the
  count is already at hand.
- **Guide:** a topic *Modes: Simple, Standard and Full*. A topic of a feature
  that is off keeps its place and carries a chip with the mode it starts in;
  its page says so and has *Turn on*, which switches the feature on by hand.
  The topics tied to a feature: loans, split, goals, recurring, trips,
  investments, bazar, zakat, metals, challenges, data-check and fun (badges).
- **Names:** the lightest mode is called *Simple mode* (সহজ মোড), not *Simple*:
  *Simple* is the light theme (Settings > Appearance), and a person looking for
  one found the other. (It was *Simple mode* until December 2026.) Bangla is in
  `bn_modes.dart`.
- Not done: the 14-day part of the offer, and a What's new line.
## Offers from your entries
Home can offer one feature the mode does not show, when the entries show the
person may want it. It is separate from the general *Want more?* question.

- **Signals** (`offerSignal`, `settings/domain/feature_offer.dart`), read from the
  entries of the last 120 days, never from adjustments:
  - *Loans*: two notes with dhar, baki, udhar, loan, lent, borrow (whole words)
    or ধার, বাকি, ঋণ, উধার.
  - *Recurring*: the same amount (at least ৳300) in the same category, once or
    twice a month, in three months. A thing bought every day is not a bill.
  - *Zakat*: one note with zakat, jakat or যাকাত.
  - *Investments*: two notes with invest, DPS, FDR, sanchaypatra, mutual fund,
    stock or বিনিয়োগ, ডিপিএস, এফডিআর, সঞ্চয়পত্র.
  - *Gold & silver*: one note with gold, silver, sona, bhori or সোনা, স্বর্ণ,
    রুপা, ভরি.
  They are tried in that order and the first that fits is offered.
- **When** (`nextFeatureOffer`): at least 10 entries in the window; the feature
  is off; the person never chose for it by hand (neither on nor off); it was not
  put away twice; 30 days passed since its first *Not now*; no offer was put
  away in the last 7 days.
- **The card** (`FeatureOfferCard`, in Home's attention bar under *More
  features*): a question (*Keeping track of dhar?*), a line on what was seen and
  what the feature does, *Turn on* and *Not now*. *Turn on* switches on just that
  feature (what it needs comes with it) and opens its screen. *Not now* is saved
  in `feature_offers` (`loans=2026-12-25/1`), which travels in a backup. A second
  *Not now* ends that offer.
- **One at a time:** while an offer shows, the general question waits; for a
  week after any *Not now* neither of them shows.
- **Privacy:** the entries are read on the phone and nothing is sent. The guide
  (*Offers from Home*) says so.
- Tests: `test/features/settings/domain/feature_offer_test.dart` (the signals,
  the record, the rules) and `.../presentation/feature_offer_ui_test.dart` (Home).

## What step 3 gates
- **Add form:** the SMS button (`smsPaste`), the Add several button
  (`addSeveral`), the dollar field of a card (`dollars`), and the fold *More
  details*: the trip (`trips`) and the feeling (`feelings`). With neither, the
  fold is not drawn. A fee on a transfer is not an extra and stays.
- **Transactions list:** the Filter button (`searchFilters`; it stays while a
  filter is on, e.g. when a report opened the list, so it can be cleared) and
  *Select several* in the row menu (`bulkEdit`). Search stays in Simple.
- **Reports** (`reportsExtras`): the Month / Year switch, spending by account,
  the income side of the category chart and tree, and the savings-rate chip.
  Simple keeps the totals, expenses by category, the top expenses and the
  month by month bars.
- **Budget** (`budgetExtras`): the pace chip, *Month may end at*, the carry
  over switch, and on Home *Can I afford it?*. The bar, the left-per-day figure
  and the category budgets stay in Simple.
- **Accounts:** *Credit card* is not a kind to pick in Simple (`creditCards`),
  unless the account being edited already is one.
- **Categories:** *Merge doubled categories* and *Merge into…* (`categoryTidy`).
- **Loans:** the *Split a bill* button (`splitBill`).
- **Backup:** *Import from CSV* (`csvImport`). Export stays. *Undo last import*
  shows whenever an import exists.
- **Alerts:** the habit alert (`insights`), the month-wrapped alert
  (`wrapped`) and the weekly count reminder (`balanceAudit`) only come when
  their feature is on. Bill, loan, credit card and zakat reminders follow
  their data (Rule 1), and the budget alert is Simple. The sync runs again only
  when one of these features changes, not with every entry.
- `csvTools` has no screen of its own yet, so nothing is gated by it.

## Decisions for the owner
1. The mode of each feature in the table (it is a proposal). ~~Loans and
   Zakat~~ Decided: Standard (medium). Still open: Month wrapped (Standard?),
   Split a bill.
2. ~~The names~~ Decided: Simple, Standard, Full (সহজ, মাঝারি, পুরো). See Names.
3. ~~Ask on first run~~ Decided (2026-12-12): **start in Simple with no
   question**, and offer more once, with a card on Home, later.
4. ~~Fun mode in Simple~~ Decided: on, as today. Fun mode stays its own switch.
5. Rule 1 (a feature in use stays on). It is the safe choice; the cost is that a
   long-time user sees little change when they pick Simple.
