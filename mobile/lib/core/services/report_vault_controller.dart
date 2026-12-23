import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../api/declic_api_client.dart';
import '../config/api_config.dart';
import '../models/declic_report.dart';
import '../models/report_attachment.dart';
import '../security/hybrid_envelope_cipher.dart';
import '../security/prototype_envelope_cipher.dart';
import '../security/prototype_id_generator.dart';
import 'school_resolver.dart';

class ReportVaultController extends ChangeNotifier {
  ReportVaultController({
    PrototypeEnvelopeCipher? cipher,
    HybridEnvelopeCipher? hybridCipher,
    DeclicApiClient? apiClient,
    String? schoolId,
  }) : _cipher = cipher ?? PrototypeEnvelopeCipher(),
       _hybridCipher = hybridCipher ?? HybridEnvelopeCipher(),
       _apiClient = apiClient ?? DeclicApiClient(),
       _ownsApiClient = apiClient == null,
       _schoolId = schoolId ?? ApiConfig.schoolId;

  static const threshold = 3;

  final PrototypeEnvelopeCipher _cipher;
  final HybridEnvelopeCipher _hybridCipher;
  final DeclicApiClient _apiClient;
  final bool _ownsApiClient;
  final String _schoolId;
  final List<DeclicReport> _reports = [];
  final Set<String> _independentFingerprints = {};

  AnonymousSessionCredentials? _anonymousSession;
  bool _isOffline = true;
  bool _isSyncing = false;
  String? _lastSyncMessage;

  List<DeclicReport> get reports => List.unmodifiable(_reports);
  bool get isOffline => _isOffline;
  bool get isSyncing => _isSyncing;
  bool get hasUsableAnonymousSession => _isSessionUsable(_anonymousSession);
  String? get lastSyncMessage => _lastSyncMessage;

  int collectiveSignalCount(DeclicReport report) {
    if (!report.contributesToVault) {
      return 1;
    }

    final ownCount = _reports
        .where(
          (item) =>
              item.correlationFingerprint == report.correlationFingerprint &&
              item.contributesToVault,
        )
        .length;
    final simulatedCount =
        _independentFingerprints.contains(report.correlationFingerprint)
        ? 2
        : 0;

    return min(threshold, ownCount + simulatedCount);
  }

  bool thresholdReached(DeclicReport report) =>
      collectiveSignalCount(report) >= threshold;

  DeclicReport createReport({
    required EngagementMode mode,
    required ReportUrgency urgency,
    required String targetAlias,
    required String recipient,
    required String narrative,
    List<ReportAttachment> attachments = const [],
  }) {
    final createdAt = DateTime.now().toUtc();
    final envelope = _cipher.sealReport(
      narrative: narrative,
      targetAlias: targetAlias,
      recipient: recipient,
      mode: mode,
      urgency: urgency,
      createdAt: createdAt,
      attachments: attachments,
    );

    final report = DeclicReport(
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
      attachments: attachments,
      syncStatus: mode == EngagementMode.report
          ? ReportSyncStatus.queued
          : ReportSyncStatus.draft,
    );

    _reports.insert(0, report);
    notifyListeners();

    if (report.contributesToVault && !_isOffline && hasUsableAnonymousSession) {
      unawaited(synchronize());
    }

    return report;
  }

  void simulateIndependentVoices(DeclicReport report) {
    _independentFingerprints.add(report.correlationFingerprint);
    notifyListeners();
  }

  void toggleConnectivity() {
    _isOffline = !_isOffline;
    _lastSyncMessage = _isOffline
        ? 'Mode hors réseau : les signalements restent sur ce téléphone.'
        : 'Connexion disponible : synchronisation à initialiser.';
    notifyListeners();
  }

