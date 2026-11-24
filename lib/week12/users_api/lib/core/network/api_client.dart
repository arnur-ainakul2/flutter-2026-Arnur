import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../storage/secure_store.dart';

class NoConnectionException implements Exception {
  const NoConnectionException();
  @override
  String toString() => 'No connection';
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// The only place (together with main.dart) that knows about package:http.
/// The token never leaves this class: the repository and screens never see it.
class ApiClient {
  ApiClient(this._client, this._store);

  final http.Client _client;
  final SecureStore _store;

  Future<Map<String, String>> _headers() async => {
    'Accept': 'application/json',
    if (await _store.readToken() case final t?) 'Authorization': 'Bearer $t',
  };

  Future<dynamic> getJson(String url) async {
    try {
      final response = await _client
          .get(Uri.parse(url), headers: await _headers())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw ApiException(
          'Server answered ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }
      return jsonDecode(response.body);
    } on SocketException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const NoConnectionException();
    }
  }

  Future<dynamic> postJson(String url, Object body) async {
    try {
      final response = await _client
          .post(
            Uri.parse(url),
            headers: {
              ...await _headers(),
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 201) {
        throw ApiException('Server answered ${response.statusCode}',
            statusCode: response.statusCode);
      }
      return jsonDecode(response.body);
    } on SocketException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const NoConnectionException();
    }
  }
}
