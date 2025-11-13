import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  ApiClient({
    required String baseUrl,
    required Future<String> Function() tokenProvider,
    http.Client? httpClient,
  })  : _baseUri = Uri.parse(baseUrl),
        _tokenProvider = tokenProvider,
        _httpClient = httpClient ?? http.Client();

  final Uri _baseUri;
  final Future<String> Function() _tokenProvider;
  final http.Client _httpClient;

  Uri _buildUri(String path, [Map<String, String>? queryParams]) {
    final normalizedBasePath =
        _baseUri.path.isEmpty || _baseUri.path.endsWith('/')
            ? _baseUri.path
            : '${_baseUri.path}/';
    final sanitizedPath =
        path.startsWith('/') ? path.substring(1) : path;

    return Uri(
      scheme: _baseUri.scheme,
      host: _baseUri.host,
      port: _baseUri.hasPort ? _baseUri.port : null,
      path: '$normalizedBasePath$sanitizedPath',
      queryParameters: queryParams,
    );
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    return _request(
      method: 'GET',
      path: path,
      queryParams: queryParams,
    );
  }

  Future<List<dynamic>> getList(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    final token = await _tokenProvider();
    final uri = _buildUri(path, queryParams);
    final response = await _httpClient.get(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode >= 400) {
      throw ApiException(response.statusCode, response.body);
    }

    if (response.body.isEmpty) {
      return const [];
    }

    final decoded = json.decode(response.body);
    if (decoded is List<dynamic>) {
      return decoded;
    }
    if (decoded is Map<String, dynamic>) {
      return decoded['results'] as List<dynamic>? ?? [];
    }
    return const [];
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _request(
      method: 'POST',
      path: path,
      body: body,
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _request(
      method: 'PUT',
      path: path,
      body: body,
    );
  }

  Future<void> delete(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    await _request(
      method: 'DELETE',
      path: path,
      queryParams: queryParams,
    );
  }

  Future<Map<String, dynamic>> _request({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    Map<String, String>? queryParams,
  }) async {
    final token = await _tokenProvider();
    final uri = _buildUri(path, queryParams);
    if (kDebugMode) {
      final tokenPreview =
          token.length > 16 ? '${token.substring(0, 16)}...' : token;
      debugPrint(
        '[ApiClient] $method $uri '
        '(token length=${token.length}, preview=$tokenPreview)',
      );
    }

    final response = await _httpClient.send(
      http.Request(method, uri)
        ..headers.addAll({
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        })
        ..body = body != null ? json.encode(body) : '',
    );

    final responseBody = await response.stream.bytesToString();

    if (response.statusCode >= 400) {
      if (kDebugMode) {
        debugPrint(
          '[ApiClient] $method $uri failed with '
          'status ${response.statusCode}: $responseBody',
        );
      }
      throw ApiException(response.statusCode, responseBody);
    }

    if (kDebugMode) {
      debugPrint(
        '[ApiClient] $method $uri succeeded with status '
        '${response.statusCode}',
      );
    }

    if (responseBody.isEmpty) {
      return {};
    }

    return json.decode(responseBody) as Map<String, dynamic>;
  }
}
