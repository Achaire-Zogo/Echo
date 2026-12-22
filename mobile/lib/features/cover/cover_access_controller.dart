import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/echo_api_client.dart';
import '../../core/config/api_config.dart';
import '../../core/security/prototype_id_generator.dart';
import 'agenda_entry.dart';

enum CoverAccessVerificationResult { verified, refused, unavailable }

class CoverAccessController extends ChangeNotifier {
  CoverAccessController({EchoApiClient? apiClient, String? schoolId})
    : _apiClient = apiClient ?? EchoApiClient(),
      _ownsApiClient = apiClient == null,
      _schoolId = schoolId ?? ApiConfig.schoolId;

  static const _installationIdKey = 'echo.cover.installation_id';
  static const _accessCodeHashKey = 'echo.cover.access_code_hash';
  static const _agendaEntriesKey = 'echo.cover.agenda_entries';
  static const _serverVerifiedAtKey = 'echo.cover.server_verified_at';

  final EchoApiClient _apiClient;
  final bool _ownsApiClient;
  final String _schoolId;
  SharedPreferences? _preferences;
  String? _installationId;
  String? _accessCodeHash;
  List<AgendaEntry> _entries = [];
  bool _loaded = false;

  bool get isLoaded => _loaded;
  bool get isConfigured => _accessCodeHash != null;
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
    if (_schoolId.isEmpty) {
      throw const EchoApiException(
        statusCode: 0,
        message: 'L’établissement n’est pas configuré sur ce téléphone.',
      );
    }

    await _apiClient.registerCoverAccess(
      schoolId: _schoolId,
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
        schoolId: _schoolId,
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
    } on EchoApiException {
      final hasVerifiedBefore =
          _preferences?.getString(_serverVerifiedAtKey) != null;
      return hasVerifiedBefore
          ? CoverAccessVerificationResult.verified
          : CoverAccessVerificationResult.unavailable;
    }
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
