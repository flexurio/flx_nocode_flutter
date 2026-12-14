import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/features/data_table/models/inline_filter_config.dart';
import 'package:flx_nocode_flutter/features/field/domain/extensions/entity_field_extensions.dart';
import 'package:flx_nocode_flutter/features/field/models/field.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';
import 'package:flx_nocode_flutter/src/app/view/widget/entity_drop_down.dart';

class InlineFilter extends StatefulWidget {
  const InlineFilter({
    super.key,
    required this.field,
    this.initialValue,
    required this.onChanged,
    this.config = const {},
    this.parentData = const [],
  });

  final EntityField field;
  final String? initialValue;
  final ValueChanged<String?> onChanged;
  final Map<String, dynamic> config;
  final List<Map<String, dynamic>> parentData;

  @override
  State<InlineFilter> createState() => _InlineFilterState();
}

class _InlineFilterState extends State<InlineFilter> {
  final _controller = TextEditingController();
  Timer? _debounce;
  PickerDateRange? _selectedDateRange;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _parseInitialValue();
  }

  @override
  void didUpdateWidget(covariant InlineFilter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue ||
        widget.config['mode'] != oldWidget.config['mode']) {
      _parseInitialValue();
    }
  }

  void _parseInitialValue() {
    if (widget.initialValue == null || widget.initialValue!.isEmpty) {
      _selectedDateRange = null;
      _selectedDate = null;
      _controller.clear();
      return;
    }

    final val = widget.initialValue!;
    _controller.text = val;

    if (widget.field.isDateTime || widget.field.type == 'date') {
      try {
        final mode = widget.config['mode'] ?? 'date_range';

        if (val.startsWith('__range__')) {
          final rangeContent = val.replaceFirst('__range__', '');
          final parts = rangeContent.split('|');
          if (parts.length == 2) {
            final start = DateTime.tryParse(parts[0].split(' ')[0]);
            final end = DateTime.tryParse(parts[1].split(' ')[0]);
            if (mode == 'date_range') {
              _selectedDateRange = PickerDateRange(start, end);
            } else {
              _selectedDate = start;
            }
          }
        } else {
          // Legacy or fallback format
          if (mode == 'date_range') {
            if (val.contains(':')) {
              final split = val.split(':');
              _selectedDateRange = PickerDateRange(
                DateTime.tryParse(split[0]),
                DateTime.tryParse(split[1]),
              );
            } else {
              final date = DateTime.tryParse(val);
              _selectedDateRange = PickerDateRange(date, date);
            }
          } else if (mode == 'year_month') {
            try {
              _selectedDate = DateFormat(widget.field.dateTimeFormat).parse(val);
            } catch (_) {
              _selectedDate = DateTime.tryParse('$val-01');
            }
          } else if (mode == 'year') {
            _selectedDate = DateTime(int.tryParse(val) ?? DateTime.now().year);
          } else {
            _selectedDate = DateTime.tryParse(val);
          }
        }
      } catch (_) {
        _selectedDate = null;
        _selectedDateRange = null;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      widget.onChanged(query.isEmpty ? null : query);
    });
  }

  void _onDateRangeChanged(PickerDateRange range) {
    setState(() {
      _selectedDateRange = range;
    });

    if (range.startDate == null) {
      widget.onChanged(null);
      return;
    }

    final start = DateFormat('yyyy-MM-dd').format(range.startDate!);
    final end = range.endDate != null
        ? DateFormat('yyyy-MM-dd').format(range.endDate!)
        : start;

    widget.onChanged('__range__$start 00:00:00|$end 23:59:59');
  }

  void _onDateChanged(DateTime? date, String format) {
    setState(() {
      _selectedDate = date;
    });
    if (date == null) {
      widget.onChanged(null);
    } else {
      try {
        final val = DateFormat(format).format(date);
        if (format == 'yyyy-MM-dd') {
          widget.onChanged('__range__$val 00:00:00|$val 23:59:59');
        } else {
          widget.onChanged(val);
        }
      } catch (e) {
        widget.onChanged(date.toString());
      }
    }
  }

  InlineFilterConfig get _config => InlineFilterConfig.fromJson(widget.config);

  void _clearDateRange() {
    setState(() {
      _selectedDateRange = null;
    });
    widget.onChanged(null);
  }

  void _clearText() {
    _debounce?.cancel();
    setState(() {
      _controller.clear();
    });
    widget.onChanged(null);
  }

  Widget _buildClearableDateWrapper({
    required Widget child,
    required bool hasValue,
    required bool clearable,
    required VoidCallback onClear,
    double? width,
  }) {
    final content = Stack(
      alignment: Alignment.centerRight,
      children: [
        child,
        if (clearable && hasValue)
          Positioned(
            right: 4,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const Key('inline_filter_clear_button'),
                borderRadius: BorderRadius.circular(12),
                onTap: onClear,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    if (width != null) {
      return SizedBox(width: width, child: content);
    }
    return content;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final config = _config;
    final border = OutlineInputBorder(
      borderSide: BorderSide(color: theme.dividerColor),
      borderRadius: BorderRadius.circular(8),
    );

    final displayLabel = config.label ?? widget.field.label;

    // Handle Date Type
    if (config.type == 'date' ||
        (config.type == null &&
            (widget.field.isDateTime || widget.field.type == 'date'))) {
      final mode = config.mode ?? 'date_range';
      final dateFormat = config.format ?? widget.field.dateTimeFormat;

      if (mode == 'date_range') {
        final hasValue = _selectedDateRange?.startDate != null;
        return _buildClearableDateWrapper(
          hasValue: hasValue,
          clearable: config.clearable,
          onClear: _clearDateRange,
          width: config.width,
          child: DropDownSmallDateRange(
            labelText: displayLabel,
            onChanged: _onDateRangeChanged,
            initialValue: _selectedDateRange,
          ),
        );
      } else if (mode == 'year_month') {
        return _buildClearableDateWrapper(
          hasValue: _selectedDate != null,
          clearable: config.clearable,
          onClear: () => _onDateChanged(null, dateFormat),
          width: config.width,
          child: DropDownSmallYearMonth(
            labelText: displayLabel,
            initialValue: _selectedDate,
            onChanged: (date) => _onDateChanged(date, dateFormat),
          ),
        );
      } else if (mode == 'year') {
        return _buildClearableDateWrapper(
          hasValue: _selectedDate != null,
          clearable: config.clearable,
          onClear: () => _onDateChanged(null, 'yyyy'),
          width: config.width,
          child: DropDownSmallYearPicker(
            labelText: displayLabel,
            initialValue: _selectedDate?.year,
            onChanged: (year) => _onDateChanged(DateTime(year), 'yyyy'),
          ),
        );
      } else {
        // Single date
        return _buildClearableDateWrapper(
          hasValue: _selectedDate != null,
          clearable: config.clearable,
          onClear: () => _onDateChanged(null, 'yyyy-MM-dd'),
          width: config.width,
          child: DropDownSmallDate(
            labelText: displayLabel,
            initialValue: _selectedDate,
            onChanged: (date) => _onDateChanged(date, 'yyyy-MM-dd'),
          ),
        );
      }
    }

    // Handle Dropdown Type
    final filterType = config.type;
    final hasInlineValueLabels = config.valueLabels != null;
    final isSelect = filterType == 'select' ||
        filterType == 'dropdown' ||
        (filterType == null &&
            (widget.field.type == 'select' ||
                config.optionsSource != null ||
                config.endpoint != null ||
                hasInlineValueLabels ||
                widget.field.hasValueLabels));

    if (isSelect) {
      final optionsSource = config.optionsSource ??
          (config.endpoint != null
              ? 'backend.${config.endpoint}'
              : (widget.field.optionsSource ??
                  (widget.field.effectiveDisplaySource != null
                      ? 'backend.${widget.field.effectiveDisplaySource!.effectivePath.replaceFirst('/', '')}({${widget.field.effectiveDisplaySource!.key}}:${widget.field.effectiveDisplaySource!.label})'
                      : null)));

      final selectField = widget.field.copyWith(
        type: 'select',
        optionsSource: optionsSource,
        valueLabels: config.valueLabels ?? widget.field.valueLabels,
      );

      final width = config.width ?? 240.0;

      return SizedBox(
        width: width,
        child: FDropDownSearchEntity(
          parentData: widget.parentData,
          entityField: selectField,
          label: displayLabel,
          isRequired: false,
          isSmall: true,
          showClearButton: config.clearable,
          itemAsString: (id, label) => '$label',
          initialValue: (widget.initialValue != null &&
                  widget.initialValue!.isNotEmpty)
              ? MapEntry(widget.initialValue, '')
              : null,
          onChanged: (entry) {
            widget.onChanged(entry?.key?.toString());
          },
        ),
      );
    }

    // Default Text Input
    return SizedBox(
      height: 40,
      width: config.width ?? 200,
      child: TextField(
        controller: _controller,
        onChanged: (val) {
          setState(() {});
          _onSearchChanged(val);
        },
        style: theme.textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: displayLabel,
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: theme.hintColor,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 0,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: theme.primaryColor),
          ),
          prefixIcon: Icon(
            widget.field.icon,
            size: 18,
            color: theme.hintColor,
          ),
          suffixIcon: (config.clearable && _controller.text.isNotEmpty)
              ? IconButton(
                  key: const Key('inline_filter_clear_button'),
                  icon: Icon(Icons.close, size: 16, color: theme.hintColor),
                  onPressed: _clearText,
                )
              : null,
          filled: true,
          fillColor: theme.cardColor,
        ),
      ),
    );
  }
}
