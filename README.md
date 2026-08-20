# Personal Finance Tracker

A clean, offline-first mobile application built with Flutter, Dart, Provider,
and SQLite. It records income and expenses, calculates totals and balance,
filters transactions, and stores all data locally on the device.

## Features

- Add income and expense transactions
- Categorize transactions and select their date
- Live income, expense, and balance summaries
- Filter the list by all, income, or expense
- Swipe-to-delete with confirmation
- Pull-to-refresh transaction history
- SQLite persistence for offline use
- Provider-based state management
- Material 3 responsive interface
- Unit tests for mapping, totals, loading, adding, and deleting
- GitHub Actions workflow for analysis and tests

## Screens and architecture

```text
lib/
  models/       Finance transaction data model
  providers/    Application state and calculated totals
  screens/      Main finance dashboard
  services/     Repository contract and SQLite implementation
  widgets/      Form, summary card, and transaction tile
```

The provider depends on a repository interface rather than directly on SQLite.
This keeps business logic easy to test and allows the storage implementation to
be replaced later by an API or cloud database.

## Run locally

1. Install Flutter 3.33 or newer from the
   [Flutter SDK guide](https://docs.flutter.dev/get-started/install).
2. From the project directory, generate the platform folders once:

   ```bash
   flutter create . --platforms=android,ios
   ```

3. Install packages and run the app:

   ```bash
   flutter pub get
   flutter run
   ```

The generated Android and iOS folders can be committed to the repository after
running `flutter create .` if you want a clone-and-run project for other users.

## Quality checks

```bash
flutter analyze
flutter test
dart format --set-exit-if-changed lib test
```

## Possible next improvements

- Monthly budgets and recurring transactions
- CSV/PDF export
- Charts by category and month
- Biometric application lock
- Optional cloud backup and multi-device sync

## License

MIT

## Push to GitHub

```bash
git init
git add .
git commit -m "Initial commit: Flutter finance tracker"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/personal-finance-tracker.git
git push -u origin main
```
