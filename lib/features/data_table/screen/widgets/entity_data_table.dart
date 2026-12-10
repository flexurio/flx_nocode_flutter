import 'dart:async';

import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/features/data_table/screen/widgets/inline_filter.dart';
import 'package:flx_nocode_flutter/features/entity/models/entity_badge_config.dart';
import 'package:flx_nocode_flutter/features/field/domain/extensions/entity_field_extensions.dart';
import 'package:gap/gap.dart';
import 'package:flx_nocode_flutter/flx_nocode_flutter.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/action/action.dart';
import 'package:flx_nocode_flutter/src/app/model/entity_custom_query/entity_custom_query_bloc.dart';
import 'package:flx_nocode_flutter/src/app/model/filter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:screen_identifier/screen_identifier.dart';

import '../../../../src/app/view/widget/error.dart';
import 'menu_data_table_actions.dart';
import 'menu_data_table_custom_table_view.dart';

class MenuDataTableCustom extends StatefulWidget {
  const MenuDataTableCustom._({
    required this.entity,
    required this.embedded,
    required this.initialFilters,
    required this.bypassPermission,
    required this.parentData,
  });

  static Widget prepare({
    required bool embedded,
    required EntityCustom entity,
    required bool bypassPermission,
    required List<Map<String, dynamic>> parentData,
    List<Filter> initialFilters = const [],
  }) {
    return BlocProvider(
      create: (_) => EntityCustomQueryBloc(),
      child: MenuDataTableCustom._(
        parentData: parentData,
        bypassPermission: bypassPermission,
        entity: entity,
        embedded: embedded,
        initialFilters: initialFilters,
      ),
    );
  }

  static Widget fromId({
    required String entityId,
    required List<Map<String, dynamic>> parentData,
    List<Filter> initialFilters = const [],
    bool embedded = false,
    bool bypassPermission = false,
  }) {
    return FutureBuilder<EntityCustom?>(
      future: EntityCustom.getEntity(entityId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: NoCodeError('${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.done ||
            snapshot.hasData) {
          final entity = snapshot.data;
          if (entity == null) {
            return Center(
              child: NoCodeError('Entity not found! Id: $entityId'),
            );
          }
          return MenuDataTableCustom.prepare(
            entity: entity,
            parentData: parentData,
            initialFilters: initialFilters,
            embedded: embedded,
            bypassPermission: bypassPermission,
          );
        }
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: CircularProgressIndicator(),
          ),
        );
      },
    );
  }

  final EntityCustom entity;
  final bool embedded;
  final List<Filter> initialFilters;
  final bool bypassPermission;
  final List<Map<String, dynamic>> parentData;

  @override
  State<MenuDataTableCustom> createState() => _MenuDataTableCustomState();
}

class _MenuDataTableCustomState extends State<MenuDataTableCustom> {
  var _filters = <Filter>[];
  late final PageOptions<Map<String, dynamic>> _initialPageOptions;
  final _activeLayoutKeys = <String>{};

  @override
  void initState() {
    super.initState();
    for (final initial in widget.initialFilters) {
      final opt = _findFilterOption(initial.reference);
      _filters.add(
        opt != null ? initial.copyWith(sendAsParam: opt.sendAsParam) : initial,
      );
    }
    _reconcileConditionalFilters(isInitial: true);
    _initialPageOptions = PageOptions<Map<String, dynamic>>.empty(
      sortBy: widget.entity.paginationOption.sortBy,
      ascending: widget.entity.paginationOption.ascending,
    );
    _fetch(_initialPageOptions);
  }

  FilterOption? _findFilterOption(String reference) {
    for (final f in widget.entity.filters) {
      if (f.reference == reference) return f;
    }
    return null;
  }

  Map<String, dynamic> _buildFilterEvalScope() {
    final activeFiltersMap = <String, dynamic>{};
    for (final filterItem in _filters) {
      activeFiltersMap[filterItem.reference] = filterItem.value;
    }
    return <String, dynamic>{
      'filters': activeFiltersMap,
      if (widget.parentData.isNotEmpty) 'parent': widget.parentData.last,
      if (widget.parentData.isNotEmpty) 'parentData': widget.parentData,
    };
  }

  Set<String> _visibleFilterReferences() {
    final visible = <String>{};
    final scope = _buildFilterEvalScope();
    for (final f in widget.entity.filters) {
      if (f.isVisible(scope)) {
        visible.add(f.reference);
      }
    }
    return visible;
  }

