import 'dart:io' show Platform;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'token_storage.dart';

/// Android emulators route "localhost" through the host machine via
/// 10.0.2.2; iOS simulators and web can hit localhost directly.
String get _defaultBaseUrl {
  if (kIsWeb) return 'http://localhost:4000';
  if (Platform.isAndroid) return 'http://10.0.2.2:4000';
  return 'http://localhost:4000';
}

class ApiClient {
  final Dio dio;
  final TokenStorage tokenStorage;

  ApiClient({TokenStorage? tokenStorage, String? baseUrl})
      : tokenStorage = tokenStorage ?? TokenStorage(),
        dio = Dio(BaseOptions(baseUrl: baseUrl ?? _defaultBaseUrl)) {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await this.tokenStorage.readToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }
}
