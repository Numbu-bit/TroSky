import 'package:dio/dio.dart';

/// Reads TroSky's public app settings file (`app-config.json` on the
/// website): which app builds are still supported. No account, no token:
/// it is the same file for everyone, so it never carries a header that
/// identifies the user.
class AppConfigClient {
  AppConfigClient({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              responseType: ResponseType.json,
            ),
          );

  final Dio _dio;

  /// The file's JSON object, or null when it can't be read (offline, not
  /// there, not JSON). Only `https` addresses are read.
  Future<Map<String, dynamic>?> fetch(Uri uri) async {
    if (uri.scheme != 'https') return null;
    try {
      final response = await _dio.getUri<Object?>(uri);
      final data = response.data;
      return data is Map ? data.cast<String, dynamic>() : null;
    } on DioException {
      return null;
    }
  }
}