  String _resolveFilterDefaultValue(FilterOption f) {
    final defaultValue = f.defaultValue;
    if (defaultValue == 'now') {
      final field = widget.entity.getField(f.reference);
      final format = field?.dateTimeFormat ?? 'yyyy-MM';
      return DateFormat(format).format(DateTime.now());
    }
    return defaultValue ?? '';
  }

  void _reconcileConditionalFilters({
    bool isInitial = false,
    Set<String> previouslyVisible = const {},
  }) {
    for (final f in widget.entity.filters) {
      final scope = _buildFilterEvalScope();
      final visible = f.isVisible(scope);
      if (!visible) {
        if (f.resetWhenHidden) {
          _filters.removeWhere((item) => item.reference == f.reference);
        }
        continue;
      }

      final justBecameVisible =
          !isInitial && !previouslyVisible.contains(f.reference);
      final alreadyPresent =
          _filters.any((item) => item.reference == f.reference);
      if (!alreadyPresent &&
          (isInitial || justBecameVisible) &&
          (f.defaultValue != null || f.alwaysInclude)) {
        _filters.add(
          Filter(
            reference: f.reference,
            value: _resolveFilterDefaultValue(f),
            backendKey: f.backendKey,
            sendAsParam: f.sendAsParam,
          ),
        );
      }
    }
  }

