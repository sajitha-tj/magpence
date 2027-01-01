<img src="docs/logo.svg" alt="Magpence logo, a magpie on yellow" width="112">

# Magpence

A simple, private budget tracker built for Android, with Flutter.

Track your spending, income and accounts in one place. Magpence works offline,
needs no sign-up, and keeps your data on your phone.

## Get it

Download the APK from the [latest
release](https://github.com/sajitha-tj/magpence/releases/latest) and open it on
your phone. It is for phones with a 64-bit ARM processor, which nearly all
recent ones have.

## What it does today

- Records expenses, income and transfers between your own accounts, with a
  category, date, time, note and tags
- Works out sums on the Add screen
- Lists records by month, year or all time, with search and filters
- Lets you add, change and remove categories, tags and accounts, and put
  categories and accounts in your own order
- Sets a budget for a month, for the categories you pick, and shows how much you
  can spend per day for the rest of it
- Saves budgets as templates to use again, or in every new month
- Adds recurring expenses, income and transfers between your accounts on their
  dates, or asks you first
- Works out the interest that an account earns, and adds it once you approve
- Follows a fixed deposit until it matures, estimates what it will come to, and
  then asks you what happened to the money
- Asks once a year whether your balances match, also those of accounts you keep
  separate, and adds what's missing
- Shows where your money goes in a month or a year, by category, day, month and
  tag, and how that compares with the one before
- Adds up everything since your first record, and shows which months usually cost
  you the most
- Saves everything to a backup file, and brings it back on this phone or another
- Exports records as xlsx or csv for a month, a year or any dates, and imports
  them from Magpence or another app, after showing you what will be added
- Keeps deleted records in a trash for 30 days
- Shows amounts in the currency you choose
- Keeps an account separate if you like, also one in another currency, so that
  only what you move out of it or into it counts
- Looks up live exchange rates for such an account, only if you turn that on
- Locks with your phone's fingerprint, face or PIN, only if you turn that on
- Reminds you to record your day, pay upcoming bills, approve waiting records and
  make a backup, each only if you turn it on
- Lets you choose the cards on Home and drag them into your own order
- Has widgets for your home screen, to see your budget, your month, your
  spending this year and your money over time, and to add a record quickly
- Has five colour themes, each in light and dark

## Planned

1. Sync with a Google Sheet you own, which you can also edit by hand
2. An iPhone release
3. On Android, reading bank SMSes with rules you define

## Building it

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50.4 or later
and the Android SDK.

```sh
flutter pub get
flutter run
```

This installs "Magpence Dev", which has its own records and can stay next to
the published app.

A release build works too, but without the release key Android won't install it
over the published app. Whoever publishes Magpence keeps that key outside this
folder, and its details in `android/key.properties`, which git ignores:

```properties
storeFile=C:/path/to/the/key.p12
keyAlias=magpence
password=the password of the key
```

After changing a table in `lib/data/database.dart`, generate its code again:

```sh
dart run build_runner build
```

The app has been released, so a change to a table also needs a higher
`schemaVersion` and a migration.

## Testing it

```sh
flutter test
```

Saving a file safely, the widgets and the times of reminders are Android's own
code, so their tests run in `android`:

```sh
./gradlew :app:testDebugUnitTest
```

| Folder | What it checks |
| --- | --- |
| `test/domain` | The calculator, money, periods, totals, filters, budgets, repeating dates, interest and fixed deposits |
| `test/data` | Saving, the trash, accounts, exchange rates, categories, tags, budgets, recurring records, interest, backups, and exported and imported files, and that databases from earlier versions still open |
| `test/ui` | That every theme is easy to read, and what widgets and reminders say |
| `test/platform` | That the app ID stays the same, that git ignores the release key, that the app asks only for the permissions it needs, that only one file can use the internet, and that Android keeps records out of cloud backups |
| `test/app` | The whole app, used through its screens on a phone at a fixed date |

The app tests tap and type through `AppDriver` in `test/support/app.dart`.
Run the suite before each change is merged, and add a test with each new
feature or fix.

## How the code is laid out

| Folder | What is in it |
| --- | --- |
| `lib/domain` | Money, the calculator, periods and records, with no Flutter in them |
| `lib/data` | The SQLite database, the store that the screens read from, the backup, xlsx and csv files, the live rates, and the links to the phone's lock, reminders and widgets |
| `lib/ui` | The screens, themes and icons |
| `test` | The tests, described above |

Amounts are stored as whole thousandths of the currency unit, so totals never
drift by rounding and the currency can be changed safely.

## License

Copyright © 2026 Sajitha Jayawickrama

Magpence is licensed under the [GPL-3.0](LICENSE), with an [added
permission](APP-STORE-PERMISSION.md) for app stores.
