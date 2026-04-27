import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class FileService {
  Future<List<Map<String, dynamic>>> pickCsvProducts() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['csv'],
    );
    if (result == null || result.files.single.path == null) {
      return <Map<String, dynamic>>[];
    }

    final file = File(result.files.single.path!);
    final rows = const CsvToListConverter().convert(await file.readAsString());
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
    final directory = await getApplicationDocumentsDirectory();
    final path =
        '${directory.path}/pos_backup_${DateTime.now().millisecondsSinceEpoch}.json';
    final payload = <String, dynamic>{
      'products': await database.query('products'),
      'users': await database.query('users'),
      'sales': await database.query('sales'),
      'sale_items': await database.query('sale_items'),
      'settings': await database.query('settings'),
      'sync_queue': await database.query('sync_queue'),
    };
    final file = File(path);
    await file.writeAsString(jsonEncode(payload));
    return path;
  }

  Future<Map<String, dynamic>?> pickBackup() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['json'],
    );
    if (result == null || result.files.single.path == null) {
      return null;
    }

    final file = File(result.files.single.path!);
    final raw = await file.readAsString();
    return jsonDecode(raw) as Map<String, dynamic>;
  }
}
