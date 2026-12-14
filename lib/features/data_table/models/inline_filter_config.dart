/// Query serialization configuration for an inline filter.
class InlineFilterQueryConfig {
  const InlineFilterQueryConfig({
    this.operatorName,
    this.alwaysInclude = false,
    this.emptyValue = '',
  });

  /// Query operator (e.g. `eq`, `like`, `range`).
  final String? operatorName;

  /// Whether the query parameter should still be sent when cleared/empty.
  final bool alwaysInclude;

  /// Value sent when [alwaysInclude] is true and the filter is cleared.
  final String emptyValue;

  factory InlineFilterQueryConfig.fromJson(Map<String, dynamic> json) {
    final queryMap = json['query'] is Map
        ? Map<String, dynamic>.from(json['query'] as Map)
        : const <String, dynamic>{};

    final rawAlwaysInclude =
        queryMap['always_include'] ?? json['always_include'];
    final alwaysInclude =
        rawAlwaysInclude == true || rawAlwaysInclude == 'true';

    final rawEmptyValue = queryMap['empty_value'] ?? json['empty_value'];
    final emptyValue = rawEmptyValue?.toString() ?? '';

    final operatorName =
        (queryMap['operator'] ?? json['operator'])?.toString();

    return InlineFilterQueryConfig(
      operatorName: operatorName,
      alwaysInclude: alwaysInclude,
      emptyValue: emptyValue,
    );
  }
}

/// Normalized configuration for [InlineFilter], supporting both the canonical
/// nested schema and legacy flat filter JSON.
class InlineFilterConfig {
  const InlineFilterConfig({
    this.reference,
    this.label,
    this.type,
    this.mode,
    this.format,
    this.width,
    this.clearable = true,
    this.defaultValue,
    this.query = const InlineFilterQueryConfig(),
    this.optionsSource,
    this.endpoint,
    this.valueLabels,
  });

  final String? reference;
  final String? label;
  final String? type;
  final String? mode;
  final String? format;
  final double? width;
  final bool clearable;
  final String? defaultValue;
  final InlineFilterQueryConfig query;
  final String? optionsSource;
  final String? endpoint;
  final Map<String, String>? valueLabels;

  factory InlineFilterConfig.fromJson(Map<String, dynamic> json) {
    final rawClearable = json['clearable'];
    final clearable = rawClearable != false && rawClearable != 'false';

    final rawDefault = json['default'];
    final defaultStr = rawDefault?.toString();
    final normalizedDefault =
        (defaultStr == null || defaultStr.isEmpty) ? null : defaultStr;

    final rawLabel = json['label']?.toString();
    final label = (rawLabel != null && rawLabel.isNotEmpty) ? rawLabel : null;

    return InlineFilterConfig(
      reference: json['reference']?.toString(),
      label: label,
      type: json['type']?.toString(),
      mode: json['mode']?.toString(),
      format: json['format']?.toString(),
      width: (json['width'] as num?)?.toDouble(),
      clearable: clearable,
      defaultValue: normalizedDefault,
      query: InlineFilterQueryConfig.fromJson(json),
      optionsSource: json['options_source']?.toString(),
      endpoint: json['endpoint']?.toString(),
      valueLabels: _extractInlineValueLabels(json),
    );
  }

  static Map<String, String>? _extractInlineValueLabels(
    Map<String, dynamic> config,
  ) {
    final rawLabels = config['value_labels'] ?? config['valueLabels'];
    if (rawLabels is Map && rawLabels.isNotEmpty) {
      return rawLabels.map(
        (k, v) => MapEntry(k.toString(), v?.toString() ?? k.toString()),
      );
    }
    final rawOptions = config['options'];
    if (rawOptions is List && rawOptions.isNotEmpty) {
      final result = <String, String>{};
      for (final item in rawOptions) {
        if (item is Map) {
          final val = item['value']?.toString();
          if (val == null) continue;
          result[val] = item['label']?.toString() ?? val;
        }
      }
      if (result.isNotEmpty) return result;
    }
    return null;
  }
}
