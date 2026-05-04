class AppSettings {
  const AppSettings({
    required this.taxRate,
    required this.darkMode,
    required this.bluetoothPrinterName,
    required this.lastSyncAt,
    required this.supermarketName,
    required this.supermarketAddress,
    required this.supermarketPhone,
    required this.supermarketTin,
    required this.supermarketVrn,
    required this.terminalName,
    required this.supermarketSlogan,
  });

  final double taxRate;
  final bool darkMode;
  final String? bluetoothPrinterName;
  final String? lastSyncAt;
  final String supermarketName;
  final String supermarketAddress;
  final String supermarketPhone;
  final String supermarketTin;
  final String supermarketVrn;
  final String terminalName;
  final String supermarketSlogan;

  AppSettings copyWith({
    double? taxRate,
    bool? darkMode,
    String? bluetoothPrinterName,
    String? lastSyncAt,
    String? supermarketName,
    String? supermarketAddress,
    String? supermarketPhone,
    String? supermarketTin,
    String? supermarketVrn,
    String? terminalName,
    String? supermarketSlogan,
  }) {
    return AppSettings(
      taxRate: taxRate ?? this.taxRate,
      darkMode: darkMode ?? this.darkMode,
      bluetoothPrinterName: bluetoothPrinterName ?? this.bluetoothPrinterName,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      supermarketName: supermarketName ?? this.supermarketName,
      supermarketAddress: supermarketAddress ?? this.supermarketAddress,
      supermarketPhone: supermarketPhone ?? this.supermarketPhone,
      supermarketTin: supermarketTin ?? this.supermarketTin,
      supermarketVrn: supermarketVrn ?? this.supermarketVrn,
      terminalName: terminalName ?? this.terminalName,
      supermarketSlogan: supermarketSlogan ?? this.supermarketSlogan,
    );
  }
}
