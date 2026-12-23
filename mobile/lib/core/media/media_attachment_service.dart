import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/report_attachment.dart';
import '../security/prototype_id_generator.dart';

class MediaAttachmentService {
  MediaAttachmentService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  Future<ReportAttachment?> pickImage(ImageSource source) async {
    final file = await _imagePicker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 2200,
    );
    if (file == null) {
      return null;
    }

    return importFile(
      sourcePath: file.path,
      type: AttachmentMediaType.image,
      preferredName: file.name,
    );
  }

  Future<ReportAttachment?> pickVideo(ImageSource source) async {
    final file = await _imagePicker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 3),
    );
    if (file == null) {
      return null;
    }

    return importFile(
      sourcePath: file.path,
      type: AttachmentMediaType.video,
      preferredName: file.name,
    );
  }

  Future<ReportAttachment?> pickAudioFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
    );
    final selected = result?.files.single;
    final path = selected?.path;
    if (selected == null || path == null) {
      return null;
    }

    return importFile(
      sourcePath: path,
      type: AttachmentMediaType.audio,
      preferredName: selected.name,
    );
  }

  Future<ReportAttachment> importRecordedAudio(String sourcePath) {
    return importFile(
      sourcePath: sourcePath,
      type: AttachmentMediaType.audio,
      preferredName:
          'enregistrement-${DateTime.now().millisecondsSinceEpoch}.m4a',
    );
  }

  Future<String> temporaryAudioPath() async {
    final directory = await getTemporaryDirectory();
    return '${directory.path}/declic-recording-${createPrototypeUuid()}.m4a';
  }

  Future<ReportAttachment> importFile({
    required String sourcePath,
    required AttachmentMediaType type,
    required String preferredName,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw StateError('Le fichier sélectionné est introuvable.');
    }

    final id = createPrototypeUuid();
    final documents = await getApplicationDocumentsDirectory();
    final mediaDirectory = Directory('${documents.path}/declic_media');
    await mediaDirectory.create(recursive: true);

    final safeName = preferredName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '-');
    final targetPath = '${mediaDirectory.path}/$id-$safeName';
    final target = await source.copy(targetPath);
    final digest = await sha256.bind(target.openRead()).first;
    final sizeBytes = await target.length();

    return ReportAttachment(
      id: id,
      type: type,
      path: target.path,
      fileName: safeName,
      sizeBytes: sizeBytes,
      sha256: digest.toString(),
      createdAt: DateTime.now().toUtc(),
    );
  }

  Future<void> deleteQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Le retrait de la liste ne doit pas échouer si Android a déjà nettoyé le fichier.
    }
  }
}
