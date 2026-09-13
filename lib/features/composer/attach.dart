import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<List<({String path, String name})>> pickComposerFiles() async {
  final result = await FilePicker.pickFiles();
  return _resolvePicked(result);
}

Future<List<({String path, String name})>> filesFromDropPaths(
  List<String> paths,
) async {
  return [
    for (final path in paths)
      if (path.isNotEmpty && File(path).existsSync())
        (path: path, name: p.basename(path)),
  ];
}

Future<List<({String path, String name})>> filesFromClipboard() async {
  final text = await Clipboard.getData(Clipboard.kTextPlain);
  if (text?.text != null && text!.text!.trim().isNotEmpty) {
    return const [];
  }
  final image = await Pasteboard.image;
  if (image != null && image.isNotEmpty) {
    final file = await _writeTemp('paste.png', image);
    return [(path: file.path, name: file.name)];
  }
  final files = await Pasteboard.files();
  if (files.isNotEmpty) {
    return [
      for (final path in files)
        if (path.isNotEmpty && File(path).existsSync())
          (path: path, name: p.basename(path)),
    ];
  }
  return const [];
}

Future<List<({String path, String name})>> _resolvePicked(
  List<PlatformFile> result,
) async {
  final out = <({String path, String name})>[];
  for (final file in result) {
    final path = file.path;
    if (path != null && path.isNotEmpty) {
      out.add((path: path, name: file.name));
    }
  }
  return out;
}

Future<({String path, String name})> _writeTemp(
  String name,
  List<int> bytes,
) async {
  final dir = await getTemporaryDirectory();
  final safe = name.trim().isEmpty ? 'upload.bin' : p.basename(name);
  final file = File(
    p.join(dir.path, 'parley-${DateTime.now().microsecondsSinceEpoch}-$safe'),
  );
  await file.writeAsBytes(Uint8List.fromList(bytes), flush: true);
  return (path: file.path, name: safe);
}
