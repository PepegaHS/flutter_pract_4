import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import 'interceptors/api_key_interceptor.dart';
import 'services/password_service.dart';
import 'widgets/password_screen.dart';

void main() {
  setupService();
  runApp(const MainApp());
}

void setupService() {
  final getIt = GetIt.instance;

  getIt.registerLazySingleton<Dio>(() {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://api.api-ninjas.com/v1/',
        headers: {'X-Api-Key': 'LEoRKHqHWxkuelWDDm0wjhOecS6JPGbWzYYF02sR'},
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );

    dio.interceptors.addAll([
      ApiKeyInterceptor((dio.options.headers['X-Api-Key'] as String).trim()),
      PrettyDioLogger(
        enabled: kDebugMode,
        requestHeader: false,
        requestBody: false,
        responseHeader: false,
        responseBody: false,
        error: false,
      ),
    ]);
    return dio;
  });
  getIt.registerLazySingleton<PasswordService>(
    () => PasswordService(getIt<Dio>()),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Генератор паролей',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const PasswordScreen(),
    );
  }
}
