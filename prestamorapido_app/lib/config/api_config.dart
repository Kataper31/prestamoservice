class ApiConfig {
  ApiConfig._();

  // Emulador Android: http://10.0.2.2:8080
  // Celular por USB + adb reverse: http://127.0.0.1:8080
  // Render: https://tu-api.onrender.com
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}
