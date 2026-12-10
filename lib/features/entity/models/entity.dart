import 'dart:convert';

import 'package:flx_nocode_flutter/core/utils/js/string_js_interpolation.dart';
import 'package:flx_nocode_flutter/features/entity/models/entity_badge_config.dart';
import 'package:flx_nocode_flutter/features/entity/models/entity_embedded_table.dart';
import 'package:flx_nocode_flutter/features/entity/models/highlight_top_rows.dart';
import 'package:flx_nocode_flutter/features/entity/models/pagination_option.dart';
import 'package:flx_nocode_flutter/src/app/model/filter.dart';
import 'package:flx_nocode_flutter/features/field/domain/extensions/entity_field_list_extensions.dart';
import 'package:flx_nocode_flutter/features/field/presentation/utils/entity_field_dummy_value.dart';
import 'package:flx_nocode_flutter/flx_nocode_flutter.dart';
import 'package:hive_ce/hive.dart';
import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/features/view/models/view.dart' as view;
import 'package:flx_core_flutter/flx_core_flutter.dart' as core;
import 'package:flutter/material.dart';
import 'package:flx_nocode_flutter/src/app/util/resource_loader.dart';

/// Represents a dynamically configured entity.
///
/// An [EntityCustom] object defines the structure, behavior, and layout
/// of a data model, typically loaded from a JSON configuration file. It includes
/// everything from data fields and backend endpoints to UI layouts for forms and lists.
class EntityCustom extends HiveObject {
  /// The unique identifier for the entity.
  final String id;

  /// The human-readable name of the entity, used for display purposes.
  final String label;

  /// A brief description of the entity's purpose.
  final String description;

  /// A list of [EntityField] objects that define the data schema of the entity.
  final List<EntityField> fields;

  /// A list of custom [view.DView] configurations for displaying entity data.
  final List<view.DView> views;

  /// A list of [Export] configurations for exporting entity data.
  final List<Export> exports;

  /// The [Backend] configuration, defining API endpoints for CRUD operations.
  final Backend backend;

  /// The layout definition for creating and editing forms.
  final List<LayoutForm> layoutForm;

  /// The layout definition for generating PDF printouts.
  final List<LayoutPrint> layoutPrint;

  /// The ID of the layout form to be displayed on the home view.
  /// If provided, this layout will be used instead of the default table view.
  final String? homeLayoutId;

  /// Options for pagination and default sorting.
  final PaginationOption paginationOption;

  /// The layout definition for displaying a single entity instance in a list.
  final LayoutListTile? layoutListTile;

  /// A list of custom [ActionD] definitions that can be performed on the entity.
  /// This typically includes list-level or row-level actions.
  final List<ActionD> actions;

  /// A list of custom [ActionD] definitions displayed on the home or dashboard view.
  final List<ActionD> actionsHome;

  /// The primary action for this entity, often used in floating action buttons or prominent UI locations.
  final ActionD? actionPrimary;

  /// Whether to bypass all permission checks for this entity.
  /// If true, the system will not check for specific user permissions before executing actions.
  final bool bypassAllPermissions;

  /// Whether to hide the row actions column in the data table.
  final bool hideRowActions;

  /// Whether to hide filters in the data table.
  final bool hideFilters;

  /// Whether to freeze the first column in the data table. Defaults to true.
  final bool freezeFirstColumn;

  /// Whether to freeze the last column (row actions) in the data table. Defaults to true.
  final bool freezeLastColumn;

  /// A list of field references to pin on the table.
  final List<String> pinnedColumns;

  /// A list of badge configurations to display at the top of the entity view.
  final List<EntityBadgeConfig> badges;

  /// A list of custom layout configurations for switching table columns dynamically.
  final List<CustomeLayout> customeLayout;

  /// Configuration for highlighting the top N rows in table view with a distinct color.
  final HighlightTopRows? highlightTopRows;

  /// Configuration for embedding a secondary table inside this entity's view/dialog.
  final EntityEmbeddedTable? embeddedTable;

  /// The ID of an entity to embed as a table inside this entity's view/dialog.
  final String? embeddedEntity;

  /// Whether to hide context badges at the top of the entity view.
  final bool hideBadges;

  /// A map defining the layout of columns in a data table view.
  /// The key is the field reference, and the value is typically a flex factor or column width.
  Map<String, int> layoutTable = {};

  /// The list of filters to be displayed on the home page.
  List<FilterOption> filters = [];