  void _fetch([
    PageOptions<Map<String, dynamic>>? pageOptions,
    bool resetPage = false,
  ]) {
    final readAll = widget.entity.backend.readAll;
    if (readAll == null) return;

    context.read<EntityCustomQueryBloc>().add(
          EntityCustomQueryEvent.fetch(
            cachedDurationSeconds: null,
            pageOptions: pageOptions,
            filters: _filters,
            method: readAll.method,
            url: readAll.url,
            urlVariants: readAll.urlVariants,
            mockEnabled: readAll.mockEnabled,
            mockData: readAll.mockData,
            parentData: widget.parentData,
            resetPage: resetPage,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EntityCustomQueryBloc, EntityCustomQueryState>(
      builder: (context, state) {
        final status = state.map(
          initial: (_) => Status.progress,
          loading: (_) => Status.progress,
          loaded: (_) => Status.loaded,
          error: (_) => Status.error,
        );

        final pageOptions = state.maybeWhen(
          loaded: (data) => data,
          loading: (data) => data,
          orElse: PageOptions<Map<String, dynamic>>.empty,
        );

        if (pageOptions.data.isNotEmpty && widget.entity.fields.isNotEmpty) {
          ReferenceLabelCache.instance.ensureLoadedForRows(
            pageOptions.data,
            widget.entity.fields,
          );
        }

        final activeLayoutTable =
            Map<String, int>.from(widget.entity.layoutTable);
        for (final layout in widget.entity.customeLayout) {
          if (_activeLayoutKeys.contains(layout.key)) {
            activeLayoutTable.addAll(layout.layoutTable);
          }
        }

        final activeEntity =
            widget.entity.copyWith(layoutTable: activeLayoutTable);

        final contextBadges = _buildContextBadges(
          Theme.of(context),
          activeEntity,
          pageOptions,
        );
        final filterInfoWidget =
            _buildFilterInformation(Theme.of(context).colorScheme.primary);

        return ScreenIdentifierBuilder(
          builder: (context, screenIdentifier) {
            final tableContent = screenIdentifier.conditions(
              md: MenuDataTableCustomTableView(
                entity: activeEntity,
                status: status,
                pageOptions: pageOptions,
                embedded: widget.embedded,
                parentData: widget.parentData,
                bypassPermission: widget.bypassPermission,
                filtersMap: _filters.toMap(),
                actionLeft: _buildActionLeft(),
                actionRightBuilder: (refresh) => _buildActionRight(
                  refresh,
                  pageOptions: pageOptions,
                  status: status,
                ),
                onChanged: _fetch,
                onRefresh: _fetch,
              ),
              sm: _buildListView(
                parentData: widget.parentData,
                status: status,
                pageOptions: pageOptions,
                activeEntity: activeEntity,
              ),
            );

            final hasFilterInfo = _hasFilterInformation;
            final hasBadges = contextBadges.isNotEmpty;

            if (!hasFilterInfo && !hasBadges) {
              return tableContent;
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasBadges)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: contextBadges,
                    ),
                  ),
                if (hasFilterInfo)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: filterInfoWidget,
                  ),
                tableContent,
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildListView({
    required Status status,
    required PageOptions<Map<String, dynamic>> pageOptions,
    required List<Map<String, dynamic>> parentData,
    required EntityCustom activeEntity,
  }) {
    return DataListView(
      actionLeft: _buildActionLeft(),
      actionRight: (refresh) => _buildActionRight(
        refresh,
        pageOptions: pageOptions,
        status: status,
      ),
      onChanged: _fetch,
      onRefresh: _fetch,
      status: status,
      pageOptions: pageOptions,
      builder: (data) {
        final layoutListTile = activeEntity.layoutListTile;
        if (layoutListTile == null) {
          return NoCodeError('layout_list_tile is null');
        }
        return layoutListTile.build(
          context: context,
          entity: activeEntity,
          data: data,
          onTap: () => _handleItemTap(data, parentData, activeEntity),
          parentData: parentData,
          onRefresh: (ctx) => _fetch(),
          filters: _filters.toMap(),
          bypassPermission: widget.bypassPermission,
        );
      },
    );
  }

  Future<void> _handleItemTap(
    Map<String, dynamic> data,
    List<Map<String, dynamic>> parentData,
    EntityCustom activeEntity,
  ) async {
    final actionPrimary = activeEntity.actionPrimary;

    if (actionPrimary != null) {
      await actionPrimary.executeAndRefreshOnClose(
        entity: activeEntity,
        context: context,
        data: data,
        parentData: parentData,
        onRefresh: () {
          if (mounted) _fetch();
        },
      );
      return;
    }

    await Navigator.push(
      context,
      EntityViewPage.route(
        parentData: parentData,
        embedded: true,
        entity: activeEntity,
        data: data,
        filters: _filters.toMap(),
      ),
    );
    _fetch();
  }

  Widget _buildLayoutSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: widget.entity.customeLayout.map((layout) {
          final isSelected = _activeLayoutKeys.contains(layout.key);
          return InkWell(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _activeLayoutKeys.remove(layout.key);
                } else {
                  _activeLayoutKeys.add(layout.key);
                }
              });
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  value: isSelected,
                  activeColor: Theme.of(context).colorScheme.primary,
                  onChanged: (value) {
                    setState(() {
                      if (isSelected) {
                        _activeLayoutKeys.remove(layout.key);
                      } else {
                        _activeLayoutKeys.add(layout.key);
                      }
                    });
                  },
                ),
                const Gap(4),
                Text(
                  layout.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  List<Widget> _buildActionLeft() {
    if (widget.entity.hideFilters == true) {
      if (widget.entity.customeLayout.isNotEmpty) {
        return [_buildLayoutSelector()];
      }
      return [];
    }

    final widgets = <Widget>[];
    final filterWidgets = <Widget>[];

    if (widget.entity.filters.isNotEmpty) {
      final evalScope = _buildFilterEvalScope();
      final activeFiltersMap =
          (evalScope['filters'] as Map<String, dynamic>?) ?? const {};
      final scopeList = <Map<String, dynamic>>[
        activeFiltersMap,
        ...widget.parentData,
      ];

      for (final f in widget.entity.filters) {
        if (!f.isVisible(evalScope)) continue;
        final fieldRef = f.reference;
        final field = widget.entity.getField(fieldRef) ?? f.toSyntheticField();
        if (field == null) continue;

        Filter? currentFilter;
        try {
          currentFilter = _filters.firstWhere((f) => f.reference == fieldRef);
        } catch (_) {}

        filterWidgets.add(
          InlineFilter(
            key: ValueKey('filter_$fieldRef'),
            field: field,
            config: f.config,
            parentData: scopeList,
            initialValue: currentFilter?.value,
            onChanged: (val) => _onInlineFilterChanged(
              fieldRef,
              val,
              filterOption: f,
            ),
          ),
        );
      }
    }

    if (widget.entity.customeLayout.isNotEmpty) {
      widgets.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (filterWidgets.isNotEmpty)
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: filterWidgets,
              ),
            if (filterWidgets.isNotEmpty) const SizedBox(height: 12),
            _buildLayoutSelector(),
          ],
        ),
      );
    } else {
      widgets.addAll(filterWidgets);
    }

    return widgets;
  }

  bool get _hasFilterInformation {
    if (widget.entity.hideFilters == true) return false;
    return _filters.any((filter) {
      if (widget.entity.filters.any((e) => e.reference == filter.reference)) {
        return false;
      }
      return filter.value.isNotEmpty;
    });
  }

