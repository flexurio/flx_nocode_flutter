import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flx_nocode_flutter/core/utils/js/string_js_interpolation.dart';
import 'package:flx_nocode_flutter/features/layout_form/models/layout_form.dart';
import 'package:flx_nocode_flutter/shared/services/http_request_executor.dart';
import 'package:hive/hive.dart';
import 'package:flx_nocode_flutter/src/app/util/string.dart';

/// Represents HTTP request configuration data used by actions.
///
/// This model is typically stored in Hive and used by dynamic actions
/// to perform HTTP requests without hardcoding endpoints in the app.
///
/// ### Supported features
/// - Custom HTTP method (GET, POST, PUT, PATCH, DELETE, etc.)
/// - Configurable URL, headers, and body
/// - Ability to send body as JSON or `multipart/form-data` via [useFormData]
/// - String templating inside [body] and [headers]
///
/// ### Example JSON
/// ```json
/// {
///   "method": "POST",
///   "url": "https://api.example.com/customers",
///   "headers": {
///     "Authorization": "Bearer ${token}",
///     "Content-Type": "application/json"
///   },
///   "body": {
///     "name": "${customer_name}",
///     "email": "${customer_email}"
///   },
///   "use_form_data": false
/// }
/// ```
///
/// [HttpDataExtension.execute] will convert this configuration into
/// an actual HTTP request using Dio.
class HttpData extends HiveObject {
  /// HTTP method, e.g. `"GET"`, `"POST"`, `"PUT"`, `"DELETE"`.
  ///
  /// Will be converted to uppercase before executing the request.
  final String method;

  /// Target endpoint URL for the request.
  ///
  /// Can contain template placeholders (e.g. `https://api.com/users/${id}`),
  /// which should be resolved before calling [execute].
  final String url;

  /// HTTP headers to be sent with the request.
  ///
  /// Values may contain template placeholders such as `${token}`.
  final Map<String, String> headers;

  /// JSON request body, can contain template variables such as `${id}`.
  ///
  /// Supports JSON Object (`Map<String, dynamic>`), JSON Array (`List<dynamic>`),
  /// a template expression string (e.g. `"{{ vars.items }}"`), or `null`.
  ///
  /// - For `GET` / non-body methods, a `Map` body will be converted to query parameters.
  /// - For `POST`, `PUT`, `PATCH`, this will be sent as body
  ///   (either JSON or `FormData` when `body` is a `Map`, depending on [useFormData]).
  final Object? body;

  /// Whether [body] contains a non-empty payload.
  bool get hasBody {
    final current = body;
    if (current == null) return false;
    if (current is Map) return current.isNotEmpty;
    if (current is List) return current.isNotEmpty;
    if (current is String) return current.trim().isNotEmpty;
    return true;
  }

  /// Safe `Map<String, dynamic>` view of [body] for legacy callers/editors.
  /// Returns an empty map when [body] is not a `Map`.
  Map<String, dynamic> get bodyAsMap {
    final current = body;
    if (current is Map<String, dynamic>) return current;
    if (current is Map) return _normalizeMap(current);
    return const <String, dynamic>{};
  }

  /// Safe `List<dynamic>` view of [body].
  /// Returns an empty list when [body] is not a `List`.
  List<dynamic> get bodyAsList {
    final current = body;
    if (current is List) return _normalizeList(current);
    return const <dynamic>[];
  }

  static Map<String, dynamic> _normalizeMap(Map<dynamic, dynamic> raw) {
    return raw.map<String, dynamic>(
      (key, value) => MapEntry(key.toString(), _normalizeNested(value)),
    );
  }

  static List<dynamic> _normalizeList(List<dynamic> raw) {
    return raw.map<dynamic>(_normalizeNested).toList();
  }

  static dynamic _normalizeNested(dynamic value) {
    if (value is Map) return _normalizeMap(value);
    if (value is List) return _normalizeList(value);
    return value;
  }

  /// Normalizes a raw JSON `body` value into a `Map<String, dynamic>`,
  /// `List<dynamic>`, or template `String`.
  static Object? normalizeBody(Object? raw) {
    if (raw == null) return const <String, dynamic>{};
    if (raw is Map) return _normalizeMap(raw);
    if (raw is List) return _normalizeList(raw);
    if (raw is String) return raw;
    throw FormatException(
      'HttpData.body must be a JSON object, JSON array, or template string, got ${raw.runtimeType}.',
    );
  }

  /// Whether to send [body] as Dio [FormData] (`multipart/form-data`).
  ///
  /// This is useful when uploading files or when backend expects
  /// form-encoded / multipart payload instead of raw JSON.
  final bool useFormData;

