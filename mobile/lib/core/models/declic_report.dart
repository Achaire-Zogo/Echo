import 'report_attachment.dart';

enum EngagementMode { speak, document, report }

enum ReportUrgency { standard, serious, immediate }

enum ReportSyncStatus { draft, queued, uploaded, acknowledged }

class DeclicReport {
  const DeclicReport({
    required this.id,
    required this.mode,
    required this.urgency,
    required this.targetAlias,
    required this.recipient,
    required this.narrative,
    required this.createdAt,
    required this.contentCommitment,
    required this.correlationFingerprint,
    required this.sealedPayload,
    this.attachments = const [],
    this.syncStatus = ReportSyncStatus.queued,
  });

  final String id;
  final EngagementMode mode;
  final ReportUrgency urgency;
  final String targetAlias;
  final String recipient;
  final String narrative;
  final DateTime createdAt;
  final String contentCommitment;
  final String correlationFingerprint;
  final String sealedPayload;
  final List<ReportAttachment> attachments;
  final ReportSyncStatus syncStatus;

  bool get contributesToVault => mode == EngagementMode.report;

  DeclicReport copyWith({ReportSyncStatus? syncStatus}) {
    return DeclicReport(
      id: id,
      mode: mode,
      urgency: urgency,
      targetAlias: targetAlias,
      recipient: recipient,
      narrative: narrative,
      createdAt: createdAt,
      contentCommitment: contentCommitment,
      correlationFingerprint: correlationFingerprint,
      sealedPayload: sealedPayload,
      attachments: attachments,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
