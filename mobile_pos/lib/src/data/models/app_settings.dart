class AppSettings {
  const AppSettings({
    required this.taxRate,
    required this.darkMode,
    required this.bluetoothPrinterName,
    required this.lastSyncAt,
  });

  final double taxRate;
  final bool darkMode;
  final String? bluetoothPrinterName;
  final String? lastSyncAt;

  AppSettings copyWith({
    double? taxRate,
    bool? darkMode,
    String? bluetoothPrinterName,
    String? lastSyncAt,
  }) {
    return AppSettings(
      taxRate: taxRate ?? this.taxRate,
      darkMode: darkMode ?? this.darkMode,
      bluetoothPrinterName: bluetoothPrinterName ?? this.bluetoothPrinterName,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
    );
  }
}
