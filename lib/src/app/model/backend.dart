import 'package:flx_nocode_flutter/core/utils/js/string_js_interpolation.dart';
import 'package:flx_nocode_flutter/features/entity/models/rule.dart';
import 'package:hive/hive.dart';

import 'backend_other.dart';

class Backend extends HiveObject {
  final BackendEndpoint? readAll;
  final BackendEndpoint? read;
  final BackendEndpoint? create;
  final BackendEndpoint? update;
  final BackendEndpoint? deleteX;
  final List<BackendOther> others;

  Backend({
    this.readAll,
    this.read,
    this.create,
    this.update,
    this.deleteX,
    required this.others,
  });

  Backend copyWith({
    BackendEndpoint? readAll,
    BackendEndpoint? read,
    BackendEndpoint? create,
    BackendEndpoint? update,
    BackendEndpoint? deleteX,
    List<BackendOther>? others,
  }) {
    return Backend(
      readAll: readAll ?? this.readAll,
      read: read ?? this.read,
      create: create ?? this.create,
      update: update ?? this.update,
      deleteX: deleteX ?? this.deleteX,
      others: others ?? this.others,
    );
  }

  factory Backend.fromJson(Map<String, dynamic> json) {
    try {
      return Backend(
        others: json['others'] != null
            ? BackendOther.fromJsonList(json['others'])
            : [],
        readAll: json['read_all'] != null
            ? BackendEndpoint.fromJson(json['read_all'])
            : null,
        read: json['read'] != null
            ? BackendEndpoint.fromJson(json['read'])
            : null,
        create: json['create'] != null
            ? BackendEndpoint.fromJson(json['create'])
            : null,
        update: json['update'] != null
            ? BackendEndpoint.fromJson(json['update'])
            : null,
        deleteX: json['delete'] != null
            ? BackendEndpoint.fromJson(json['delete'])
            : null,
      );
    } catch (e) {
      print('[Backend] fromJson: $e');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'read_all': readAll?.toJson(),
      'read': read?.toJson(),
      'create': create?.toJson(),
      'update': update?.toJson(),
      'delete': deleteX?.toJson(),
      'others': others.map((e) => e.toJson()).toList(),
    };
  }
}

/// Conditional URL override entry for [BackendEndpoint.urlVariants].
///
/// Evaluated in declaration order against the active request scope (including
/// `filters`, `parent`, `user`, and global variables). The first variant whose
/// [when] condition evaluates to `true` supplies the endpoint URL.
class BackendUrlVariant {
  /// Condition controlling when this URL variant applies.
  ///
  /// Supports either a declarative [Rule] (`Map<String, dynamic>`) or a JS
  /// boolean expression (`String`). When `null`, always matches.
  final dynamic when;

  /// Target endpoint URL template used when [when] matches.
  final String url;

  /// Optional mock data used when [BackendEndpoint.mockEnabled] is `true` and
  /// this variant matches. Falls back to [BackendEndpoint.mockData] when null.
  final Object? mockData;

  const BackendUrlVariant({
    this.when,
    required this.url,
    this.mockData,
  });

  factory BackendUrlVariant.fromJson(Map<String, dynamic> json) {
    final rawWhen = json['when'] ?? json['visible_if'] ?? json['rule'];
    final rawUrl = json['url']?.toString() ?? '';
    if (rawUrl.isEmpty) {
      throw const FormatException("BackendUrlVariant requires a non-empty 'url'.");
    }
    return BackendUrlVariant(
      when: rawWhen,
      url: rawUrl,
      mockData: json['mock_data'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (when != null) 'when': when,
      'url': url,
      if (mockData != null) 'mock_data': mockData,
    };
  }

  /// Evaluates [when] against [scope].
  bool matches(Map<String, dynamic> scope) {
    if (when == null) return true;
    if (when is bool) return when as bool;
    if (when is Rule) return (when as Rule).evaluate(scope);
    if (when is Map) {
      try {
        return Rule.fromMap((when as Map).cast<String, dynamic>())
            .evaluate(scope);
      } catch (_) {
        return false;
      }
    }
    if (when is String) {
      final expr = (when as String).trim();
      if (expr.isEmpty) return true;
      return expr.evaluateVisibility(scope);
    }
    return false;
  }
}

class BackendEndpoint extends HiveObject {
  final String method;
  final String url;

  /// Optional ordered list of conditional URL overrides evaluated before falling
  /// back to [url].
  final List<BackendUrlVariant> urlVariants;

  final Map<String, Object>? data;
  final Map<String, String>? headers;

