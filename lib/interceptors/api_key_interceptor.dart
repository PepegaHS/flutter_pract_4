import 'package:dio/dio.dart';

class ApiKeyInterceptor extends Interceptor {
  ApiKeyInterceptor(this._apiKey);

  final String _apiKey;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_apiKey.isEmpty) {
      handler.reject(
        DioException(requestOptions: options, error: const MissingApiKey()),
      );
      return;
    }

    options.headers['X-Api-Key'] = _apiKey;
    handler.next(options);
  }
}

class MissingApiKey implements Exception {
  const MissingApiKey();
}
