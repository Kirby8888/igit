import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';

class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  Future<Map<String, dynamic>> get(
    String path, {
    String? token,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path')
        .replace(queryParameters: query);

    try {
      final response = await _httpClient.get(uri, headers: _headers(token));
      return _decode(response);
    } on http.ClientException {
      throw ApiException(
        'Unable to reach the server. Make sure Laravel is running and the API URL is correct.',
        isNetworkError: true,
      );
    } on FormatException {
      throw ApiException(
        'The server returned an invalid response. Check that the API route is returning JSON.',
      );
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _httpClient.post(
        Uri.parse('${AppConfig.apiBaseUrl}$path'),
        headers: _headers(token),
        body: jsonEncode(body ?? const {}),
      );
      return _decode(response);
    } on http.ClientException {
      throw ApiException(
        'Unable to reach the server. Make sure Laravel is running and the API URL is correct.',
        isNetworkError: true,
      );
    } on FormatException {
      throw ApiException(
        'The server returned an invalid response. Check that the API route is returning JSON.',
      );
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _httpClient.put(
        Uri.parse('${AppConfig.apiBaseUrl}$path'),
        headers: _headers(token),
        body: jsonEncode(body ?? const {}),
      );
      return _decode(response);
    } on http.ClientException {
      throw ApiException(
        'Unable to reach the server. Make sure Laravel is running and the API URL is correct.',
        isNetworkError: true,
      );
    } on FormatException {
      throw ApiException(
        'The server returned an invalid response. Check that the API route is returning JSON.',
      );
    }
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _httpClient.patch(
        Uri.parse('${AppConfig.apiBaseUrl}$path'),
        headers: _headers(token),
        body: jsonEncode(body ?? const {}),
      );
      return _decode(response);
    } on http.ClientException {
      throw ApiException(
        'Unable to reach the server. Make sure Laravel is running and the API URL is correct.',
        isNetworkError: true,
      );
    } on FormatException {
      throw ApiException(
        'The server returned an invalid response. Check that the API route is returning JSON.',
      );
    }
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    String? token,
  }) async {
    try {
      final response = await _httpClient.delete(
        Uri.parse('${AppConfig.apiBaseUrl}$path'),
        headers: _headers(token),
      );
      return _decode(response);
    } on http.ClientException {
      throw ApiException(
        'Unable to reach the server. Make sure Laravel is running and the API URL is correct.',
        isNetworkError: true,
      );
    } on FormatException {
      throw ApiException(
        'The server returned an invalid response. Check that the API route is returning JSON.',
      );
    }
  }

  Map<String, String> _headers(String? token) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  Map<String, dynamic> _decode(http.Response response) {
    final decoded = _decodeJsonBody(response);

    if (response.statusCode >= 400) {
      throw ApiException(
        decoded['message'] as String? ??
            'Request failed with status ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }

    return decoded;
  }

  Map<String, dynamic> _decodeJsonBody(http.Response response) {
    if (response.body.isEmpty) {
      return <String, dynamic>{};
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }

    throw const FormatException('Expected a JSON object response.');
  }
}
