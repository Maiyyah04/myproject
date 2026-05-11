import 'dart:typed_data';

import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/sale.dart';

class ReceiptService {
  final BlueThermalPrinter _printer = BlueThermalPrinter.instance;

  Future<List<BluetoothDevice>> get bondedDevices async {
    return _printer.getBondedDevices();
  }

  Future<void> connect(BluetoothDevice device) async {
    final connected = await _printer.isConnected;
    if (connected == true) {
      return;
    }
    await _printer.connect(device);
  }

  Future<void> printReceipt(Sale sale, AppSettings settings) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    final bytes = <int>[];
    bytes.addAll(generator.text(
      settings.supermarketName,
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    ));
    bytes.addAll(generator.text(
      settings.supermarketAddress,
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.text(
      settings.supermarketPhone,
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.text(
      settings.supermarketTin,
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.text(
      settings.supermarketVrn,
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.text(
      settings.terminalName,
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.text(
      DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(sale.createdAt)),
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.hr());
    for (final item in sale.items) {
      bytes.addAll(generator.row(<PosColumn>[
        PosColumn(text: item.productName, width: 6),
        PosColumn(text: '${item.quantity}x${item.unitPrice.toStringAsFixed(0)}', width: 3),
        PosColumn(text: item.lineTotal.toStringAsFixed(0), width: 3),
      ]));
    }
    bytes.addAll(generator.hr());
    bytes.addAll(generator.text('Subtotal: ${sale.subtotal.toStringAsFixed(0)}'));
    bytes.addAll(generator.text('Tax: ${sale.tax.toStringAsFixed(0)}'));
    bytes.addAll(generator.text(
      'Total: ${sale.total.toStringAsFixed(0)} ${AppConstants.currency}',
      styles: const PosStyles(bold: true),
    ));
    bytes.addAll(generator.text('Cash: ${sale.cashReceived.toStringAsFixed(0)}'));
    bytes.addAll(generator.text('Change: ${sale.changeGiven.toStringAsFixed(0)}'));
    bytes.addAll(generator.feed(1));
    bytes.addAll(generator.text(
      settings.supermarketSlogan,
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.text(
      'Thank you for shopping with us',
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.cut());
    await _printer.writeBytes(Uint8List.fromList(bytes));
  }
}
