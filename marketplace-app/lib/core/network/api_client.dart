import 'package:dio/dio.dart';
import '../constants.dart';
import '../storage/token_storage.dart';

/// Creates and configures a [Dio] instance with:
///  1. A base URL pointing at the Spring Boot backend.
///  2. A request interceptor that injects the JWT Bearer token automatically.
///  3. A response interceptor that normalises error messages.
Dio createDio(TokenStorage storage) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      contentType: Headers.jsonContentType,
    ),
  );

  // ── JWT Injection interceptor ─────────────────────────────────────────
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await storage.token;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) {
        // Unwrap RFC 7807 ProblemDetail into a readable message
        final data = error.response?.data;
        if (data is Map) {
          final detail = data['detail'] as String?;
          final errors = data['errors'] as Map?;
          if (errors != null) {
            final msg = errors.values.join('\n');
            return handler.next(
              DioException(
                requestOptions: error.requestOptions,
                response: error.response,
                message: msg,
                type: error.type,
              ),
            );
          }
          if (detail != null) {
            return handler.next(
              DioException(
                requestOptions: error.requestOptions,
                response: error.response,
                message: detail,
                type: error.type,
              ),
            );
          }
        }
        return handler.next(error);
      },
    ),
  );

  return dio;
}

/// Extracts a human-readable message from a DioException.
String dioErrorMessage(Object error) {
  if (error is DioException) {
    if (error.message != null && error.message!.isNotEmpty) {
      return error.message!;
    }
    return 'Network error: ${error.type.name}';
  }
  return error.toString();
}
