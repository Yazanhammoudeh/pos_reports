import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'api_exception.dart';
import 'pos_server_config.dart';

/// The single place that talks HTTP to the POS server.
///
/// Every endpoint returns an envelope `{success, message, data}`.
/// Non-JSON answers mean a wrong IP/port and are reported as a malformed response.
class ApiClient {
  ApiClient({required PosServerConfig config, Dio? dio, String? token})
      : _config = config,
        _token = token,
        _dio = dio ??
            Dio()
              ..httpClientAdapter = IOHttpClientAdapter(
                createHttpClient: () => HttpClient()
                  ..idleTimeout = const Duration(seconds: 20),
              ) {
    _applyConfig();
  }

  final Dio _dio;
  PosServerConfig _config;
  String? _token;

  PosServerConfig get config => _config;

  static const connectTimeout = Duration(seconds: 5);
  static const receiveTimeout = Duration(seconds: 15);
  static const probeTimeout = Duration(seconds: 4);

  /// Fast reachability check used by the "Test connection" button.
  Future<bool> probe() async {
    try {
      final response = await _dio.get<List<int>>(
        '/api/users',
        options: Options(
          connectTimeout: probeTimeout,
          receiveTimeout: probeTimeout,
          sendTimeout: probeTimeout,
        ),
      );
      final code = response.statusCode ?? 0;
      return code >= 200 && code < 400;
    } catch (_) {
      return false;
    }
  }

  void updateConfig(PosServerConfig config) {
    _config = config;
    _applyConfig();
  }

  void setToken(String? token) {
    _token = token;
    _applyConfig();
  }

  void _applyConfig() {
    final headers = <String, String>{'Accept': '*/*'};
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    _dio.options = BaseOptions(
      baseUrl: _config.baseUrl,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
      sendTimeout: connectTimeout,
      responseType: ResponseType.bytes,
      validateStatus: (_) => true,
      headers: headers,
    );
  }

  void close() => _dio.close(force: true);

  /// GET an endpoint whose `data` is a single object (the report services).
  Future<Map<String, Object?>> getData(String path) async {
    final data = await _getData(path);
    if (data is! Map) {
      throw ApiException(
        ApiFailureKind.malformedResponse,
        'Expected "data" to be an object but got ${data.runtimeType}',
        endpoint: path,
      );
    }
    return data.cast<String, Object?>();
  }

  Future<List<Map<String, Object?>>> getList(String path) async {
    final data = await _getData(path);
    if (data == null) return const [];
    if (data is! List) {
      throw ApiException(
        ApiFailureKind.malformedResponse,
        'Expected "data" to be a list but got ${data.runtimeType}',
        endpoint: path,
      );
    }
    return data.whereType<Map>().map((e) => e.cast<String, Object?>()).toList();
  }

  Future<Object?> _getData(String path) async {
    late final Response<List<int>> response;
    try {
      response = await _dio.get<List<int>>(path);
    } on DioException catch (e) {
      throw ApiException(
        ApiFailureKind.unreachable,
        e.message ?? 'Server unreachable',
        endpoint: path,
      );
    }

    if (response.statusCode == 404) {
      throw ApiException(ApiFailureKind.notFound, 'Not found', endpoint: path);
    }
    if (response.statusCode == null || response.statusCode! >= 500) {
      throw ApiException(
        ApiFailureKind.serverError,
        'Server error ${response.statusCode}',
        endpoint: path,
      );
    }
    if (response.data == null) {
      throw ApiException(
        ApiFailureKind.malformedResponse,
        'Empty response',
        endpoint: path,
      );
    }

    final text = utf8.decode(response.data!, allowMalformed: true);
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map) {
        throw ApiException(
          ApiFailureKind.malformedResponse,
          'Unexpected JSON shape',
          endpoint: path,
        );
      }
      return decoded['data'];
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        ApiFailureKind.malformedResponse,
        'Non-JSON response — check the server address and port',
        endpoint: path,
      );
    }
  }
}
