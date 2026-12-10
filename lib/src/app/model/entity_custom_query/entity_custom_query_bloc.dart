import 'package:flx_nocode_flutter/src/app/model/backend.dart';
import 'package:flx_nocode_flutter/src/app/model/filter.dart';
import 'package:flx_nocode_flutter/src/app/resource/entity_custom.dart';
import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/src/app/resource/user_repository.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:flx_nocode_flutter/core/utils/js/string_js_interpolation.dart';

import '../backend_other.dart';

part 'entity_custom_query_bloc.freezed.dart';

@freezed
abstract class EntityCustomQueryState with _$EntityCustomQueryState {
  const factory EntityCustomQueryState.initial() = _Initial;
  const factory EntityCustomQueryState.loading(
    PageOptions<Map<String, dynamic>> pageOptions,
  ) = _Loading;
  const factory EntityCustomQueryState.loaded(
    PageOptions<Map<String, dynamic>> pageOptions,
  ) = _Loaded;
  const factory EntityCustomQueryState.error(String error) = _Error;
}

@freezed
abstract class EntityCustomQueryEvent with _$EntityCustomQueryEvent {
  const factory EntityCustomQueryEvent.fetch({
    PageOptions<Map<String, dynamic>>? pageOptions,
    List<Filter>? filters,
    required String method,
    required String url,
    @Default([]) List<BackendUrlVariant> urlVariants,
    required int? cachedDurationSeconds,
    bool? mockEnabled,
    Object? mockData,
    @Default([]) List<Map<String, dynamic>> parentData,
    @Default(false) bool resetPage,
  }) = _Fetch;
  const factory EntityCustomQueryEvent.fetchById({
    required String id,
    required String method,
    required String url,
    bool? mockEnabled,
    Object? mockData,
    @Default([]) List<Map<String, dynamic>> parentData,
  }) = _FetchById;
}

class EntityCustomQueryBloc
    extends Bloc<EntityCustomQueryEvent, EntityCustomQueryState> {
  EntityCustomQueryBloc() : super(const _Initial()) {
    on<EntityCustomQueryEvent>(
      (event, emit) async {
        await event.when(
          fetchById: (id, method, url, mockEnabled, mockData, parentData) async {
            print(
                'EntityCustomQueryBloc.fetchById: id=$id, method=$method, url=$url');
            emit(_Loading(_pageOptions));
            try {
              final scope = <String, dynamic>{
                if (parentData.isNotEmpty) 'parent': parentData.last,
              };
              final interpolatedUrl = url.interpolateJavascript(scope);
              final finalUrl = urlWithValuesReplace(interpolatedUrl, {});
              final headers = <String, String>{};
              print(
                  'EntityCustomQueryBloc.fetchById: calling repository with path: $finalUrl, headers: $headers');
              final data = await EntityCustomRepository.instance.fetchById(
                accessToken: UserRepositoryAppNocode.instance.token,
                id: id,
                method: method,
                path: finalUrl,
                headers: headers,
                mockEnabled: mockEnabled ?? false,
                mockData: mockData,
              );
              print('EntityCustomQueryBloc.fetchById: success, data received');
              emit(_Loaded(_pageOptions.copyWith(data: [data])));
            } catch (error) {
              print('EntityCustomQueryBloc.fetchById: error=$error');
              emit(_Error(errorMessage(error)));
            }
          },
          fetch: (
            pageOptions,
            filter,
            method,
            url,
            urlVariants,
            cachedDurationSeconds,
            mockEnabled,
            mockData,
            parentData,
            resetPage,
          ) async {
            print(
                'EntityCustomQueryBloc.fetch: method=$method, url=$url, cachedDurationSeconds=$cachedDurationSeconds');
            emit(_Loading(_pageOptions));
            try {
              if (pageOptions != null) {
                _pageOptions = pageOptions;
              } else if (resetPage) {
                _pageOptions = _pageOptions.copyWith(page: 1);
              }

              final filterMap = <String, dynamic>{};
              final filtersScope = <String, dynamic>{};
              for (final f in filter ?? []) {
                filtersScope[f.reference] = f.value;
                if (!f.sendAsParam) continue;
                filterMap.addAll(f.getBackendParams());
              }

              final scope = <String, dynamic>{
                'filters': filtersScope,
                if (parentData.isNotEmpty) 'parent': parentData.last,
                if (parentData.isNotEmpty) 'parentData': parentData,
              };

              var targetUrl = url;
              Object? effectiveMockData = mockData;
              for (final variant in urlVariants) {
                if (variant.matches(scope)) {
                  targetUrl = variant.url;
                  if (variant.mockData != null) {
                    effectiveMockData = variant.mockData;
                  }
                  break;
                }
              }

              final interpolatedUrl = targetUrl.interpolateJavascript(scope);
              final finalUrl = urlWithValuesReplace(interpolatedUrl, {});
              print(
                  'EntityCustomQueryBloc.fetch: calling repository with path: $finalUrl, filterMap=$filterMap');

              _pageOptions = await EntityCustomRepository.instance.fetch(
                accessToken: UserRepositoryAppNocode.instance.token,
                pageOptions: _pageOptions,
                method: method,
                path: finalUrl,
                filterMap: filterMap,
                headers: null,
                cachedDurationSeconds: cachedDurationSeconds,
                mockEnabled: mockEnabled ?? false,
                mockData: effectiveMockData,
              );

              print(
                  'EntityCustomQueryBloc.fetch: success, data count=${_pageOptions.data.length}');
              emit(_Loaded(_pageOptions));
            } catch (error, st) {
              print('EntityCustomQueryBloc.fetch: error=$error\n$st');
              emit(_Error(errorMessage(error)));
            }
          },
        );
      },
    );
  }

  PageOptions<Map<String, dynamic>> _pageOptions = PageOptions.empty();
}
