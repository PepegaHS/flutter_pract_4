import 'package:dio/dio.dart';

class PasswordService {
  PasswordService(this._dio);

  final Dio _dio;

  Future<String> generatePassword(int length) async {
    final response = await _dio.get<Object?>(
      'passwordgenerator',
      queryParameters: {'length': length},
    );

    final data = response.data;
    final password = data is Map<String, dynamic>
        ? data['random_password']
        : null;
    if (password is! String || password.length != length) {
      throw const FormatException('API вернул некорректный пароль.');
    }

    return password;
  }
}