  /// Whether to use mock data instead of calling the actual API.
  final bool mockEnabled;

  /// The data to return when [mockEnabled] is true.
  final Object? mockData;

  /// Optional JSON path to extract error message from response.
  final String? errorMessagePath;

  /// Creates a new immutable [HttpData] instance.
  HttpData({
    required this.method,
    required this.url,
    required this.headers,
    required this.body,
    this.useFormData = false,
    this.mockEnabled = false,
    this.mockData,
    this.errorMessagePath,
  });

  /// Creates a modified copy of this [HttpData].
  ///
  /// Only the parameters that are not `null` will override
  /// the existing values.
  ///
  /// ```dart
  /// final updated = httpData.copyWith(
  ///   url: 'https://api.example.com/users/$id',
  /// );
  /// ```
  HttpData copyWith({
    String? method,
    String? url,
    Map<String, String>? headers,
    Object? body,
    bool? useFormData,
    bool? mockEnabled,
    Object? mockData,
    String? errorMessagePath,
  }) {
    return HttpData(
      method: method ?? this.method,
      url: url ?? this.url,
      headers: headers ?? this.headers,
      body: body ?? this.body,
      useFormData: useFormData ?? this.useFormData,
      mockEnabled: mockEnabled ?? this.mockEnabled,
      mockData: mockData ?? this.mockData,
      errorMessagePath: errorMessagePath ?? this.errorMessagePath,
    );
  }

  /// Creates an [HttpData] instance from a JSON-compatible map.
  ///
  /// Expected JSON structure:
  /// ```json
  /// {
  ///   "method": "GET",
  ///   "url": "https://api.example.com",
  ///   "headers": { "Authorization": "Bearer ${token}" },
  ///   "body": { "id": "${id}" },
  ///   "use_form_data": false
  /// }
  /// ```
  factory HttpData.fromJson(Map<String, dynamic> json) {
    return HttpData(
      method: json['method'],
      url: json['url'],
      headers: Map<String, String>.from(json['headers'] ?? const {}),
      body: normalizeBody(json['body']),
      useFormData: json['use_form_data'] ?? false,
      mockEnabled: json['mock_enabled'] ?? false,
      mockData: json['mock_data'],
      errorMessagePath: json['error_message_path'],
    );
  }

  factory HttpData.empty() => HttpData(
        method: 'GET',
        url: '',
        headers: {},
        body: {},
        useFormData: false,
      );

  /// Converts this [HttpData] instance into a JSON-compatible map.
  ///
  /// Example output:
  /// ```json
  /// {
  ///   "method": "POST",
  ///   "url": "https://api.example.com/customers",
  ///   "headers": {
  ///     "Authorization": "Bearer ${token}"
  ///   },
  ///   "body": {
  ///     "name": "${customer_name}"
  ///   },
  ///   "use_form_data": false
  /// }
  /// ```
  Map<String, dynamic> toJson() {
    return {
      'method': method,
      'url': url,
      'headers': headers,
      'body': body,
      'use_form_data': useFormData,
      'mock_enabled': mockEnabled,
      'mock_data': mockData,
      'error_message_path': errorMessagePath,
    };
  }
}

extension HttpDataExtension on HttpData {
  /// Build HttpRequestConfig dari HttpData.
  HttpRequestConfig toRequestConfig(JsonMap data) {
    // String interpolation for URL and body.
    // Query parameters are assumed to be part of the URL string.
    String processedUrl = url.renderWithData(data).interpolateJavascript(data);
    final interpolatedBody = _interpolateBody(data);

    return HttpRequestConfig(
      method: method.toUpperCase(),
      url: processedUrl,
      headers: _interpolateHeaders(data),
      body: interpolatedBody,
      asFormData: useFormData,
      mockEnabled: mockEnabled,
      mockData: mockData,
      errorMessagePath: errorMessagePath,
    );
  }

  /// Build HttpRequestConfig dari HttpData untuk banyak data (List).
  HttpRequestConfig toRequestConfigMultiple(List<Map<String, dynamic>> data) {
    final merged = _mergeData(data);
    final scope = <String, dynamic>{
      ...merged,
      if (!merged.containsKey('selected')) 'selected': data,
    };
    String processedUrl =
        url.replaceStringWithValuesMultiple(data).interpolateJavascript(scope);

    final interpolatedBody = _interpolateBodyMultiple(data, scope);

    final interpolatedHeaders = headers.map((key, value) {
      final processed = value
          .replaceStringWithValuesMultiple(data)
          .interpolateJavascript(scope);
      return MapEntry(key, processed);
    });

    return HttpRequestConfig(
      method: method.toUpperCase(),
      url: processedUrl,
      headers: interpolatedHeaders,
      body: interpolatedBody,
      asFormData: useFormData,
      mockEnabled: mockEnabled,
      mockData: mockData,
      errorMessagePath: errorMessagePath,
    );
  }