  void _onInlineFilterChanged(
    String ref,
    String? val, {
    required FilterOption filterOption,
  }) {
    final readAll = widget.entity.backend.readAll;
    final prevScope = _buildFilterEvalScope();
    final prevUrl = readAll?.resolveUrl(prevScope);
    final previouslyVisible = _visibleFilterReferences();

    setState(() {
      _filters.removeWhere((f) => f.reference == ref);
      if (val != null && val.isNotEmpty) {
        _filters.add(
          Filter(
            reference: ref,
            value: val,
            backendKey: filterOption.backendKey,
            sendAsParam: filterOption.sendAsParam,
          ),
        );
      } else if (filterOption.alwaysInclude) {
        _filters.add(
          Filter(
            reference: ref,
            value: '',
            backendKey: filterOption.backendKey,
            sendAsParam: filterOption.sendAsParam,
          ),
        );
      }
      _reconcileConditionalFilters(previouslyVisible: previouslyVisible);
    });

    final nextScope = _buildFilterEvalScope();
    final nextUrl = readAll?.resolveUrl(nextScope);
    final endpointSwitched =
        prevUrl != nextUrl || (nextUrl != null && nextUrl.contains('filters.'));
    _fetch(null, filterOption.resetPageOnChange || endpointSwitched);
  }

  List<Widget> _buildActionRight(
    Widget refreshButton, {
    PageOptions<Map<String, dynamic>>? pageOptions,
    Status? status,
  }) {
    return [
      MenuDataTableActions(
        entity: widget.entity,
        parentData: widget.parentData,
        embedded: widget.embedded,
        bypassPermission: widget.bypassPermission,
        filters: _filters,
        refreshButton: refreshButton,
        pageOptions: pageOptions,
        status: status,
        onFilterChanged: (filters) {
          final previouslyVisible = _visibleFilterReferences();
          final preservedRoutingFilters =
              _filters.where((f) => !f.sendAsParam).toList();
          setState(() {
            _filters = [
              ...preservedRoutingFilters,
              ...filters.map((item) {
                final opt = _findFilterOption(item.reference);
                return opt != null
                    ? item.copyWith(
                        sendAsParam: opt.sendAsParam,
                        backendKey: item.backendKey ?? opt.backendKey,
                      )
                    : item;
              }),
            ];
            _reconcileConditionalFilters(previouslyVisible: previouslyVisible);
          });
          _fetch(null, true);
        },
        onRefresh: _fetch,
      ),
    ];
  }

  Widget _buildFilterInformation(Color primaryColor) {
    if (widget.entity.hideFilters == true) return const SizedBox.shrink();
    final activeFilters = _filters.where((filter) {
      if (widget.entity.filters.any((e) => e.reference == filter.reference)) {
        return false;
      }
      return filter.value.isNotEmpty;
    }).toList();

    if (activeFilters.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: activeFilters.map((filter) {
        final label = filter.getLabel(widget.entity);
        return Chip(
          side: BorderSide.none,
          backgroundColor: primaryColor,
          label: Text(
            '$label: ${filter.value}',
            style: const TextStyle(color: Colors.white),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          onDeleted: () {
            setState(() => _filters.remove(filter));
            _fetch();
          },
        );
      }).toList(),
    );
  }

  List<Widget> _buildContextBadges(
    ThemeData theme,
    EntityCustom activeEntity,
    PageOptions<Map<String, dynamic>> pageOptions,
  ) {
    if (activeEntity.hideBadges ||
        (widget.embedded && activeEntity.badges.isEmpty)) {
      return const [];
    }
    final badges = <Widget>[];
    final badgeConfigs = activeEntity.getEffectiveBadges(
      filters: _filters,
      parentData: widget.parentData,
      rowData: pageOptions.data,
    );

    for (final config in badgeConfigs) {
      final ref = config.reference;
      final field = activeEntity.getField(ref);

      String? val = config.value;
      if (val == null || val.isEmpty) {
        final matchingFilter =
            _filters.where((f) => f.reference == ref && f.value.isNotEmpty);
        if (matchingFilter.isNotEmpty) {
          val = matchingFilter.first.value;
        } else if (widget.parentData.isNotEmpty &&
            widget.parentData.last[ref] != null) {
          val = widget.parentData.last[ref]?.toString();
        } else if (pageOptions.data.isNotEmpty) {
          final firstVal = pageOptions.data.first[ref]?.toString();
          if (firstVal != null &&
              pageOptions.data.every((r) => r[ref]?.toString() == firstVal)) {
            val = firstVal;
          }
        }
      }

      if (val != null && val.isNotEmpty) {
        final label = config.label ?? field?.label ?? ref;
        final icon = resolveBadgeIcon(
          config.icon ?? field?.iconName,
          ref,
          field?.type,
        );

        badges.add(
          _buildContextBadgeItem(
            theme: theme,
            icon: icon,
            label: label,
            value: val,
          ),
        );
      }
    }

    return badges;
  }

  Widget _buildContextBadgeItem({
    required ThemeData theme,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06020617),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
