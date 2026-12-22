enum AttachmentMediaType { audio, video, image }

class ReportAttachment {
  const ReportAttachment({
    required this.id,
    required this.type,
    required this.path,
    required this.fileName,
    required this.sizeBytes,
    required this.sha256,
    required this.createdAt,
  });

  final String id;
  final AttachmentMediaType type;
  final String path;
  final String fileName;
  final int sizeBytes;
  final String sha256;
  final DateTime createdAt;

  Map<String, Object> metadataJson() {
    return {
      'id': id,
      'type': type.name,
      'file_name': fileName,
      'size_bytes': sizeBytes,
      'sha256': sha256,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}
