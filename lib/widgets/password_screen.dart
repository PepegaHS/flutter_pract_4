import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../interceptors/api_key_interceptor.dart';
import '../services/password_service.dart';

class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key});

  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _lengthController = TextEditingController(
    text: '16',
  );
  final PasswordService _passwordService = GetIt.instance<PasswordService>();
  final List<String> _passwords = [];
  late final AnimationController _highlightController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  String? _generatedPassword;
  String? _lengthError;
  bool _isLoading = false;

  @override
  void dispose() {
    _lengthController.dispose();
    _highlightController.dispose();
    super.dispose();
  }

  Future<void> _generatePassword() async {
    if (_isLoading) {
      return;
    }

    final length = int.tryParse(_lengthController.text.trim(), radix: 10);
    if (length == null || length <= 0 || length > 999) {
      setState(() {
        _lengthError = 'Введите целое число от 1 до 999 включительно.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _lengthError = null;
      _isLoading = true;
    });

    try {
      final password = await _passwordService.generatePassword(length);
      if (mounted) {
        setState(() {
          _generatedPassword = password;
        });
        _highlightController.forward(from: 0);
      }
    } on DioException catch (error) {
      if (!mounted) {
        return;
      }

      if (error.error is MissingApiKey) {
        _showMessage('Укажите X-Api-Key в BaseOptions (lib/main.dart).');
      } else {
        _showMessage(switch (error.response?.statusCode) {
          400 => 'API отклонил запрос. Проверьте длину пароля и ключ API.',
          401 ||
          403 => 'API отклонил запрос. Проверьте ключ и доступ к сервису.',
          429 => 'Превышен лимит запросов. Попробуйте позже.',
          _ => 'Не удалось получить пароль. Попробуйте ещё раз.',
        });
      }
    } on FormatException catch (error) {
      if (mounted) {
        _showMessage(error.message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _copyPassword(String password) async {
    try {
      await Clipboard.setData(ClipboardData(text: password));
      if (mounted) {
        _showMessage('Пароль скопирован.');
      }
    } on PlatformException {
      if (mounted) {
        _showMessage('Не удалось скопировать пароль.');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildGenerator(BuildContext context) {
    final password = _generatedPassword;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _lengthController,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Длина пароля',
            border: const OutlineInputBorder(),
            errorText: _lengthError,
          ),
          onChanged: (_) {
            if (_lengthError != null) {
              setState(() {
                _lengthError = null;
              });
            }
          },
          onSubmitted: (_) => _generatePassword(),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _isLoading ? null : _generatePassword,
          child: Text(_isLoading ? 'Генерация…' : 'Сгенерировать пароль'),
        ),
        if (password != null) ...[
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _highlightController,
            builder: (context, child) {
              final cardColor =
                  CardTheme.of(context).color ??
                  Theme.of(context).colorScheme.surfaceContainerLow;
              return Card(
                color: Color.lerp(
                  Colors.yellow.shade200,
                  cardColor,
                  _highlightController.value,
                ),
                child: child,
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      password,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Скопировать пароль',
                    onPressed: () => _copyPassword(password),
                    icon: const Icon(Icons.copy),
                  ),
                  IconButton(
                    tooltip: 'Добавить в список',
                    onPressed: () {
                      setState(() {
                        _passwords.add(password);
                      });
                      _showMessage('Пароль добавлен в список.');
                    },
                    icon: const Icon(Icons.playlist_add),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        Text('Список паролей', style: Theme.of(context).textTheme.titleLarge),
        if (_passwords.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Список пока пуст.'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Генератор паролей')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _passwords.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildGenerator(context);
                }

                final passwordIndex = index - 1;
                final password = _passwords[passwordIndex];
                return ListTile(
                  contentPadding: const EdgeInsets.only(left: 12, right: 8),
                  title: Text(password),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Скопировать из списка',
                        onPressed: () => _copyPassword(password),
                        icon: const Icon(Icons.copy),
                      ),
                      IconButton(
                        tooltip: 'Удалить из списка',
                        onPressed: () {
                          setState(() {
                            _passwords.removeAt(passwordIndex);
                          });
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
