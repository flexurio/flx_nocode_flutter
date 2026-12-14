import 'package:flx_core_flutter/flx_core_flutter.dart' hide TColumn;
import 'package:flx_nocode_flutter/core/access/access_policy_evaluator.dart';
import 'package:flx_nocode_flutter/core/network/models/http_data.dart';
import 'package:flx_nocode_flutter/features/entity/models/rule.dart';
import 'package:flx_nocode_flutter/features/component/models/component.dart';
import 'package:flx_nocode_flutter/features/entity/models/action_signature.dart';
import 'package:hive/hive.dart';

enum ActionType {
  print('print', 'Print'),
  create('create', 'Create'),
  openPage('open_page', 'Open Page'),
  listJsonViewAsTable('list_json_view_as_table', 'List View as Table'),
  http('http', 'HTTP Request'),
  none('none', 'None'),
  showDialog('show_dialog', 'Show Dialog'),
  toast('toast', 'Toast Notification'),
  refresh('refresh', 'Refresh Data'),
  navigateHome('navigate_home', 'Navigate Home'),
  showErrorDialog('show_error_dialog', 'Show Error Dialog'),
  navigateBack('navigate_back', 'Navigate Back'),
  showConfirmationDialog(
      'show_confirmation_dialog', 'Show Confirmation Dialog'),
  showSuccessDialogWithData(
      'show_success_dialog_with_data', 'Show Success Dialog with Data'),
  setVariable('set_variable', 'Set Variable'),
  appendVariable('append_variable', 'Append Variable'),
  removeVariable('remove_variable', 'Remove Variable'),
  clearForm('clear_form', 'Clear Form'),
  export('export', 'Export'),
  displayPdf('display_pdf', 'Display PDF'),
  download('download', 'Download File'),
  workflow('workflow', 'Workflow');

  final String id;
  final String label;

  const ActionType(this.id, this.label);

  static ActionType fromId(String? id) {
    return ActionType.values.firstWhere(
      (e) => e.id == id,
      orElse: () => ActionType.none,
    );
  }
}

/// Represents a dynamic action definition that can be triggered
/// from the UI (e.g. button press). Each action may optionally
/// execute an HTTP request defined by [HttpData].
///
/// Example: approving, rejecting, printing, etc.
class ActionD extends HiveObject {
  /// Unique identifier of the action
  final String id;

  /// The type of the action
  final ActionType type;

  /// Display name shown on UI (e.g. button label)
  final String name;

  /// Optional HTTP configuration for network-based actions
  final HttpData? http;

  /// Defines what happens after success
  final List<String> onSuccess;

  /// Defines what happens on failure
  final List<String> onFailure;

  // for type listJsonViewAsTable
  final String? reference;

  // for type openPage
  final String? layoutFormId;

  // for type print
  final String? layoutPrintId;

  final String? icon;

  final int? iconCode;

  /// Optional conditional rule to decide when the action is available.
  final Rule? rule;

  final VisibilityHttpD? visibilityHttp;

  final bool isMultiple;
  final double? width;
  final String? widthPreset;

  /// Effective width spec (`width` pixel number or `widthPreset` token such as `'lg'`, `'xl'`, `'80%'`).
  Object? get effectiveWidth => width ?? widthPreset;
  final String? confirmTitle;
  final String? confirmMessage;
  final String? iconColor;
  final String? color;
  final String? variant;
  final int? order;
  final List<String> placements;
  final String? permission;

  /// Effective color token/hex (`color` with fallback to `iconColor`).
  String? get effectiveColor => color ?? iconColor;

  /// Whether this action is configured to appear in View Detail.
  bool get isDetailPlacement => placements.contains('detail');

  /// Whether this action is configured to appear in table rows.
  bool get isRowPlacement =>
      placements.isEmpty ? !isMultiple : placements.contains('row');
  final List<String> permissions;

  // for success dialog with data
  final String? successTitle;
  final String? successMessage;
  final String? copyLabel;
  final String? copyValue;

