class ApiConfig {
  const ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'DECLIC_API_BASE_URL',
    defaultValue: 'http://10.84.210.49:8000/api/v1',
  );

  static const String schoolId = String.fromEnvironment('DECLIC_SCHOOL_ID');

  static Uri endpoint(String path, {String? overrideBaseUrl}) {
    final configuredBaseUrl = overrideBaseUrl ?? baseUrl;
    final normalizedBaseUrl = configuredBaseUrl.endsWith('/')
        ? configuredBaseUrl
        : '$configuredBaseUrl/';
    final normalizedPath = path.replaceFirst(RegExp(r'^/+'), '');

    return Uri.parse(normalizedBaseUrl).resolve(normalizedPath);
  }
}