  /// Creates a new instance of [EntityCustom].
  EntityCustom({
    required this.actions,
    this.actionsHome = const [],
    this.actionPrimary,
    required this.id,
    required this.label,
    required this.description,
    required this.fields,
    required this.views,
    required this.backend,
    required this.paginationOption,
    required this.layoutForm,
    this.layoutPrint = const [],
    this.homeLayoutId,
    required this.layoutListTile,
    required this.layoutTable,
    required this.exports,
    this.filters = const [],
    this.bypassAllPermissions = false,
    this.hideRowActions = false,
    this.hideFilters = false,
    this.freezeFirstColumn = true,
    this.freezeLastColumn = true,
    this.pinnedColumns = const [],
    this.badges = const [],
    this.customeLayout = const [],
    this.highlightTopRows,
    this.embeddedTable,
    this.embeddedEntity,
    this.hideBadges = false,
  });

  /// The base path for entity assets (e.g., 'asset').
  static String assetBasePath = 'asset';

  /// The base directory path for entity files in the file system (e.g., '.').
  static String fileSystemBasePath = '.';

  /// Whether to prefer the file system over assets when loading entity configurations.
  static bool preferFileSystem = false;

  /// Creates an [EntityCustom] instance from a JSON map.
  ///
  /// This factory parses a [Map<String, dynamic>] (typically from a JSON file)
  /// and constructs an [EntityCustom] object, validating required keys and
  /// handling nested object parsing.
  factory EntityCustom.fromJson(Map<String, dynamic> json) {
    final parser = _EntityCustomJsonParser(json);
    final id = parser.parseId();

    try {
      return EntityCustom(
        id: id,
        label: parser.requireKey<String>('label'),
        description: parser.requireKey<String>('description'),
        fields: parser.parseListRequired<EntityField>(
          'fields',
          (raw, _) => EntityField.fromJson(raw),
        ),
        views: parser.parseListOptional<view.DView>(
          'views',
          (raw, _) => view.DView.fromJson(raw),
        ),
        layoutForm: parser.parseListOptional<LayoutForm>(
          'layout_form',
          (raw, _) => LayoutForm.fromMap(raw),
        ),
        homeLayoutId: parser.parseStringOptional('home_layout_id'),
        layoutPrint: parser.parseListOptional<LayoutPrint>(
          'layout_print',
          (raw, _) => LayoutPrint.fromMap(raw),
        ),
        backend: Backend.fromJson(
            parser.requireKey<Map<String, dynamic>>('backend')),
        exports: parser.parseListOptional<Export>(
          'exports',
          (raw, _) => Export.fromJson(raw),
        ),
        layoutListTile: parser.parseLayoutListTile(),
        layoutTable: parser.parseLayoutTable('layout_table'),
        actions: parser.parseListOptional<ActionD>(
          'actions',
          (raw, _) => ActionD.fromJson(raw),
        ),
        actionsHome: parser.parseListOptional<ActionD>(
          'actions_home',
          (raw, _) => ActionD.fromJson(raw),
        ),
        actionPrimary: parser.parseActionD('action_primary'),
        paginationOption: parser.parsePaginationOption(),
        filters: parser.parseFilters(),
        bypassAllPermissions: parser.parseBypassAllPermissions(),
        hideRowActions: parser.parseHideRowActions(),
        hideFilters: parser.parseHideFilters(),
        freezeFirstColumn: parser.parseFreezeFirstColumn(),
        freezeLastColumn: parser.parseFreezeLastColumn(),
        pinnedColumns: parser.parsePinnedColumns(),
        badges: parser.parseBadges(),
        customeLayout: parser.parseCustomeLayout(),
        highlightTopRows: parser.parseHighlightTopRows(),
        embeddedTable: parser.parseEmbeddedTable(),
        embeddedEntity: parser.parseEmbeddedEntity(),
        hideBadges: parser.parseHideBadges(),
      );
    } catch (e) {
      debugPrint("[EntityCustom] Entity: $id fromJson error: $e");
      rethrow;
    }
  }

  /// Creates an empty, uninitialized [EntityCustom] instance.
  ///
  /// Useful as a default value or for UI states where no entity is selected.
  EntityCustom.empty()
      : id = '',
        label = '',
        description = '',
        fields = [],
        views = [],
        backend = Backend(others: []),
        paginationOption = const PaginationOption(),
        layoutForm = [],
        layoutPrint = [],
        homeLayoutId = null,
        layoutListTile = null,
        actions = [],
        actionsHome = [],
        actionPrimary = null,
        layoutTable = {},
        exports = [],
        filters = [],
        bypassAllPermissions = false,
        hideRowActions = false,
        hideFilters = false,
        freezeFirstColumn = true,
        freezeLastColumn = true,
        pinnedColumns = const [],
        badges = const [],
        customeLayout = const [],
        highlightTopRows = null,
        embeddedTable = null,
        embeddedEntity = null,
        hideBadges = false;

