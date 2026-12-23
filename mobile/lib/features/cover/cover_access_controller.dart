import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/declic_api_client.dart';
import '../../core/config/api_config.dart';
import '../../core/security/prototype_id_generator.dart';
import '../../core/services/school_resolver.dart';
import 'agenda_entry.dart';

enum CoverAccessVerificationResult { verified, refused, unavailable }

class CoverAccessController extends ChangeNotifier {
  CoverAccessController({DeclicApiClient? apiClient, String? schoolId})
    : _apiClient = apiClient ?? DeclicApiClient(),
      _ownsApiClient = apiClient == null,
      _schoolId = schoolId ?? ApiConfig.schoolId;

  static const _installationIdKey = 'declic.cover.installation_id';
  static const _accessCodeHashKey = 'declic.cover.access_code_hash';
  static const _agendaEntriesKey = 'declic.cover.agenda_entries';
  static const _serverVerifiedAtKey = 'declic.cover.server_verified_at';
  static const _recoveryEmailConfiguredKey =
      'declic.cover.recovery_email_configured';

  final DeclicApiClient _apiClient;
  final bool _ownsApiClient;
  final String _schoolId;
  SharedPreferences? _preferences;
  String? _installationId;
  String? _accessCodeHash;
  List<AgendaEntry> _entries = [];
  bool _loaded = false;

  bool get isLoaded => _loaded;
  bool get isConfigured => _accessCodeHash != null;
  bool get recoveryEmailConfigured =>
      _preferences?.getBool(_recoveryEmailConfiguredKey) ?? false;
  String? get installationId => _installationId;
  List<AgendaEntry> get entries => List.unmodifiable(_entries);

  Future<void> load() async {
    _preferences ??= await SharedPreferences.getInstance();
    _installationId = _preferences!.getString(_installationIdKey);
    if (_installationId == null) {
      _installationId = createPrototypeUuid();
      await _preferences!.setString(_installationIdKey, _installationId!);
    }
    _accessCodeHash = _preferences!.getString(_accessCodeHashKey);
    _entries = (_preferences!.getStringList(_agendaEntriesKey) ?? const [])
        .map(AgendaEntry.decode)
        .toList(growable: false);
    _loaded = true;
    notifyListeners();
  }

  String localHashFor(String accessCode) {
    final normalized = accessCode.trim().toUpperCase();
    return sha256
        .convert(utf8.encode('$normalized|${_installationId ?? ''}'))
        .toString();
  }

  bool matchesConfiguredCode(String accessCode) {
    return _accessCodeHash != null &&
        localHashFor(accessCode) == _accessCodeHash;
  }

  Future<void> registerAccessCode(String accessCode) async {
    await loadIfNeeded();
    final schoolId = await _requireSchoolId();

    await _apiClient.registerCoverAccess(
      schoolId: schoolId,
      installationId: _installationId!,
      accessCode: accessCode.trim().toUpperCase(),
    );
    _accessCodeHash = localHashFor(accessCode);
    await _preferences!.setString(_accessCodeHashKey, _accessCodeHash!);
    notifyListeners();
  }

  Future<CoverAccessVerificationResult> verifyAccessCode(
    String accessCode,
  ) async {
    await loadIfNeeded();
    if (!matchesConfiguredCode(accessCode)) {
      return CoverAccessVerificationResult.refused;
    }

    try {
      final verified = await _apiClient.verifyCoverAccess(
        schoolId: await _requireSchoolId(),
        installationId: _installationId!,
        accessCode: accessCode.trim().toUpperCase(),
      );
      if (verified) {
        await _preferences!.setString(
          _serverVerifiedAtKey,
          DateTime.now().toUtc().toIso8601String(),
        );
      }
      return verified
          ? CoverAccessVerificationResult.verified
          : CoverAccessVerificationResult.refused;
    } on DeclicApiException {
      final hasVerifiedBefore =
          _preferences?.getString(_serverVerifiedAtKey) != null;
      return hasVerifiedBefore
          ? CoverAccessVerificationResult.verified
          : CoverAccessVerificationResult.unavailable;
    }
  }

  Future<void> changeAccessCode({
    required String currentAccessCode,
    required String newAccessCode,
  }) async {
    final verified = await verifyAccessCode(currentAccessCode);
    if (verified != CoverAccessVerificationResult.verified) {
      throw const DeclicApiException(
        statusCode: 0,
        message: 'Le code actuel n’a pas été reconnu.',
      );
    }

    await registerAccessCode(newAccessCode);
  }

  Future<void> updateRecoveryEmail(
    String? recoveryEmail, {
    required String currentAccessCode,
  }) async {
    await loadIfNeeded();
    final configured = await _apiClient.updateCoverRecoveryEmail(
      schoolId: await _requireSchoolId(),
      installationId: _installationId!,
      accessCode: currentAccessCode.trim().toUpperCase(),
      recoveryEmail: recoveryEmail?.trim().isEmpty == true
          ? null
          : recoveryEmail?.trim(),
    );
    await _preferences!.setBool(_recoveryEmailConfiguredKey, configured);
    notifyListeners();
  }

  Future<void> requestResetCode() async {
    await loadIfNeeded();
    await _apiClient.requestCoverResetCode(
      schoolId: await _requireSchoolId(),
      installationId: _installationId!,
    );
  }

  Future<void> completeReset({
    required String resetCode,
    required String newAccessCode,
  }) async {
    await loadIfNeeded();
    final reset = await _apiClient.consumeCoverResetCode(
      schoolId: await _requireSchoolId(),
      installationId: _installationId!,
      resetCode: resetCode.trim(),
      newAccessCode: newAccessCode.trim().toUpperCase(),
    );
    if (!reset) {
      throw const DeclicApiException(
        statusCode: 0,
        message: 'La réinitialisation a été refusée.',
      );
    }

    _accessCodeHash = localHashFor(newAccessCode);
    await _preferences!.setString(_accessCodeHashKey, _accessCodeHash!);
    await _preferences!.setString(
      _serverVerifiedAtKey,
      DateTime.now().toUtc().toIso8601String(),
    );
    notifyListeners();
  }

  Future<void> addAgendaEntry(AgendaEntry entry) async {
    await loadIfNeeded();
    _entries = [entry, ..._entries];
    await _persistEntries();
  }

  Future<void> toggleAgendaEntry(String id) async {
    await loadIfNeeded();
    _entries = _entries
        .map(
          (entry) => entry.id == id
              ? entry.copyWith(completed: !entry.completed)
              : entry,
        )
        .toList(growable: false);
    await _persistEntries();
  }

  Future<void> removeAgendaEntry(String id) async {
    await loadIfNeeded();
    _entries = _entries
        .where((entry) => entry.id != id)
        .toList(growable: false);
    await _persistEntries();
  }

  Future<String> _requireSchoolId() {
    if (_schoolId.isNotEmpty) {
      return Future.value(_schoolId);
    }

    return SchoolResolver.resolve(_apiClient);
  }

  Future<void> loadIfNeeded() async {
    if (!_loaded) {
      await load();
    }
  }

  Future<void> _persistEntries() async {
    await _preferences!.setStringList(
      _agendaEntriesKey,
      _entries.map((entry) => entry.encode()).toList(growable: false),
    );
    notifyListeners();
  }

  @override
  void dispose() {
    if (_ownsApiClient) {
      _apiClient.close();
    }
    super.dispose();
  }
}
