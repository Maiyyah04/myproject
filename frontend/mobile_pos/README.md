# Mobile POS

Offline-first Flutter POS system for Android supermarket devices with barcode scanning, Bluetooth thermal receipt printing, local SQLite storage, backup and restore, and optional Express sync.

## Folder structure

```text
mobile_pos/
  assets/data/              Sample CSV and JSON product data
  docs/                     Setup notes
  lib/
    src/app/                App shell and Riverpod providers
    src/core/               Constants and theme
    src/data/               SQLite services, models, repositories
    src/features/auth/      PIN login
    src/features/cart/      POS and checkout flow
    src/features/products/  Product CRUD and CSV import
    src/features/reports/   Daily sales and top products
    src/features/settings/  Backup, restore, settings, sync
    src/features/sync/      Offline sync controller
```

## Included features

- Product CRUD with SQLite-backed search by name or barcode
- CSV import from device storage
- Offline-first checkout with persistent sales records
- Phone camera barcode scanning through `mobile_scanner`
- Bluetooth thermal printing using ESC/POS-compatible commands
- PIN login and role-based admin/cashier access
- Daily revenue and top-selling product reports
- JSON backup and restore
- Optional Express sync service for pushing sales and refreshing products

## Quick start

1. Install Flutter 3.22+ and Android SDK.
2. If this folder does not yet have `android/`, run `flutter create . --platforms=android`.
3. From `mobile_pos`, run `flutter pub get`.
4. Connect an Android device and run `flutter run`.
5. Login with `1234` for admin or `1111` for cashier.
6. Import more products from `assets/data/sample_products.csv` if needed.

More setup detail is in `docs/setup.md`.