  /// The variable name to store the result of the action (e.g. HTTP response body).
  final String? targetVariable;

  /// A string template or JSON value for variable actions.
  final Object? value;

  /// Whether to validate the form before executing the action.
  final bool validate;
  final bool? showSubmitButton;

  /// The format for export action (excel, csv, pdf).
  final String? exportFormat;

  /// The column mappings for export action.
  final List<TColumn>? exportColumns;

  /// Optional filter fields shown in the PrintFilterDialog before print executes.
  final List<Component> filterFields;

  final bool canPrint;
  final bool canDownload;
  final bool popup;

  /// The workflow to execute for workflow action type.
  final Map<String, dynamic>? workflow;

  /// Optional action to execute after the success dialog is confirmed.
  /// E.g. navigating to a detail page with params.
  final Map<String, dynamic>? confirmAction;

  /// View type for dialogs or views (e.g. 'table', 'form', etc.)
  final String? viewType;

  /// Target entity identifier to render in dialog/page
  final String? targetEntityId;

  /// Optional title for the dialog/window
  final String? title;

  /// Optional filters list to apply to target entity view
  final List<dynamic>? filters;

  /// Optional params map to apply to target entity view
  final Map<String, dynamic>? params;

  /// Optional badges list to apply or override on target entity view
  final List<dynamic>? badges;

  /// Optional electronic signature requirements before executing the action.
  final ActionSignature? signature;

  ActionD({
    required this.isMultiple,
    required this.onSuccess,
    required this.onFailure,
    required this.id,
    this.http,
    this.reference,
    this.layoutFormId,
    this.layoutPrintId,
    this.icon,
    this.iconCode,
    this.rule,
    this.visibilityHttp,
    required this.type,
    required this.name,
    this.width,
    this.widthPreset,
    this.confirmTitle,
    this.confirmMessage,
    this.iconColor,
    this.color,
    this.variant,
    this.order,
    this.placements = const [],
    this.permission,
    this.permissions = const [],
    this.successTitle,
    this.successMessage,
    this.copyLabel,
    this.copyValue,
    this.targetVariable,
    this.value,
    this.validate = false,
    this.showSubmitButton,
    this.exportFormat,
    this.exportColumns,
    this.filterFields = const [],
    this.canPrint = true,
    this.canDownload = true,
    this.popup = false,
    this.workflow,
    this.confirmAction,
    this.viewType,
    this.targetEntityId,
    this.title,
    this.filters,
    this.params,
    this.badges,
    this.signature,
  }) {
    if (type == ActionType.openPage || type == ActionType.showDialog) {
      final isTableView = viewType == 'table' || (targetEntityId != null && targetEntityId!.isNotEmpty);
      if (!isTableView) {
        assert(layoutFormId != null && layoutFormId!.isNotEmpty,
            'Action "$id" of type "${type.id}" requires a non-empty layoutFormId.');
      }
    }
  }

