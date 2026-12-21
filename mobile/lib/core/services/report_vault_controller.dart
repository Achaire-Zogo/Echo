import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/echo_report.dart';
import '../security/prototype_envelope_cipher.dart';
import '../security/prototype_id_generator.dart';

class ReportVaultController extends ChangeNotifier {
  ReportVaultController({PrototypeEnvelopeCipher? cipher})
      : _cipher = cipher ?? PrototypeEnvelopeCipher();

  static const threshold = 3;

  final PrototypeEnvelopeCipher _cipher;
  final List<EchoReport> _reports = [];
  final Set<String> _independentFingerprints = {};

  List<EchoReport> get reports => List.unmodifiable(_reports);
  bool get isOffline => _isOffline;
  bool _isOffline = true;

  int collectiveSignalCount(EchoReport report) {
    if (!report.contributesToVault) {
      return 1;
    }

    final ownCount = _reports
        .where((item) =>
            item.correlationFingerprint == report.correlationFingerprint &&
            item.contributesToVault)
        .length;
    final simulatedCount = _independentFingerprints.contains(report.correlationFingerprint) ? 2 : 0;

    return min(threshold, ownCount + simulatedCount);
  }

  bool thresholdReached(EchoReport report) =>
      collectiveSignalCount(report) >= threshold;

  EchoReport createReport({
    required EngagementMode mode,
    required ReportUrgency urgency,
    required String targetAlias,
    required String recipient,
    required String narrative,
  }) {
    final createdAt = DateTime.now().toUtc();
    final envelope = _cipher.sealReport(
      narrative: narrative,
      targetAlias: targetAlias,
      recipient: recipient,
      mode: mode,
      urgency: urgency,
      createdAt: createdAt,
    );

    final report = EchoReport(
      id: createPrototypeUuid(),
      mode: mode,
      urgency: urgency,
      targetAlias: targetAlias,
      recipient: recipient,
      narrative: narrative,
      createdAt: createdAt,
      contentCommitment: envelope.contentCommitment,
      correlationFingerprint: envelope.correlationFingerprint,
      sealedPayload: envelope.sealedPayload,
    );

    _reports.insert(0, report);
    notifyListeners();
    return report;
  }

  void simulateIndependentVoices(EchoReport report) {
    _independentFingerprints.add(report.correlationFingerprint);
    notifyListeners();
  }

  void toggleConnectivity() {
    _isOffline = !_isOffline;
    if (!_isOffline) {
      for (var index = 0; index < _reports.length; index++) {
        _reports[index] = _reports[index].copyWith(
          syncStatus: ReportSyncStatus.uploaded,
        );
      }
    }
    notifyListeners();
  }
}