  Future<bool> synchronize({String? enrollmentCode}) async {
    if (_isOffline) {
      _lastSyncMessage = 'Activez la connexion avant de synchroniser.';
      notifyListeners();
      return false;
    }

    if (_isSyncing) {
      return false;
    }

    final pendingReports = _reports
        .where(
          (report) =>
              report.contributesToVault &&
              report.syncStatus == ReportSyncStatus.queued,
        )
        .toList(growable: false);

    if (pendingReports.isEmpty) {
      _lastSyncMessage = 'Aucun signalement n’attendait de synchronisation.';
      notifyListeners();
      return true;
    }

    _isSyncing = true;
    _lastSyncMessage = null;
    notifyListeners();

    try {
      final schoolId = await _requireSchoolId();
      await _ensureAnonymousSession(
        enrollmentCode: enrollmentCode,
        schoolId: schoolId,
      );
      final recipientKeys = await _apiClient.encryptionKeysForSchool(schoolId);

      if (recipientKeys.isEmpty) {
        throw const DeclicApiException(
          statusCode: 0,
          message: 'Aucune clé publique de référent n’est disponible.',
        );
      }

      final encryptionRecipients = recipientKeys
          .map(
            (key) => EncryptionRecipientPublicKey(
              recipientKeyId: key.recipientKeyId,
              publicKeyBase64: key.publicKey,
              algorithm: key.algorithm,
            ),
          )
          .toList(growable: false);
      var synchronizedCount = 0;

      for (final report in pendingReports) {
        final encrypted = await _hybridCipher.encryptReport(
          narrative: report.narrative,
          targetAlias: report.targetAlias,
          recipient: report.recipient,
          mode: report.mode,
          urgency: report.urgency,
          createdAt: report.createdAt,
          attachments: report.attachments,
          recipients: encryptionRecipients,
        );

        await _apiClient.submitEncryptedReport(
          anonymousToken: _anonymousSession!.token,
          schoolId: schoolId,
          clientReportId: report.id,
          encryptedPayload: encrypted.encryptedPayload,
          payloadNonce: encrypted.payloadNonce,
          wrappedKeys: encrypted.wrappedKeys
              .map(
                (key) => WrappedRecipientKey(
                  recipientKeyId: key.recipientKeyId,
                  wrappedKey: key.wrappedKey,
                  algorithm: key.algorithm,
                ),
              )
              .toList(growable: false),
          correlationFingerprint: report.correlationFingerprint,
          contentCommitment: encrypted.contentCommitment,
          urgency: report.urgency,
          clientCreatedAt: report.createdAt,
        );

        _replaceReportStatus(report.id, ReportSyncStatus.uploaded);
        synchronizedCount++;
      }

      _lastSyncMessage = synchronizedCount == 0
          ? 'Aucun signalement n’attendait de synchronisation.'
          : '$synchronizedCount signalement(s) transmis sous forme chiffrée.';
      return true;
    } on DeclicApiException catch (error) {
      _lastSyncMessage = error.message;
      return false;
    } on ArgumentError {
      _lastSyncMessage =
          'Les clés publiques reçues ne permettent pas de préparer l’enveloppe.';
      return false;
    } catch (_) {
      _lastSyncMessage = 'La synchronisation chiffrée a échoué.';
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<String> _requireSchoolId() {
    if (_schoolId.isNotEmpty) {
      return Future.value(_schoolId);
    }

    return SchoolResolver.resolve(_apiClient);
  }

  Future<void> _ensureAnonymousSession({
    String? enrollmentCode,
    required String schoolId,
  }) async {
    if (_isSessionUsable(_anonymousSession)) {
      return;
    }

    final submittedCode = enrollmentCode?.trim().toUpperCase() ?? '';
    if (submittedCode.isEmpty) {
      _anonymousSession = null;
      throw const DeclicApiException(
        statusCode: 0,
        message:
            'Saisissez le code d’inscription anonyme distribué hors ligne.',
      );
    }

    _anonymousSession = await _apiClient.exchangeEnrollmentCode(
      schoolId: schoolId,
      enrollmentCode: submittedCode,
    );
  }

  bool _isSessionUsable(AnonymousSessionCredentials? session) {
    return session != null && session.expiresAt.isAfter(DateTime.now().toUtc());
  }

  void _replaceReportStatus(String reportId, ReportSyncStatus status) {
    final index = _reports.indexWhere((report) => report.id == reportId);
    if (index == -1) {
      return;
    }

    _reports[index] = _reports[index].copyWith(syncStatus: status);
  }

  @override
  void dispose() {
    if (_ownsApiClient) {
      _apiClient.close();
    }
    super.dispose();
  }
}
