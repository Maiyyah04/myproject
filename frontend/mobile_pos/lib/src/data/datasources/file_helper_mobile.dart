import 'dart:io';

void downloadFileWeb(String content, String fileName) {}

void printDocument() {
  // Mobile uses a different service for printing
}

Future<String> readFileMobile(String path) async {
  return File(path).readAsString();
}

Future<void> writeFileMobile(String path, String content) async {
  await File(path).writeAsString(content);
}