  Map<String, dynamic> _mergeData(List<Map<String, dynamic>> data) {
    if (data.isEmpty) return {};
    final merged = <String, dynamic>{};
    merged.addAll(data.first);

    final allKeys = data.expand((e) => e.keys).toSet();
    for (final key in allKeys) {
      final uniqueValues = data
          .map((e) => e[key]?.toString() ?? '')
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();

      if (uniqueValues.length == 1) {
        merged[key] = uniqueValues.first;
      } else if (uniqueValues.length > 1) {
        merged[key] = uniqueValues.join(',');
      } else {
        merged[key] = '';
      }
    }
    return merged;
  }

  Map<String, String> _interpolateHeaders(JsonMap data) {
    final interpolated = headers.map((key, value) {
      final processed = value.renderWithData(data).interpolateJavascript(data);
      return MapEntry(key, processed);
    });

    // Auto-propagate X-Signature-Token if present in data['signature']['token'] or data['signature_token']
    if (!interpolated.containsKey('X-Signature-Token') && !interpolated.containsKey('x-signature-token')) {
      final sigToken = (data['signature'] is Map ? data['signature']['token'] ?? data['signature']['signature_token'] : null) ??
          data['signature_token'];
      if (sigToken != null && sigToken.toString().isNotEmpty) {
        interpolated['X-Signature-Token'] = sigToken.toString();
      }
    }

    return interpolated;
  }

  static final RegExp _singleTemplateReg =
      RegExp(r'^\s*\{\{\s*((?:(?!\}\}).)*)\s*\}\}\s*$', dotAll: true);

  Object? _interpolateBody(JsonMap data) {
    return _interpolateBodyValue(
      body,
      interpolateLeaf: (s) => s.renderWithData(data).interpolateJavascript(data),
      evalTopLevelString: (expr) => '[[ $expr ]]'.interpolateJavascript(data),
    );
  }

  Object? _interpolateBodyMultiple(
    List<Map<String, dynamic>> data,
    Map<String, dynamic> scope,
  ) {
    return _interpolateBodyValue(
      body,
      interpolateLeaf: (s) =>
          s.replaceStringWithValuesMultiple(data).interpolateJavascript(scope),
      evalTopLevelString: (expr) => '[[ $expr ]]'.interpolateJavascript(scope),
    );
  }

  Object? _interpolateBodyValue(
    Object? raw, {
    required String Function(String) interpolateLeaf,
    required String Function(String) evalTopLevelString,
  }) {
    if (raw == null) return null;
    if (raw is String) {
      final match = _singleTemplateReg.firstMatch(raw);
      if (match != null) {
        final expr = match.group(1)?.trim() ?? '';
        if (expr.isNotEmpty) {
          final jsonStr = evalTopLevelString(expr).trim();
          if (jsonStr == 'null' || jsonStr == 'undefined') return null;
          try {
            final decoded = jsonDecode(jsonStr);
            return HttpData.normalizeBody(decoded);
          } catch (_) {
            // Fall through to standard string interpolation.
          }
        }
      }
      return interpolateLeaf(raw);
    }
    return _interpolateNode(raw, interpolateLeaf);
  }

  dynamic _interpolateNode(
    dynamic node,
    String Function(String) interpolateLeaf,
  ) {
    if (node is Map) {
      return node.map<String, dynamic>(
        (key, value) => MapEntry(
          key.toString(),
          _interpolateNode(value, interpolateLeaf),
        ),
      );
    }
    if (node is List) {
      return node.map<dynamic>((e) => _interpolateNode(e, interpolateLeaf)).toList();
    }
    if (node is String) {
      return interpolateLeaf(node);
    }
    return node;
  }

  /// Eksekusi tanpa parameter.
  ///
  /// Contoh penggunaan:
  /// ```dart
  /// final result = await httpData.execute();
  /// ```
  Future<HttpRequestResult> execute(
    JsonMap data, {
    HttpRequestExecutor? executor,
  }) async {
    final exec = executor ?? HttpRequestExecutor();
    final config = toRequestConfig(data);
    return exec.execute(config);
  }

  /// Eksekusi dengan banyak data.
  Future<HttpRequestResult> executeMultiple(
    List<Map<String, dynamic>> data, {
    HttpRequestExecutor? executor,
  }) async {
    final exec = executor ?? HttpRequestExecutor();
    final config = toRequestConfigMultiple(data);
    return exec.execute(config);
  }
}