  /// Creates a copy of this [ActionD] object with optional modifications.
  ActionD copyWith({
    String? id,
    ActionType? type,
    String? name,
    HttpData? http,
    List<String>? onSuccess,
    List<String>? onFailure,
    bool? isMultiple,
    String? reference,
    String? layoutFormId,
    String? layoutPrintId,
    String? icon,
    int? iconCode,
    Rule? rule,
    VisibilityHttpD? visibilityHttp,
    double? width,
    String? widthPreset,
    String? confirmTitle,
    String? confirmMessage,
    String? iconColor,
    String? color,
    String? variant,
    int? order,
    List<String>? placements,
    String? permission,
    List<String>? permissions,
    String? successTitle,
    String? successMessage,
    String? copyLabel,
    String? copyValue,
    String? targetVariable,
    Object? value,
    bool? validate,
    bool? showSubmitButton,
    String? exportFormat,
    List<TColumn>? exportColumns,
    List<Component>? filterFields,
    bool? canPrint,
    bool? canDownload,
    bool? popup,
    Map<String, dynamic>? workflow,
    Map<String, dynamic>? confirmAction,
    String? viewType,
    String? targetEntityId,
    String? title,
    List<dynamic>? filters,
    Map<String, dynamic>? params,
    List<dynamic>? badges,
    ActionSignature? signature,
  }) {
    return ActionD(
      signature: signature ?? this.signature,
      exportFormat: exportFormat ?? this.exportFormat,
      exportColumns: exportColumns ?? this.exportColumns,
      value: value ?? this.value,
      validate: validate ?? this.validate,
      showSubmitButton: showSubmitButton ?? this.showSubmitButton,
      width: width ?? this.width,
      widthPreset: widthPreset ?? this.widthPreset,
      isMultiple: isMultiple ?? this.isMultiple,
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      http: http ?? this.http,
      onSuccess: onSuccess ?? this.onSuccess,
      onFailure: onFailure ?? this.onFailure,
      reference: reference ?? this.reference,
      layoutFormId: layoutFormId ?? this.layoutFormId,
      layoutPrintId: layoutPrintId ?? this.layoutPrintId,
      icon: icon ?? this.icon,
      iconCode: iconCode ?? this.iconCode,
      rule: rule ?? this.rule,
      visibilityHttp: visibilityHttp ?? this.visibilityHttp,
      confirmTitle: confirmTitle ?? this.confirmTitle,
      confirmMessage: confirmMessage ?? this.confirmMessage,
      iconColor: iconColor ?? this.iconColor,
      color: color ?? this.color,
      variant: variant ?? this.variant,
      order: order ?? this.order,
      placements: placements ?? this.placements,
      permission: permission ?? this.permission,
      permissions: permissions ?? this.permissions,
      successTitle: successTitle ?? this.successTitle,
      successMessage: successMessage ?? this.successMessage,
      copyLabel: copyLabel ?? this.copyLabel,
      copyValue: copyValue ?? this.copyValue,
      targetVariable: targetVariable ?? this.targetVariable,
      filterFields: filterFields ?? this.filterFields,
      canPrint: canPrint ?? this.canPrint,
      canDownload: canDownload ?? this.canDownload,
      popup: popup ?? this.popup,
      workflow: workflow ?? this.workflow,
      confirmAction: confirmAction ?? this.confirmAction,
      viewType: viewType ?? this.viewType,
      targetEntityId: targetEntityId ?? this.targetEntityId,
      title: title ?? this.title,
      filters: filters ?? this.filters,
      params: params ?? this.params,
      badges: badges ?? this.badges,
    );
  }

