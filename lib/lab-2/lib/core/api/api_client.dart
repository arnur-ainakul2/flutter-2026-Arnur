// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../storage/secure_store.dart';
import 'api_exception.dart';

/// The only place (with `*_repository.dart`) that knows `package:http`.
///
/// The token is read from [SecureStore] here, so no repository and no screen
/// ever sees it. Tests pass a `MockClient` and a fake store.
class ApiClient {
  ApiClient(
    this._client, {
    required this.host,
    SecureStore? store,
    this.sendToken = true,
  }) : _store = store;

  /// The composition root uses this so it never imports `package:http`.
  factory ApiClient.create({
    required String host,
    SecureStore? store,
    bool sendToken = true,
  }) =>
      ApiClient(http.Client(), host: host, store: store, sendToken: sendToken);

  final http.Client _client;
  final SecureStore? _store;
  final String host;

  /// A public host that rejects foreign credentials can opt out; see
  /// `main.dart` for the trips host.
  final bool sendToken;

  static const _timeout = Duration(seconds: 10);

  Uri uri(String path, [Map<String, String>? query]) =>
      Uri.https(host, path, query);

  Future<dynamic> getJson(Uri uri) async {
    final headers = await _headers();
    final response = await _send(
      'GET',
      uri,
      () => _client.get(uri, headers: headers),
    );
    _check(response, uri);
    return _decode(response, uri);
  }

  Future<dynamic> postJson(
    Uri uri,
    Object body, {
    Set<int> expected = const {200, 201},
  }) async {
    final headers = await _headers();
    final response = await _send(
      'POST',
      uri,
      () => _client.post(uri, headers: headers, body: jsonEncode(body)),
    );
    _check(response, uri);
    _expect(response, expected, uri);
    return _decode(response, uri);
  }

  Future<dynamic> putJson(
    Uri uri,
    Object body, {
    Set<int> expected = const {200},
  }) async {
    final headers = await _headers();
    final response = await _send(
      'PUT',
      uri,
      () => _client.put(uri, headers: headers, body: jsonEncode(body)),
    );
    _check(response, uri);
    _expect(response, expected, uri);
    return _decode(response, uri);
  }

  Future<void> delete(Uri uri, {Set<int> expected = const {200, 204}}) async {
    final headers = await _headers();
    final response = await _send(
      'DELETE',
      uri,
      () => _client.delete(uri, headers: headers),
    );
    _check(response, uri);
    _expect(response, expected, uri);
  }

  /// The token never leaves this method except as a header.
  Future<Map<String, String>> _headers() async {
    final token = sendToken ? await _store?.readToken() : null;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> _send(
    String method,
    Uri uri,
    Future<http.Response> Function() call,
  ) async {
    final watch = Stopwatch()..start();
    try {
      final response = await call().timeout(_timeout);
      if (kDebugMode) {
        // Method, path, status and time only. The token is never logged.
        log(
          '$method ${uri.path} -> ${response.statusCode} '
          '(${watch.elapsedMilliseconds} ms)',
          name: 'api',
        );
      }
      return response;
    } on SocketException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const NoConnectionException();
    }
  }

  /// Status first, body second - always.
  void _check(http.Response response, Uri uri) {
    final status = response.statusCode;
    if (status >= 200 && status < 300) return;
    if (status == 401) throw const UnauthorizedException();
    if (status == 404) throw NotFoundException('${uri.path} not found');
    if (status == 429) throw const RateLimitedException();
    throw ServerException(status);
  }

  void _expect(http.Response response, Set<int> expected, Uri uri) {
    if (expected.contains(response.statusCode)) return;
    throw BadResponseException(
      '${uri.path}: expected ${expected.join(' or ')}, '
      'got ${response.statusCode}',
    );
  }

  dynamic _decode(http.Response response, Uri uri) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw BadResponseException('${uri.path}: invalid JSON');
    }
  }
}
