import 'package:flutter/foundation.dart';

import '../../data/models/app_settings.dart';

class AppConstants {
  static const String appName = 'Lulu Supermarket POS';
  static const String supermarketName = 'Lulu Supermarket';
  static const String supermarketAddress = 'Pwani Mchangani, Zanzibar';
  static const String supermarketPhone = '+255 716 607 080';
  static const String supermarketTin = 'TIN: ADD-YOUR-TIN';
  static const String supermarketVrn = 'VRN: ADD-YOUR-VRN';
  static const String terminalName = 'Terminal 01';
  static const String supermarketSlogan = 'Quality goods, friendly prices';
  static const double defaultTaxRate = 0.0;
  static const String currency = 'TZS';

  static AppSettings get defaultSettings => AppSettings(
        taxRate: defaultTaxRate,
        darkMode: false,
        bluetoothPrinterName: null,
        lastSyncAt: null,
        supermarketName: supermarketName,
        supermarketAddress: supermarketAddress,
        supermarketPhone: supermarketPhone,
        supermarketTin: supermarketTin,
        supermarketVrn: supermarketVrn,
        terminalName: terminalName,
        supermarketSlogan: supermarketSlogan,
      );

  static String get apiBaseUrl {
    const configured = String.fromEnvironment('POS_API_BASE_URL', defaultValue: '');
    if (configured.isNotEmpty) {
      return configured;
    }
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:8000/api';
      default:
        return 'http://127.0.0.1:8000/api';
    }
  }
}
