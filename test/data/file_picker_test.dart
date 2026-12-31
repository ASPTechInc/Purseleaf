import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/data/files.dart';

/// The system's file picker, used by someone who picks [file] or cancels.
class _FakePicker extends FilePickerPlatform {
  _FakePicker({this.file});

  final PlatformFile? file;
  FileType? askedType;
  String? savedName;
  Uint8List? savedBytes;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    askedType = type;
    return file;
  }

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    savedName = fileName;
    savedBytes = bytes;
    return file?.uri;
  }
}

base class _FakeFile extends PlatformFile {
  final Uint8List _bytes = utf8.encode('contents');

  @override
  String get name => 'a.backup';

  @override
  Uri get uri => Uri.file('/tmp/$name');

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int lengthSync() => _bytes.length;

  @override
  Future<int> length() async => _bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(_bytes);
}

void main() {
  const files = Files();

  test('opens and saves the file the user picks', () async {
    final picker = _FakePicker(file: _FakeFile());
    FilePickerPlatform.instance = picker;

    expect(utf8.decode((await files.open())!), 'contents');
    // Android does not know .backup files, so a filter would hide them.
    expect(picker.askedType, FileType.any);

    expect(await files.save('a.backup', utf8.encode('new')), isTrue);
    expect(picker.savedName, 'a.backup');
    expect(utf8.decode(picker.savedBytes!), 'new');
  });

  test('says when the user cancels', () async {
    FilePickerPlatform.instance = _FakePicker();
    expect(await files.open(), isNull);
    expect(await files.save('a.backup', Uint8List(0)), isFalse);
  });
}