  /// Returns all explicit badge configurations, including any fields flagged with `is_badge: true`.
  List<EntityBadgeConfig> get resolvedBadges {
    final list = <EntityBadgeConfig>[...badges];
    final existingRefs = list.map((b) => b.reference).toSet();
    for (final field in fields) {
      if ((field.isBadge == true) && !existingRefs.contains(field.reference)) {
        list.add(EntityBadgeConfig(
          reference: field.reference,
          label: field.label,
          icon: field.iconName,
        ));
        existingRefs.add(field.reference);
      }
    }
    return list;
  }

  /// Resolves the effective badges to render, falling back gracefully to context non-table fields if none configured.
  List<EntityBadgeConfig> getEffectiveBadges({
    List<Filter> filters = const [],
    List<Map<String, dynamic>> parentData = const [],
    List<Map<String, dynamic>>? rowData,
  }) {
    final explicit = resolvedBadges;
    if (explicit.isNotEmpty) return explicit;

    // Fallback: detect context filters/parentData for fields not in layoutTable
    final fallbackList = <EntityBadgeConfig>[];
    final routingFilterRefs = this
        .filters
        .where((opt) => !opt.sendAsParam)
        .map((opt) => opt.reference)
        .toSet();
    for (final field in fields) {
      final ref = field.reference;
      if (layoutTable.containsKey(ref) || routingFilterRefs.contains(ref)) {
        continue;
      }

      final hasFilter = filters.any(
        (f) => f.sendAsParam && f.reference == ref && f.value.isNotEmpty,
      );
      final hasParent = parentData.isNotEmpty &&
          parentData.last[ref] != null &&
          parentData.last[ref].toString().isNotEmpty;
      final hasUniformRow = rowData != null &&
          rowData.isNotEmpty &&
          rowData.first[ref] != null &&
          rowData.every(
              (r) => r[ref]?.toString() == rowData.first[ref]?.toString());

      if (hasFilter || hasParent || hasUniformRow) {
        fallbackList.add(EntityBadgeConfig(
          reference: ref,
          label: field.label,
          icon: field.iconName,
        ));
      }
    }
    return fallbackList;
  }

  /// Creates a copy of this [EntityCustom] instance with the given fields replaced.
  ///
  /// [clearActionPrimary] if set to true will force [actionPrimary] to be null.
  /// [clearLayoutListTile] if set to true will force [layoutListTile] to be null.
  EntityCustom copyWith({
    String? id,
    String? label,
    String? description,
    List<EntityField>? fields,
    List<view.DView>? views,
    Backend? backend,
    PaginationOption? paginationOption,
    List<LayoutForm>? layoutForm,
    List<LayoutPrint>? layoutPrint,
    String? homeLayoutId,
    LayoutListTile? layoutListTile,
    Map<String, int>? layoutTable,
    List<Export>? exports,
    List<ActionD>? actions,
    List<ActionD>? actionsHome,
    ActionD? actionPrimary,
    List<FilterOption>? filters,
    bool? bypassAllPermissions,
    bool? hideRowActions,
    bool? hideFilters,
    bool? freezeFirstColumn,
    bool? freezeLastColumn,
    List<String>? pinnedColumns,
    List<EntityBadgeConfig>? badges,
    List<CustomeLayout>? customeLayout,
    HighlightTopRows? highlightTopRows,
    EntityEmbeddedTable? embeddedTable,
    String? embeddedEntity,
    bool? hideBadges,
    bool clearActionPrimary = false,
    bool clearLayoutListTile = false,
  }) {
    return EntityCustom(
      id: id ?? this.id,
      actions: actions ?? this.actions,
      actionsHome: actionsHome ?? this.actionsHome,
      actionPrimary:
          clearActionPrimary ? null : (actionPrimary ?? this.actionPrimary),
      label: label ?? this.label,
      description: description ?? this.description,
      fields: fields ?? this.fields,
      backend: backend ?? this.backend,
      paginationOption: paginationOption ?? this.paginationOption,
      views: views ?? this.views,
      layoutForm: layoutForm ?? this.layoutForm,
      layoutPrint: layoutPrint ?? this.layoutPrint,
      homeLayoutId: homeLayoutId ?? this.homeLayoutId,
      layoutListTile:
          clearLayoutListTile ? null : (layoutListTile ?? this.layoutListTile),
      layoutTable: layoutTable ?? this.layoutTable,
      exports: exports ?? this.exports,
      filters: filters ?? this.filters,
      bypassAllPermissions: bypassAllPermissions ?? this.bypassAllPermissions,
      hideRowActions: hideRowActions ?? this.hideRowActions,
      hideFilters: hideFilters ?? this.hideFilters,
      freezeFirstColumn: freezeFirstColumn ?? this.freezeFirstColumn,
      freezeLastColumn: freezeLastColumn ?? this.freezeLastColumn,
      pinnedColumns: pinnedColumns ?? this.pinnedColumns,
      badges: badges ?? this.badges,
      customeLayout: customeLayout ?? this.customeLayout,
      highlightTopRows: highlightTopRows ?? this.highlightTopRows,
      embeddedTable: embeddedTable ?? this.embeddedTable,
      embeddedEntity: embeddedEntity ?? this.embeddedEntity,
      hideBadges: hideBadges ?? this.hideBadges,
    );
  }