  /// Factory constructor for parsing from a JSON map.
  factory ActionD.fromJson(Map<String, dynamic> json) {
    final type = ActionType.fromId(json['type']);
    final layoutFormId = json['layout_form_id'];
    final layoutPrintId = json['layout_print_id'];
    final viewType = json['view_type'] ?? json['type_view'];
    final targetEntityId = json['target_entity'] ??
        json['entity_id'] ??
        json['target_entity_id'];
    final isTableView = viewType == 'table' ||
        (targetEntityId != null && targetEntityId.toString().isNotEmpty);

    if (type == ActionType.openPage || type == ActionType.showDialog) {
      if (!isTableView &&
          (layoutFormId == null || layoutFormId.toString().isEmpty)) {
        throw FormatException(
            'Action "${json['id'] ?? 'unknown'}" (type: "${type.id}") requires "layout_form_id"');
      }
    }

    return ActionD(
      isMultiple: json['is_multiple'] ?? false,
      id: json['id'] ?? '',
      type: type,
      name: json['name'] ?? '',
      http: json['http'] != null ? HttpData.fromJson(json['http']) : null,
      onSuccess: json['on_success'] is List
          ? (json['on_success'] as List).cast<String>()
          : json['on_success'] is String
              ? [json['on_success'] as String]
              : const ['toast'],
      onFailure: json['on_failure'] is List
          ? (json['on_failure'] as List).cast<String>()
          : json['on_failure'] is String
              ? [json['on_failure'] as String]
              : const ['toast'],
      reference: json['reference'],
      layoutFormId: layoutFormId,
      layoutPrintId: layoutPrintId,
      icon: json['icon'],
      iconCode: json['icon_code'],
      rule: json['rule'] == null
          ? null
          : Rule.fromMap(
              Map<String, dynamic>.from(json['rule'] as Map),
            ),
      visibilityHttp: json['visibility_http'] == null
          ? null
          : VisibilityHttpD.fromJson(
              Map<String, dynamic>.from(json['visibility_http'] as Map),
            ),
      width: json['width'] is num ? (json['width'] as num).toDouble() : null,
      widthPreset: json['width'] is String ? json['width'] as String : null,
      confirmTitle: json['confirm_title'],
      confirmMessage: json['confirm_message'],
      iconColor: json['icon_color'],
      color: json['color']?.toString(),
      variant: json['variant']?.toString(),
      order: json['order'] is num ? (json['order'] as num).toInt() : null,
      placements: json['placements'] is List
          ? (json['placements'] as List).map((e) => e.toString()).toList()
          : const [],
      permission: json['permission'] is String ? json['permission'] as String : null,
      permissions: AccessPolicyEvaluator.parsePermissionList(
        json['permissions'] ?? json['permission'],
      ),
      successTitle: json['success_title'],
      successMessage: json['success_message'],
      copyLabel: json['copy_label'],
      copyValue: json['copy_value'],
      targetVariable: json['target_variable'],
      value: json['value'],
      validate: json['validate'] ?? false,
      showSubmitButton: json.containsKey('submit_button')
          ? (json['submit_button'] == true)
          : (json['show_submit_button'] ?? json['showSubmitButton']),
      exportFormat: json['export_format'],
      exportColumns: json['export_columns'] != null
          ? (json['export_columns'] as List)
              .map((e) => TColumn.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList()
          : null,
      filterFields: json['filter_fields'] != null
          ? (json['filter_fields'] as List)
              .map(
                  (e) => Component.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList()
          : const [],
      canPrint: json['print'] ?? true,
      canDownload: json['download'] ?? true,
      popup: json['popup'] == true || json['is_popup'] == true,
      workflow: json['workflow'] != null ? Map<String, dynamic>.from(json['workflow'] as Map) : null,
      confirmAction: json['confirm_action'] is Map
          ? Map<String, dynamic>.from(json['confirm_action'] as Map)
          : null,
      viewType: viewType?.toString(),
      targetEntityId: targetEntityId?.toString(),
      title: json['title']?.toString(),
      filters: json['filters'] is List ? (json['filters'] as List) : null,
      params: json['params'] is Map
          ? Map<String, dynamic>.from(json['params'] as Map)
          : null,
      badges: json['badges'] is List ? (json['badges'] as List) : null,
      signature: json.containsKey('signature')
          ? ActionSignature.fromJson(json['signature'])
          : null,
    );
  }

  /// Optional: serialize back to JSON (useful for persistence/exports).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.id,
      'name': name,
      if (popup) 'popup': true,
      'on_success': onSuccess,
      'on_failure': onFailure,
      'is_multiple': isMultiple,
      'reference': reference,
      'layout_form_id': layoutFormId,
      'layout_print_id': layoutPrintId,
      if (viewType != null) 'view_type': viewType,
      if (targetEntityId != null) 'target_entity': targetEntityId,
      if (title != null) 'title': title,
      if (filters != null) 'filters': filters,
      if (params != null) 'params': params,
      if (badges != null) 'badges': badges,
      if (signature != null) 'signature': signature!.toJson(),
      'icon': icon,
      'icon_code': iconCode,
      if (rule != null) 'rule': rule!.toMap(),
      if (visibilityHttp != null) 'visibility_http': visibilityHttp!.toJson(),
      if (http != null) 'http': http!.toJson(),
      'width': width ?? widthPreset,
      'confirm_title': confirmTitle,
      'confirm_message': confirmMessage,
      'icon_color': iconColor,
      if (color != null) 'color': color,
      if (variant != null) 'variant': variant,
      if (order != null) 'order': order,
      if (placements.isNotEmpty) 'placements': placements,
      'permission': permission,
      if (permissions.isNotEmpty) 'permissions': permissions,
      'success_title': successTitle,
      'success_message': successMessage,
      'copy_label': copyLabel,
      'copy_value': copyValue,
      'target_variable': targetVariable,
      'value': value,
      if (confirmAction != null) 'confirm_action': confirmAction,
      'validate': validate,
      'show_submit_button': showSubmitButton,
      'export_format': exportFormat,
      'export_columns': exportColumns
          ?.map((e) => {
                'header': e.header,
                'body': e.body,
                'width': e.width,
              })
          .toList(),
      'filter_fields': filterFields.map((e) => e.toMap()).toList(),
      'print': canPrint,
      'download': canDownload,
      if (workflow != null) 'workflow': workflow,
    };
  }

