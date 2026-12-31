import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Opens and saves files through the system's own file picker, so the
/// application needs no storage permission. Tests replace it with a fake.
class Files {
  const Files();

  /// Returns false if the user cancels.
  Future<bool> save(String name, Uint8List bytes) async =>
      await FilePicker.saveFile(fileName: name, bytes: bytes) != null;

  /// Returns null if the user cancels.
  ///
  /// Every file is offered: Android has no type for `.backup` files, so a
  /// filter would make them impossible to choose.
  Future<Uint8List?> open() async =>
      (await FilePicker.pickFile())?.readAsBytes();
}
