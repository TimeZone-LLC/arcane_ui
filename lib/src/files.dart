import 'dart:convert';
import 'dart:typed_data';

import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui_platform/arcane_ui_platform.dart';

/// A file that the reader has picked or let go over the page.
class PageFile extends SharedFile {
  /// Where the file lies in the folder that came with it, that folder
  /// included: `pack/biomes/plains.json`. Without a folder it is the name.
  final String path;
  const PageFile(
    super.name,
    super.length,
    super.openRead, {
    String? path,
    super.mimeType,
    super.handle,
  }) : path = path ?? name;

  factory PageFile.memory(String path, Uint8List data, {String? mimeType}) =>
      PageFile(
        path.substring(path.lastIndexOf('/') + 1),
        data.length,
        () => Stream<List<int>>.value(data),
        path: path,
        mimeType: mimeType,
      );

  /// Everything in the file at once, however large it is.
  Future<Uint8List> read() => bytes(limit: length);

  /// The file as text. Bytes that are no text become question marks.
  Future<String> readText() async =>
      utf8.decode(await read(), allowMalformed: true);
}

/// What the reader may pick.
class FileChoice {
  /// Endings such as `.json`, or kinds such as `image/png` and `image/*`. An
  /// empty list takes every file.
  final List<String> accept;

  /// Whether more than one file can be picked.
  final bool several;
  const FileChoice({this.accept = const [], this.several = false});
}

/// The files of the reader's computer.
///
/// A browser opens its window for files only in answer to a press, so call
/// these before anything that takes time. [ServiceStatus.cancelled] says that
/// the reader has picked nothing, and [ServiceStatus.unavailable] that the host
/// cannot do it.
class Files {
  final PlatformServices services;
  const Files(this.services);
  Files.of(BuildContext context) : services = context.services;

  /// The operations that a host answers. [saving] differs from
  /// [Operation.save], which may keep the file inside the app.
  static const Operation<FileChoice, List<PageFile>> choosing =
      Operation<FileChoice, List<PageFile>>('files.choose');
  static const Operation<void, List<PageFile>> choosingFolder =
      Operation<void, List<PageFile>>('files.chooseFolder');
  static const Operation<SharedFile, void> saving = Operation<SharedFile, void>(
    'files.save',
  );

  /// Whether [pickFolder] can work here. A phone often has no folders to pick.
  bool get picksFolders => services.supports(choosingFolder);

  /// The window of a browser only suggests the kinds in [accept], so look at
  /// what comes back.
  Future<Result<List<PageFile>>> pick({
    List<String> accept = const [],
    bool several = false,
  }) => services.call(choosing, FileChoice(accept: accept, several: several));

  /// Every file in a folder, each with its [PageFile.path].
  Future<Result<List<PageFile>>> pickFolder() =>
      services.call(choosingFolder, null);

  /// Gives the reader a file to keep: a download in a browser, and a place to
  /// choose in a desktop app. The [type] is one such as `application/zip`.
  Future<Result<void>> save(String name, Uint8List bytes, {String? type}) =>
      services.call(saving, SharedFile.memory(name, bytes, mimeType: type));
}