  /// Whether the response of this endpoint should be cached.
  final bool cached;

  /// Cache duration string (e.g. "23s", "34m", "45d").
  /// s=seconds, m=minutes, h=hours, d=days
  final String? cacheDuration;

  /// Whether to use mock data instead of calling the actual API.
  final bool mockEnabled;

  /// The data to return when [mockEnabled] is true.
  final Object? mockData;

  BackendEndpoint({
    required this.method,
    required this.url,
    this.urlVariants = const [],
    this.data,
    this.headers,
    this.cached = false,
    this.cacheDuration,
    this.mockEnabled = false,
    this.mockData,
  });

  BackendEndpoint copyWith({
    String? method,
    String? url,
    List<BackendUrlVariant>? urlVariants,
    Map<String, Object>? data,
    Map<String, String>? headers,
    bool? cached,
    String? cacheDuration,
    bool? mockEnabled,
    Object? mockData,
  }) {
    return BackendEndpoint(
      method: method ?? this.method,
      url: url ?? this.url,
      urlVariants: urlVariants ?? this.urlVariants,
      data: data ?? this.data,
      headers: headers ?? this.headers,
      cached: cached ?? this.cached,
      cacheDuration: cacheDuration ?? this.cacheDuration,
      mockEnabled: mockEnabled ?? this.mockEnabled,
      mockData: mockData ?? this.mockData,
    );
  }

  /// Factory constructor to create [BackendEndpoint] from JSON.
  factory BackendEndpoint.fromJson(Map<String, Object?> json) {
    try {
      final rawVariants = json['url_variants'];
      final urlVariants = rawVariants is List
          ? rawVariants
              .whereType<Map>()
              .map(
                (e) => BackendUrlVariant.fromJson(e.cast<String, dynamic>()),
              )
              .toList()
          : const <BackendUrlVariant>[];

      return BackendEndpoint(
        method: (json['method'] as String?) ?? '',
        url: (json['url'] as String?) ?? '',
        urlVariants: urlVariants,
        data: (json['data'] as Map?)?.cast<String, Object>(),
        headers: (json['headers'] as Map?)?.cast<String, String>(),
        cached: (json['cached'] as bool?) ?? false,
        cacheDuration: json['cache_duration'] as String?,
        mockEnabled: (json['mock_enabled'] as bool?) ?? false,
        mockData: json['mock_data'],
      );
    } catch (e) {
      // Hindari print berlebihan di production; ganti dengan logger bila perlu.
      // ignore: avoid_print
      print('[BackendEndpoint] fromJson: $e');
      rethrow;
    }
  }

  /// Converts this [BackendEndpoint] into JSON.
  Map<String, Object?> toJson() {
    return {
      'method': method,
      'url': url,
      if (urlVariants.isNotEmpty)
        'url_variants': urlVariants.map((e) => e.toJson()).toList(),
      'data': data,
      'headers': headers,
      'cached': cached,
      'cache_duration': cacheDuration,
      'mock_enabled': mockEnabled,
      'mock_data': mockData,
    };
  }
}

extension BackendEndpointExt on BackendEndpoint {
  /// Resolves the raw URL template by checking [urlVariants] against [scope]
  /// in declaration order and falling back to [url].
  String resolveUrl([Map<String, dynamic>? scope]) {
    if (urlVariants.isEmpty) return url;
    final evalScope = scope ?? const <String, dynamic>{};
    for (final variant in urlVariants) {
      if (variant.matches(evalScope)) {
        return variant.url;
      }
    }
    return url;
  }

  /// Returns the URL with dynamic values replaced using `data`.
  String get urlWithValues {
    return urlWithValuesReplace(url, data ?? {});
  }

  /// Returns cache duration in seconds, parsed from [cacheDuration].
  int? get cacheDurationSeconds {
    if (cacheDuration == null || cacheDuration!.isEmpty) return null;

    final match = RegExp(r'^(\d+)([smhd])$').firstMatch(cacheDuration!.trim());
    if (match == null) return null;

    final value = int.tryParse(match.group(1)!);
    if (value == null) return null;

    switch (match.group(2)) {
      case 's':
        return value;
      case 'm':
        return value * 60;
      case 'h':
        return value * 3600;
      case 'd':
        return value * 86400;
      default:
        return null;
    }
  }

  /// Builds the request body by merging static [data] with provided [filters].
  Map<String, dynamic> body({
    required Map<String, dynamic> filters,
  }) {
    return mapAddPageData(
      data: data ?? {},
      filters: filters,
    );
  }
}
