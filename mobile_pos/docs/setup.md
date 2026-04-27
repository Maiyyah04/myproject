# Setup Guide

## 1. Flutter app

1. Open a terminal in `c:\Users\user\Desktop\UROA\myproject\mobile_pos`.
2. If the Android shell has not been generated yet, run `flutter create . --platforms=android`.
3. Run `flutter pub get`.
4. Ensure Android permissions for camera, Bluetooth, and storage are configured in the platform files before release packaging.
5. Run `flutter run --release` on a physical Android device for best scanner and printer testing.

## 2. First login

- Admin PIN: `1234`
- Cashier PIN: `1111`

## 3. Sample data

- JSON seed: `assets/data/sample_products.json`
- CSV import file: `assets/data/sample_products.csv`

## 4. Bluetooth thermal printer

1. Pair the printer in Android Bluetooth settings.
2. Open the app settings and store the printer name you want to use.
3. Use an ESC/POS-compatible 58mm printer for the included receipt formatting.

## 5. Offline behavior

- Products, users, settings, sales, and sync queue are stored in SQLite.
- Checkout never depends on internet access.
- Unsynced sales stay local until `Sync now` succeeds.

## 6. Optional sync server

1. Open a terminal in `c:\Users\user\Desktop\UROA\myproject\server`.
2. Run `npm install`.
3. Run `npm run dev`.
4. If testing on an Android emulator, keep `syncBaseUrl` as `http://10.0.2.2:4000`.
5. For a real device, update `syncBaseUrl` in `lib/src/core/constants/app_constants.dart` to your machine LAN IP.

## 7. Production hardening checklist

- Replace demo PIN storage with hashed PINs and secure local storage.
- Add Android runtime permissions and printer selection UX.
- Add automated tests for repositories and checkout rules.
- Configure signed APK or AAB builds.
- Point sync to a secured backend with authentication and conflict resolution.
