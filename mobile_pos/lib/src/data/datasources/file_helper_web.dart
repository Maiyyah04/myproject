import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

void downloadFileWeb(String content, String fileName) {
  final bytes = utf8.encode(content);
  final blob = html.Blob([bytes], 'application/json');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', fileName)
    ..click();
  html.Url.revokeObjectUrl(url);
}

void printDocument() {
  html.window.print();
}

Future<String> readFileMobile(String path) async {
  throw UnimplementedError('Cannot read local files on Web');
}

Future<void> writeFileMobile(String path, String content) async {
  throw UnimplementedError('Cannot write local files on Web');
}
