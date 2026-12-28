<img src="docs/logo.svg" alt="Magpence logo, a magpie on yellow" width="112">

# Magpence

An offline budget tracker for Android, built with Flutter. An iPhone version is
planned.

Magpence keeps every record on your phone. There is no account to make and no
server behind it. Android's cloud backup is turned off for the app, so uninstalling
it deletes your records.

## What it does today

- Records expenses, income and transfers between your own accounts, with a
  category, date, time, note and tags
- Works out sums on the Add screen (+ − × ÷)
- Lists records by month, year or all time, with search and filters
- Lets you add, change and remove categories, tags and accounts, and put
  categories in your own order
- Keeps deleted records in a trash for 30 days
- Shows amounts in the currency you choose
- Has five colour themes, each in light and dark

## Planned

1. Monthly budgets, templates and recurring records
2. Charts, and a Home screen you can arrange
3. Import and export as xlsx or csv, an app lock, a widget and reminders
4. Sync with a Google Sheet you own, which you can also edit by hand
5. An iPhone release
6. On Android, reading bank SMSes with rules you define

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
| `test/ui` | That every theme is easy to read |
| `test/platform` | That the app ID stays the same, and that Android keeps records out of cloud backups |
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

Amounts are stored as whole thousandths of the currency unit, so totals never
drift by rounding and the currency can be changed safely.

## Licence

Copyright (C) 2026 sajitha-tj

Magpence is free software under the [GNU General Public License,
version 3](LICENSE). If you share your own version, you must share its code
under the same licence. An [added permission](APP-STORE-PERMISSION.md) allows
publishing it through app stores. It comes with no warranty.