  /// Helper to get a [LayoutForm] by its ID.
  LayoutForm? getLayoutForm(String? layoutFormId) {
    if (layoutFormId == null || layoutFormId.isEmpty) return null;
    try {
      return layoutForm.firstWhere((e) => e.id == layoutFormId);
    } catch (_) {
      return null;
    }
  }

  /// A static cache to store loaded entity configurations.
  static final Map<String, EntityCustom> _entityCache = {};

  /// Returns true if this entity has mock configuration enabled for any of its backend endpoints.
  bool get hasMock {
    return (backend.readAll?.mockEnabled == true &&
            backend.readAll?.url.isNotEmpty == true) ||
        (backend.read?.mockEnabled == true &&
            backend.read?.url.isNotEmpty == true) ||
        (backend.create?.mockEnabled == true &&
            backend.create?.url.isNotEmpty == true) ||
        (backend.update?.mockEnabled == true &&
            backend.update?.url.isNotEmpty == true) ||
        (backend.deleteX?.mockEnabled == true &&
            backend.deleteX?.url.isNotEmpty == true) ||
        backend.others.any((other) =>
            other.mockEnabled == true && other.url.isNotEmpty == true);
  }

  /// Generates a map of dummy data based on the entity's fields.
  ///
  /// This is useful for testing or populating forms with placeholder values.
  Map<String, dynamic> dummy() {
    final data = <String, dynamic>{};
    data['id'] = 1;
    for (var field in fields) {
      data[field.reference] = field.dummyValue();
    }
    return data;
  }

  /// Retrieves all available permissions for a given entity ID.
  ///
  /// [id] is the entity identifier.
  /// [useFileSystem] if true, attempts to load the entity from the local file system.
  /// [basePath] optionally overrides the default loading path.
  static Future<List<String>> getPermissions(
    String id, {
    bool useFileSystem = false,
    String? basePath,
  }) async {
    final entity = await getEntity(
      id,
      useFileSystem: useFileSystem,
      basePath: basePath,
    );
    return entity?.getAvailablePermissions() ?? [];
  }

  /// Loads and parses an entity definition from a JSON asset file.
  ///
  /// [id] corresponds to the filename (e.g., 'my_entity').
  /// [useFileSystem] if true, attempts to load the entity from the local file system.
  /// [basePath] optionally overrides the default loading path.
  /// Returns `null` if the asset cannot be found or parsed.
  /// Clears the in-memory entity cache, either for a specific [id] or entirely.
  static void clearCache([String? id]) {
    if (id != null) {
      _entityCache.remove(id);
    } else {
      _entityCache.clear();
    }
  }

  static Future<EntityCustom?> getEntity(
    String id, {
    bool useFileSystem = false,
    String? basePath,
    bool forceReload = false,
  }) async {
    // Check cache first
    if (!forceReload && _entityCache.containsKey(id) && !useFileSystem) {
      return _entityCache[id];
    }

    try {
      print('[EntityCustom] getEntity "$id"');
      final data = await loadFromAssetOrFile(
        relativePath: 'configuration/entity/$id.json',
        assetBasePath: assetBasePath,
        fileSystemBasePath: fileSystemBasePath,
        preferFileSystem: preferFileSystem,
        useFileSystem: useFileSystem,
        overrideBasePath: basePath,
      );
      final entity = EntityCustom.fromJson(json.decode(data));
      // Store in cache
      _entityCache[id] = entity;
      return entity;
    } on Exception {
      rethrow;
    } catch (e, stackTrace) {
      print('[EntityCustom] error :$e,\n$stackTrace');
      return null;
    }
  }

  /// Retrieves a specific [EntityField] by its [reference] name.
  ///
  /// Returns `null` if no field with the given reference is found.
  EntityField? getField(String reference) {
    final field = fields.where((e) => e.reference == reference);
    if (field.isEmpty) return null;
    return field.first;
  }

  /// Reorders the [layoutTable] map based on old and new indices.
  ///
  /// This is used for UI components that allow drag-and-drop reordering of table columns.
  void layoutTableReorder(oldIndex, newIndex) {
    layoutTable = reorderMap(layoutTable, oldIndex, newIndex);
  }

