import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// The only place (with *_repository.dart) that knows package:http.
/// Tests pass a MockClient here; the app lets the default http.Client() in.
class ApiClient {
  ApiClient({http.Client? client, this.host = 'jsonplaceholder.typicode.com'})
    : _client = client ?? http.Client();

  final http.Client _client;

  /// The build-time host from [Env.host] is passed in by `main()`. The field is
  /// mutable so the debug-only developer switch can point the app at another
  /// host without rebuilding; release builds never reach that code.
  String host;

  static const _timeout = Duration(seconds: 10);

  Map<String, String> get _headers => const {'Accept': 'application/json'};

  Uri uri(String path, [Map<String, String>? query]) =>
      Uri.https(host, path, query);

  Future<dynamic> getJson(Uri uri) async {
    final response = await _send(() => _client.get(uri, headers: _headers));
    _check(response);
    return _decode(response);
  }

  Future<dynamic> postJson(Uri uri, Object body, {int expect = 201}) async {
    final response = await _send(
      () => _client.post(
        uri,
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ),
    );
    _check(response);
    if (response.statusCode != expect) {
      throw BadResponseException(
        '${uri.path}: expected $expect, got ${response.statusCode}',
      );
    }
    return _decode(response);
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      final response = await call().timeout(_timeout);
      if (kDebugMode) {
        log(
          '${response.request?.method} ${response.request?.url} '
          '-> ${response.statusCode}',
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
  void _check(http.Response response) {
    final status = response.statusCode;
    if (status >= 200 && status < 300) return;
    if (status == 401) throw const UnauthorizedException();
    if (status == 404) throw const NotFoundException();
    throw ServerException(status);
  }

  dynamic _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const BadResponseException('invalid JSON');
    }
  }
}
