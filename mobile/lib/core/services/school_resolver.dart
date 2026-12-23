import 'package:flutter/foundation.dart';

import '../api/declic_api_client.dart';
import '../config/api_config.dart';

/// Résout l'identifiant d'établissement sans paramètre de compilation :
/// la valeur de `DECLIC_SCHOOL_ID` prime, sinon l'annuaire public du serveur
/// est consulté et l'unique établissement est adopté automatiquement.
class SchoolResolver {
  static String? _resolvedSchoolId;
  static Future<String>? _inflight;

  static Future<String> resolve(DeclicApiClient apiClient) {
    if (ApiConfig.schoolId.isNotEmpty) {
      return Future.value(ApiConfig.schoolId);
    }
    if (_resolvedSchoolId != null) {
      return Future.value(_resolvedSchoolId!);
    }

    return _inflight ??= _discover(apiClient);
  }

  static Future<String> _discover(DeclicApiClient apiClient) async {
    try {
      final schools = await apiClient.listSchools();
      if (schools.isEmpty) {
        throw const DeclicApiException(
          statusCode: 0,
          message: 'Aucun établissement n’est configuré sur le serveur.',
        );
      }
      if (schools.length > 1) {
        throw const DeclicApiException(
          statusCode: 0,
          message:
              'Plusieurs établissements existent : configurez DECLIC_SCHOOL_ID.',
        );
      }

      return _resolvedSchoolId = schools.single.id;
    } finally {
      _inflight = null;
    }
  }

  @visibleForTesting
  static void reset() {
    _resolvedSchoolId = null;
    _inflight = null;
  }
}
