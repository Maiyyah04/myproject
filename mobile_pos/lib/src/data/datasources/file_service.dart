import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

// This is the magic line that picks the right file based on where the app is running
import 'file_helper_mobile.dart' if (dart.library.html) 'file_helper_web.dart' as helper;

class FileService {
  Future<List<Map<String, dynamic>>> pickCsvProducts() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['csv'],
    );
    if (result == null) {
      return <Map<String, dynamic>>[];
    }

    final String csvString;
    if (kIsWeb) {
      final bytes = result.files.single.bytes;
      if (bytes == null) return <Map<String, dynamic>>[];
      csvString = utf8.decode(bytes);
    } else {
      final path = result.files.single.path;
      if (path == null) return <Map<String, dynamic>>[];
      csvString = await helper.readFileMobile(path);
    }

    final rows = const CsvToListConverter().convert(csvString);
    if (rows.length <= 1) {
      return <Map<String, dynamic>>[];
    }

    return rows.skip(1).map((row) {
      return <String, dynamic>{
        'id': row[0].toString(),
        'name': row[1].toString(),
        'barcode': row[2].toString(),
        'price': double.parse(row[3].toString()),
        'stock_quantity': int.parse(row[4].toString()),
        'category': row[5].toString(),
        'updated_at': row.length > 6
            ? row[6].toString()
            : DateTime.now().toIso8601String(),
        'is_deleted': 0,
      };
    }).toList();
  }

  Future<String> exportBackup(Database database) async {
    final payload = <String, dynamic>{
      'products': await database.query('products'),
      'users': await database.query('users'),
      'sales': await database.query('sales'),
      'sale_items': await database.query('sale_items'),
      'settings': await database.query('settings'),
      'sync_queue': await database.query('sync_queue'),
    };
    final jsonString = jsonEncode(payload);

    if (kIsWeb) {
      helper.downloadFileWeb(jsonString, 'pos_backup_${DateTime.now().millisecondsSinceEpoch}.json');
      return 'Downloads folder (Browser)';
    } else {
      final directory = await getApplicationDocumentsDirectory();
      final path = '${directory.path}/pos_backup_${DateTime.now().millisecondsSinceEpoch}.json';
      await helper.writeFileMobile(path, jsonString);
      return path;
    }
  }

  Future<Map<String, dynamic>?> pickBackup() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['json'],
    );
    if (result == null) {
      return null;
    }

    final String raw;
    if (kIsWeb) {
      final bytes = result.files.single.bytes;
      if (bytes == null) return null;
      raw = utf8.decode(bytes);
    } else {
      final path = result.files.single.path;
      if (path == null) return null;
      raw = await helper.readFileMobile(path);
    }
    return jsonDecode(raw) as Map<String, dynamic>;
  }
}