  /// Reorders the [filters] list based on old and new indices.
  void filterReorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    final item = filters.removeAt(oldIndex);
    filters.insert(newIndex, item);
  }

  /// Serializes this [EntityCustom] instance to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'description': description,
      'fields': fields.map((e) => e.toJson()).toList(),
      'views': views.map((e) => e.toJson()).toList(),
      'exports': exports.map((e) => e.toJson()).toList(),
      'backend': backend.toJson(),
      'pagination_option': paginationOption.toJson(),
      'layout_form': layoutForm.map((e) => e.toMap()).toList(),
      'layout_print': layoutPrint.map((e) => e.toMap()).toList(),
      'home_layout_id': homeLayoutId,
      'layout_list_tile': layoutListTile?.toJson(),
      'layout_table': layoutTable,
      'actions': actions.map((e) => e.toJson()).toList(),
      'actions_home': actionsHome.map((e) => e.toJson()).toList(),
      'action_primary': actionPrimary?.toJson(),
      'filters': filters.map((e) => e.toJson()).toList(),
      'bypass_all_permissions': bypassAllPermissions,
      'hide_row_actions': hideRowActions,
      'hide_filters': hideFilters,
      'freezed_column': freezeFirstColumn && freezeLastColumn,
      'freeze_first_column': freezeFirstColumn,
      'freeze_last_column': freezeLastColumn,
      'custome_layout': customeLayout.map((e) => e.toJson()).toList(),
    };
  }

  /// Converts this [EntityCustom] to a generic [core.Entity] for core UI components.
  core.Entity get coreEntity => core.Entity(
        titleX: label,
        iconPath: 'bill',
        subtitleX: description,
      );

  /// Whether the entity configuration allows creating new instances.
  bool get allowCreate => backend.create != null;

  /// Whether the entity configuration allows updating existing instances.
  bool get allowUpdate => backend.update != null;

  /// Whether the entity configuration allows deleting existing instances.
  bool get allowDelete => backend.deleteX != null;

  /// Whether the entity is a protected system entity that cannot be modified.
  bool get isProtected => ['flx_roles', 'flx_users'].contains(id);

  /// Retrieves all permission codes defined for the entity's actions.
  List<String> getAvailablePermissions() {
    final List<String> permissions = [];
    for (var action in actions) {
      permissions.add(action.getPermission(id));
    }
    for (var action in actionsHome) {
      permissions.add(action.getPermission(id));
    }
    return permissions.toSet().toList(); // Unique permissions
  }

  /// Builds a list of [ActionButtonItem] widgets for the entity's custom views.
  ///
  /// [context] is the build context.
  /// [data] is the entity instance data.
  /// [entity] is the current entity configuration.
  /// [embedded] indicates if the view is embedded within another component.
  /// [parentData] provides context from parent entities if applicable.
  List<ActionButtonItem> buttonViews(
    BuildContext context,
    Map<String, dynamic> data,
    EntityCustom entity,
    bool embedded,
    List<Map<String, dynamic>> parentData, {
    VoidCallback? onSuccess,
  }) {
    return views
        .where((e) => e.rule == null || e.rule!.evaluate(data))
        .map(
          (e) => e.button(
            context,
            data,
            parentData,
            entity,
            embedded,
            onSuccess: onSuccess,
          ),
        )
        .toList();
  }
}

class CustomeLayout {
  final String label;
  final String key;
  final Map<String, int> layoutTable;

  CustomeLayout({
    required this.label,
    required this.key,
    required this.layoutTable,
  });

  factory CustomeLayout.fromJson(Map<String, dynamic> json) {
    final layoutTableRaw = json['layout_table'] as Map<String, dynamic>? ?? {};
    final layoutTable =
        layoutTableRaw.map((k, v) => MapEntry(k, (v as num).toInt()));
    return CustomeLayout(
      label: json['label'] as String? ?? '',
      key: json['key'] as String? ?? '',
      layoutTable: layoutTable,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'key': key,
      'layout_table': layoutTable,
    };
  }
}

class FilterOption {
  final String reference;
  final Map<String, dynamic> config;

  FilterOption({required this.reference, this.config = const {}});

  /// Whether this filter is appended to backend HTTP query parameters.
  /// Defaults to `true`.
  bool get sendAsParam {
    if (config['send_as_param'] == false || config['send_as_param'] == 'false') {
      return false;
    }
    if (config['exclude_from_query'] == true ||
        config['exclude_from_query'] == 'true') {
      return false;
    }
    return true;
  }

  /// Whether this filter should always be included in requests even when empty.
  bool get alwaysInclude =>
      config['always_include'] == true || config['always_include'] == 'true';

  /// Whether dropdown clear button is enabled (`true` by default).
  bool get clearable =>
      config['clearable'] != false && config['clearable'] != 'false';

  /// Whether changing this filter resets pagination back to page 1.
  bool get resetPageOnChange =>
      config['reset_page_on_change'] == true ||
      config['reset_page_on_change'] == 'true';

