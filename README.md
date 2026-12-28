# Magpence

An offline budget tracker for Android and iPhone, built with Flutter.

Magpence keeps every record on your phone. There is no account to make and no
server behind it.

## What it does today

- Records expenses, income and transfers between your own accounts, with a
  category, date, time, note and tags
- Works out sums on the Add screen (+ − × ÷)
- Lists records by month, year or all time, with search and filters
- Lets you add, change, reorder and remove categories, tags and accounts
- Keeps deleted records in a trash for 30 days
- Shows amounts in the currency you choose
- Has five colour themes, each in light and dark

## Planned

1. Sync with a Google Sheet you own, which you can also edit by hand
2. Monthly budgets, templates and recurring records
3. Charts, and a Home screen you can arrange
4. Import and export as xlsx or csv
5. On Android, reading bank SMSes with rules you define

## Building it

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or later
and the Android SDK.

```sh
flutter pub get
flutter run
```

After changing a table in `lib/data/database.dart`, generate its code again:

```sh
dart run build_runner build
```

Once the app has been released, a change to a table also needs a higher
`schemaVersion` and a migration.

## Testing it

```sh
flutter test
```

| Folder | What it checks |
| --- | --- |
| `test/domain` | The calculator, money, periods, totals and filters |
| `test/data` | Saving, the trash, accounts, categories and tags, and that databases from earlier versions still open |
| `test/app` | The whole app, used through its screens on a phone at a fixed date |

The app tests tap and type through `AppDriver` in `test/support/app.dart`.
Run the suite before each change is merged, and add a test with each new
feature or fix.

## How the code is laid out

| Folder | What is in it |
| --- | --- |
| `lib/domain` | Money, the calculator, periods and records, with no Flutter in them |
| `lib/data` | The SQLite database, and the store that the screens read from |
| `lib/ui` | The screens, themes and icons |
| `test` | The tests, described above |
| `tool` | A script that draws the launcher icons |

Amounts are stored as whole thousandths of the currency unit, so totals never
drift by rounding and the currency can be changed safely.