  DataAction get action {
    switch (type) {
      case ActionType.print:
        return DataAction.print;
      case ActionType.listJsonViewAsTable:
        return DataAction.view;
      case ActionType.create:
        return DataAction.create;
      case ActionType.openPage:
        return DataAction.add;
      case ActionType.showConfirmationDialog:
      case ActionType.http:
      case ActionType.workflow:
        return DataAction.confirm;
      case ActionType.export:
        return DataAction.export;
      case ActionType.displayPdf:
        return DataAction.view;
      case ActionType.download:
        return DataAction.confirm;
      default:
        return DataAction.none;
    }
  }

  /// Explicit capability/permission tokens declared on this action (without
  /// fabricating a legacy `<entityId>_<id>` token when omitted).
  List<String> get explicitPermissions {
    if (permissions.isNotEmpty) return permissions;
    if (permission != null && permission!.trim().isNotEmpty) {
      return AccessPolicyEvaluator.parsePermissionList(permission);
    }
    return const [];
  }

  String getPermission(String entityId) {
    if (permission != null && permission!.isNotEmpty) return permission!;
    if (permissions.isNotEmpty) return permissions.first;
    return '${entityId}_$id';
  }
}

extension ActionDListExtension on List<ActionD> {
  List<ActionD> get multipleRow =>
      where((element) => element.isMultiple).toList();

  List<ActionD> get singleRow =>
      where((element) => element.isRowPlacement && !element.isMultiple).toList();

  /// Returns actions configured for View Detail, optionally inheriting legacy
  /// single-row actions when [inheritRowActions] is true.
  List<ActionD> detailActions({bool inheritRowActions = false}) {
    final matched = where(
      (element) =>
          element.isDetailPlacement ||
          (inheritRowActions &&
              element.placements.isEmpty &&
              !element.isMultiple),
    ).toList();

    matched.sort((a, b) {
      if (a.order == null && b.order == null) return 0;
      if (a.order == null) return 1;
      if (b.order == null) return -1;
      return a.order!.compareTo(b.order!);
    });
    return matched;
  }
}

class VisibilityHttpD {
  final HttpData http;
  final Rule? rule;

  VisibilityHttpD({
    required this.http,
    this.rule,
  });

  factory VisibilityHttpD.fromJson(Map<String, dynamic> json) {
    return VisibilityHttpD(
      http: HttpData.fromJson(Map<String, dynamic>.from(json['http'] as Map)),
      rule: json['rule'] == null
          ? null
          : Rule.fromMap(Map<String, dynamic>.from(json['rule'] as Map)),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'http': http.toJson(),
      if (rule != null) 'rule': rule!.toMap(),
    };
  }
}

