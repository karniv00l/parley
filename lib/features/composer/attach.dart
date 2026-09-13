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
  final files = await Pasteboard.files();
  final fromFiles = [
    for (final path in files)
      if (path.isNotEmpty && File(path).existsSync())
        (path: path, name: p.basename(path)),
  ];
  if (fromFiles.isNotEmpty) return fromFiles;

  final image = await Pasteboard.image;
  if (image == null || image.isEmpty) return const [];

  // File and image copies often also put a path or URL on the text clipboard.
  // Only skip leftover screenshots when the user copied ordinary prose.
  final text = await Clipboard.getData(Clipboard.kTextPlain);
  final raw = text?.text?.trim() ?? '';
  if (raw.isNotEmpty && !_looksLikeClipboardFileRef(raw)) {
    return const [];
  }

  final file = await _writeTemp('paste.png', image);
  return [(path: file.path, name: file.name)];
}

bool _looksLikeClipboardFileRef(String text) {
  if (text.contains('\n') || text.contains(' ')) return false;
  final uri = Uri.tryParse(text);
  if (uri != null && uri.hasScheme) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'http' || scheme == 'https' || scheme == 'file') {
      return true;
    }
  }
  return File(text).existsSync();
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
