import 'package:flx_nocode_flutter/features/entity/models/entity.dart';

class Filter {
  final String reference;
  final String value;
  final String? backendKey;

  /// Whether this filter should be appended to backend HTTP query parameters.
  ///
  /// Defaults to `true` for backward compatibility. Set to `false` for UI-only
  /// or endpoint-routing filters.
  final bool sendAsParam;

  Filter({
    required this.reference,
    required this.value,
    this.backendKey,
    this.sendAsParam = true,
  });

  Filter copyWith({
    String? reference,
    String? value,
    String? backendKey,
    bool? sendAsParam,
  }) {
    return Filter(
      reference: reference ?? this.reference,
      value: value ?? this.value,
      backendKey: backendKey ?? this.backendKey,
      sendAsParam: sendAsParam ?? this.sendAsParam,
    );
  }

  String getLabel(EntityCustom entity) {
    final keys = reference.split('|');
    final labels = <String>[];
    for (final key in keys) {
      final index = entity.fields.indexWhere((e) => e.reference == key);
      if (index != -1) {
        final label = entity.fields[index].label;
        labels.add(label);
      } else {
        labels.add(key);
      }
    }
    return labels.join(' | ');
  }

  String getKeyBackend() {
    if (backendKey != null && backendKey!.isNotEmpty) {
      return backendKey!;
    }
    if (reference.contains('|')) {
      final keys = reference.split('|');
      return keys.map((e) => '$e.like').join('|');
    }
    return '$reference.eq';
  }

  Map<String, String> getBackendParams() {
    if (value.startsWith('__range__')) {
      final parts = value.replaceFirst('__range__', '').split('|');
      if (parts.length == 2) {
        return {
          '$reference.gte': parts[0],
          '$reference.lte': parts[1],
        };
      }
    }
    return {getKeyBackend(): value};
  }
}

extension FilterList on List<Filter> {
  Map<String, String> toMap() => Map.fromEntries(
        map(
          (e) => MapEntry(e.reference, e.value),
        ),
      );
}