  /// Whether hidden filter values are cleared when visibility evaluates to false.
  bool get resetWhenHidden =>
      config['reset_when_hidden'] != false &&
      config['reset_when_hidden'] != 'false';

  /// Optional backend parameter key override.
  String? get backendKey => config['backend_key']?.toString();

  /// Optional default filter value.
  String? get defaultValue => config['default']?.toString();

  /// Raw visibility configuration (`visible_if`, `rule`, `visibilityCondition`,
  /// `visibility_condition`, or `visible_when`).
  dynamic get visibilityRule =>
      config['visible_if'] ??
      config['rule'] ??
      config['visibilityCondition'] ??
      config['visibility_condition'] ??
      config['visible_when'];

  /// Evaluates whether this filter should be visible for the given [state].
  ///
  /// Supports both declarative [Rule] objects (`{"all": [...]}`) and JavaScript
  /// boolean expression strings (`"filters.type == 'A'"` or `"{{ ... }}"`).
  bool isVisible(Map<String, dynamic> state) {
    final raw = visibilityRule;
    if (raw == null) return true;
    if (raw is bool) return raw;
    if (raw is Map) {
      try {
        return Rule.fromMap(raw.cast<String, dynamic>()).evaluate(state);
      } catch (_) {
        return false;
      }
    }
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return true;
      return trimmed.evaluateVisibility(state);
    }
    return true;
  }

  /// Builds a synthetic [EntityField] when a virtual/routing filter is
  /// configured inline without a corresponding entry in `entity.fields`.
  EntityField? toSyntheticField() {
    final hasType = config['type'] != null;
    final hasOptions = config['options'] is List ||
        config['value_labels'] is Map ||
        config['options_source'] != null ||
        config['endpoint'] != null;
    if (!hasType && !hasOptions) return null;

    final valueLabels = _extractInlineValueLabels(config);
    return EntityField(
      label: config['label']?.toString() ?? reference,
      reference: reference,
      type: config['type']?.toString() ?? 'select',
      optionsSource: config['options_source']?.toString(),
      valueLabels: valueLabels,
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

  factory FilterOption.fromJson(dynamic json) {
    if (json is String) {
      return FilterOption(reference: json);
    } else if (json is Map<String, dynamic>) {
      final reference = json['reference'] ?? json['field'];
      if (reference == null) {
        throw const FormatException(
            "FilterOption must have a 'reference' or 'field' key.");
      }
      final config = Map<String, dynamic>.from(json);
      config.remove('reference');
      config.remove('field');
      return FilterOption(reference: reference, config: config);
    }
    throw FormatException("Invalid FilterOption format: $json");
  }

  Map<String, dynamic> toJson() {
    return {
      'reference': reference,
      ...config,
    };
  }
}

/// An extension on a list of [EntityCustom] objects to provide helper methods.
extension EntitiesExtenstion on List<EntityCustom> {
  /// Finds an [EntityCustom] in the list by its [id].
  ///
  /// Returns `null` if no matching entity is found.
  EntityCustom? findById(String id) {
    for (var entity in this) {
      if (entity.id == id) return entity;
    }
    return null;
  }

  /// Finds the index of a field within a specific entity in the list.
  ///
  /// Returns -1 if the entity or field is not found.
  int findIndexField(String entityId, String reference) {
    final entity = findById(entityId);
    if (entity != null) {
      return entity.fields.findIndex(reference);
    }
    return -1;
  }
}

/// A utility function to reorder a map's entries.
///
/// [map] is the map to reorder.
/// [oldIndex] is the current index of the entry to move.
/// [newIndex] is the target index for the entry.
///
/// Creates a new map with the entry at [oldIndex] moved to [newIndex].
Map<K, V> reorderMap<K, V>(
  Map<K, V> map,
  int oldIndex,
  int newIndex,
) {
  final entries = map.entries.toList();
  final entry = entries.removeAt(oldIndex);
  if (newIndex > oldIndex) {
    newIndex -= 1;
  }
  entries.insert(newIndex, entry);
  final data = Map<K, V>.fromEntries(entries);

  print('[EntityCustom] reorderMap, fields: ${data.keys}');
  return data;
}

/// A private helper class to handle robust JSON parsing for [EntityCustom].
///
/// This encapsulates the logic for type validation and nested object creation,
/// ensuring that malformed JSON results in descriptive [FormatException]s.
class _EntityCustomJsonParser {
  final Map<String, dynamic> json;

  _EntityCustomJsonParser(this.json);

  /// Validates that [key] exists and is of type [T].
  ///
  /// Throws a [FormatException] if the key is missing or the type is incorrect.
  T requireKey<T>(String key) {
    if (!json.containsKey(key) || json[key] == null) {
      throw FormatException("Missing key: '$key' (expected $T).");
    }
    final v = json[key];
    if (v is! T) {
      throw FormatException(
        "Invalid type for '$key': expected $T, got ${v.runtimeType}. Value: $v",
      );
    }
    return v;
  }

  /// Parses an optional String.
  String? parseStringOptional(String key) {
    if (!json.containsKey(key) || json[key] == null) return null;
    final v = json[key];
    if (v is! String) {
      throw FormatException(
        "Invalid type for '$key': expected String, got ${v.runtimeType}. Value: $v",
      );
    }
    return v;
  }

  /// Parses a required list of items using the provided [mapItem] function.
  ///
  /// [key] is the JSON key containing the list.
  /// [mapItem] is a callback to convert each list element to type [T].
  ///
  /// Throws a [FormatException] if the list is missing or if mapping fails.
  List<T> parseListRequired<T>(
    String key,
    T Function(dynamic raw, int index) mapItem,
  ) {
    final raw = requireKey<List<dynamic>>(key);
    return List.generate(raw.length, (i) {
      try {
        return mapItem(raw[i], i);
      } catch (e) {
        throw FormatException("Error on '$key'[$i]: $e");
      }
    });
  }

  /// Parses an optional list of items, returning an empty list if the key is missing.
  ///
  /// [key] is the JSON key containing the list.
  /// [mapItem] is a callback to convert each list element to type [T].
  ///
  /// Throws a [FormatException] if the key exists but is not a list, or if mapping fails.
  List<T> parseListOptional<T>(
    String key,
    T Function(dynamic raw, int index) mapItem,
  ) {
    if (!json.containsKey(key) || json[key] == null) return <T>[];
    final raw = json[key];
    if (raw is! List) {
      throw FormatException(
        "Invalid type for '$key': expected List, got ${raw.runtimeType}.",
      );
    }
    return List.generate(raw.length, (i) {
      try {
        return mapItem(raw[i], i);
      } catch (e) {
        // Silently handle errors for specific optional lists if needed,
        // but here we throw to be explicit about configuration errors.
        throw FormatException("Error on '$key'[$i]: $e");
      }
    });
  }

  /// Specialized parser for the layout table flex map.
  ///
  /// [key] is the JSON key (usually 'layout_table').
  /// Expects a map of field references to numerical values (flex).
  Map<String, int> parseLayoutTable(String key) {
    if (!json.containsKey(key) || json[key] == null) return <String, int>{};
    final raw = json[key];
    if (raw is! Map) {
      throw FormatException(
        "Invalid type for '$key': expected Map, got ${raw.runtimeType}.",
      );
    }
    return raw.map((k, v) {
      if (k is! String) {
        throw FormatException(
            "Invalid key in '$key': expected String, got ${k.runtimeType}");
      }
      final val = (v is num)
          ? v.toInt()
          : throw FormatException("Invalid value for '$key[$k]': expected num");
      return MapEntry(k, val);
    });
  }

  /// Parses the [filterConfig] map from JSON.
  Map<String, Map<String, dynamic>> parseFilterConfig(String key) {
    if (!json.containsKey(key) || json[key] == null)
      return <String, Map<String, dynamic>>{};
    final raw = json[key];
    if (raw is! Map) {
      throw FormatException(
        "Invalid type for '$key': expected Map, got ${raw.runtimeType}.",
      );
    }
    return raw.map((k, v) {
      if (k is! String) {
        throw FormatException(
            "Invalid key in '$key': expected String, got ${k.runtimeType}");
      }
      if (v is! Map) {
        throw FormatException(
            "Invalid value for '$key[$k]': expected Map, got ${v.runtimeType}");
      }
      return MapEntry(k, Map<String, dynamic>.from(v));
    });
  }

  /// Extracts and validates the entity ID from JSON.
  ///
  /// Throws [FormatException] if 'id' is missing or not a String.
  String parseId() {
    final v = json['id'];
    if (v is! String) {
      throw FormatException(
          "Missing or invalid 'id': expected String, got ${v.runtimeType}");
    }
    return v;
  }

  /// Parses the [LayoutListTile] configuration from JSON if present.
  ///
  /// Returns `null` if the key 'layout_list_tile' is missing.
  /// Throws [FormatException] if the value is not a Map.
  LayoutListTile? parseLayoutListTile() {
    if (!json.containsKey('layout_list_tile') ||
        json['layout_list_tile'] == null) {
      return null;
    }
    final raw = json['layout_list_tile'];
    if (raw is! Map<String, dynamic>) {
      throw FormatException(
          "Invalid type for 'layout_list_tile': expected Map");
    }
    return LayoutListTile.fromJson(raw);
  }

  /// Parses the [PaginationOption] from JSON or returns defaults.
  ///
  /// If 'pagination_option' is missing, returns [PaginationOption] with default values.
  /// Throws [FormatException] if the value is not a Map.
  PaginationOption parsePaginationOption() {
    if (!json.containsKey('pagination_option') ||
        json['pagination_option'] == null) {
      return const PaginationOption();
    }
    final raw = json['pagination_option'];
    if (raw is! Map<String, dynamic>) {
      throw FormatException(
          "Invalid type for 'pagination_option': expected Map");
    }
    return PaginationOption.fromJson(raw);
  }

  /// Parses the 'bypass_all_permissions' flag from JSON.
  ///
  /// Defaults to `true` if the key is missing (for backward compatibility or restrictive-by-default logic context).
  /// Note: [EntityCustom.fromJson] uses this to initialize the model.
  bool parseHideRowActions() {
    return json['hide_row_actions'] == true;
  }

  bool parseHideFilters() {
    return json['hide_filters'] == true;
  }

  bool parseBypassAllPermissions() {
    if (!json.containsKey('bypass_all_permissions')) return true;
    return json['bypass_all_permissions'] == true;
  }

  bool parseFreezeFirstColumn() {
    if (json.containsKey('freeze_first_column')) {
      return json['freeze_first_column'] == true;
    }
    if (json.containsKey('freezed_first_column')) {
      return json['freezed_first_column'] == true;
    }
    if (json.containsKey('freezed_column')) {
      final val = json['freezed_column'];
      if (val is bool) return val;
      if (val is String) {
        if (val == 'none' || val == 'false') return false;
        if (val == 'last' || val == 'last_only') return false;
      }
    }
    return true;
  }

  bool parseFreezeLastColumn() {
    if (json.containsKey('freeze_last_column')) {
      return json['freeze_last_column'] == true;
    }
    if (json.containsKey('freezed_last_column')) {
      return json['freezed_last_column'] == true;
    }
    if (json.containsKey('freezed_column')) {
      final val = json['freezed_column'];
      if (val is bool) return val;
      if (val is String) {
        if (val == 'none' || val == 'false') return false;
        if (val == 'first' || val == 'first_only') return false;
      }
    }
    return true;
  }

  List<String> parsePinnedColumns() {
    final raw =
        json['pinned_columns'] ?? json['pin_columns'] ?? json['freeze_columns'];
    if (raw == null) return const [];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const [];
  }

  List<EntityBadgeConfig> parseBadges() {
    final raw =
        json['badges'] ?? json['context_badges'] ?? json['header_badges'];
    if (raw == null) return const [];
    if (raw is List) {
      return raw.map((e) => EntityBadgeConfig.fromRaw(e)).toList();
    }
    return const [];
  }

  /// Parses a single [ActionD] from the JSON if present.
  ///
  /// [key] is the JSON key for the action.
  ActionD? parseActionD(String key) {
    if (!json.containsKey(key) || json[key] == null) return null;
    return ActionD.fromJson(json[key]);
  }

  List<FilterOption> parseFilters() {
    if (json.containsKey('filters')) {
      return parseListOptional<FilterOption>(
        'filters',
        (raw, _) => FilterOption.fromJson(raw),
      );
    }
    // Fallback to filter_option + filter_config
    final options = parseListOptional<String>(
      'filter_option',
      (raw, _) => raw as String,
    );
    final configMap = parseFilterConfig('filter_config');
    return options.map((ref) {
      return FilterOption(
        reference: ref,
        config: configMap[ref] ?? {},
      );
    }).toList();
  }

  List<CustomeLayout> parseCustomeLayout() {
    final raw = json['custome_layout'] ?? json['custom_layout'];
    if (raw == null) return <CustomeLayout>[];
    if (raw is! List) {
      throw const FormatException(
        "Invalid type for 'custome_layout': expected List.",
      );
    }
    return List.generate(raw.length, (i) {
      try {
        return CustomeLayout.fromJson(Map<String, dynamic>.from(raw[i]));
      } catch (e) {
        throw FormatException("Error on 'custome_layout'[$i]: $e");
      }
    });
  }

  HighlightTopRows? parseHighlightTopRows() {
    final raw = json['highlight_top_rows'] ??
        json['top_rows_highlight'] ??
        json['top_rows_color'];
    if (raw == null) return null;
    return HighlightTopRows.fromRaw(raw);
  }

  EntityEmbeddedTable? parseEmbeddedTable() {
    final raw = json['embedded_table'] ?? json['embedded_sub_table'];
    if (raw == null) return null;
    return EntityEmbeddedTable.fromRaw(raw);
  }

  String? parseEmbeddedEntity() {
    final raw =
        json['embedded_entity'] ?? json['child_entity'] ?? json['table_entity'];
    if (raw is String && raw.isNotEmpty) return raw;
    if (raw is Map) return raw['entity']?.toString();
    return null;
  }

  bool parseHideBadges() {
    return (json['hide_badges'] as bool?) ?? false;
  }
}
