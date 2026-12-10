import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart';
import 'package:flx_nocode_flutter/flx_nocode_flutter.dart';

@UseCase(
  name: 'From JSON (Users)',
  type: MenuDataTableCustom,
  path: '[Data & Fields]',
)
Widget buildMenuDataTableCustomFromJsonUseCase(BuildContext context) {
  const jsonRaw = '''
{
    "id": "flx_users",
    "label": "User",
    "description": "System Users Management",
    "fields": [
        {
            "label": "ID",
            "reference": "id",
            "type": "number",
            "column_width": 3,
            "auto_generated": true
        },
        {
            "label": "Email",
            "reference": "email",
            "type": "text",
            "column_width": 10,
            "allow_create": true,
            "allow_update": true
        },
        {
            "label": "Name",
            "reference": "name",
            "type": "text",
            "required": true,
            "column_width": 10,
            "allow_create": true,
            "allow_update": true
        },
        {
            "label": "Phone",
            "reference": "phone",
            "type": "text",
            "column_width": 10,
            "allow_create": true,
            "allow_update": true
        }
    ],
    "actions": [
        {
            "id": "edit",
            "name": "Edit",
            "type": "open_page",
            "layout_form_id": "view",
            "icon": "edit",
            "is_multiple": false
        },
        {
            "id": "delete",
            "name": "Delete",
            "type": "http",
            "icon": "delete",
            "is_multiple": false,
            "confirm_title": "Confirm Delete",
            "confirm_message": "Are you sure you want to delete this user?"
        }
    ],
    "layout_table": {
        "id": 10,
        "name": 10,
        "email": 10,
        "phone": 10
    },
    "layout_list_tile": {
        "title": "name",
        "subtitle": "email",
        "trailing": "id"
    },
    "backend": {
        "read_all": {
            "method": "GET",
            "url": "/flx_users",
            "mock_enabled": true,
            "mock_data": {
                "total_data": 3,
                "data": [
                    {"id": 1, "name": "Antigravity AI", "email": "ai@google.com", "phone": "08123456789"},
                    {"id": 2, "name": "Suhal", "email": "suhal@dev.com", "phone": "081122334455"},
                    {"id": 3, "name": "Flutter Developer", "email": "flutter@dart.dev", "phone": "089988776655"}
                ]
            }
        }
    }
}
''';

  final entity = EntityCustom.fromJson(json.decode(jsonRaw));

  return MenuDataTableCustom.prepare(
    entity: entity,
    embedded: false,
    bypassPermission: true,
    parentData: [],
  );
}

@UseCase(
  name: 'Dynamic Endpoint & Conditional Filters (LBB)',
  type: MenuDataTableCustom,
  path: '[Data & Fields]',
)
Widget buildDynamicEndpointConditionalFiltersUseCase(BuildContext context) {
  const jsonRaw = '''
{
    "id": "lbb_process_numbers",
    "label": "LBB Process Numbers",
    "description": "Demonstrates dynamic read_all url_variants and conditional inline sub-filters",
    "fields": [
        {
            "label": "Period",
            "reference": "period",
            "type": "date",
            "date_time_format": "yyyy-MM",
            "column_width": 6
        },
        {
            "label": "Type",
            "reference": "process_type",
            "type": "select",
            "value_labels": {
                "PENGAJUAN": "Pengajuan",
                "REALISASI": "Realisasi",
                "PENYELESAIAN": "Penyelesaian"
            },
            "hide_in_table": true,
            "hide_in_form": true
        },
        {
            "label": "Settlement Type",
            "reference": "settlement_type",
            "type": "select",
            "value_labels": {
                "AREA_TO_HO": "Area To HO",
                "HO_TO_AREA": "HO To Area"
            },
            "hide_in_table": true,
            "hide_in_form": true
        },
        {
            "label": "Process Number",
            "reference": "process_number",
            "type": "text",
            "column_width": 10
        },
        {
            "label": "Endpoint Source",
            "reference": "endpoint_source",
            "type": "text",
            "column_width": 10
        },
        {
            "label": "Status",
            "reference": "status",
            "type": "text",
            "is_chip": true,
            "value_labels": {
                "OPEN": "Open",
                "APPROVED": "Approved",
                "SETTLED": "Settled"
            },
            "chip_colors": {
                "OPEN": "#F59E0B",
                "APPROVED": "#10B981",
                "SETTLED": "#3B82F6"
            },
            "column_width": 6
        }
    ],
    "layout_table": {
        "process_number": 8,
        "period": 5,
        "endpoint_source": 8,
        "status": 5
    },
    "filters": [
        {
            "reference": "period",
            "mode": "year_month",
            "always_include": true,
            "default": ""
        },
        {
            "reference": "process_type",
            "send_as_param": false,
            "default": "PENGAJUAN",
            "clearable": false
        },
        {
            "reference": "settlement_type",
            "send_as_param": false,
            "default": "AREA_TO_HO",
            "clearable": false,
            "visible_if": {
                "all": [
                    {
                        "field": "filters.process_type",
                        "op": "=",
                        "value": "PENYELESAIAN"
                    }
                ]
            }
        }
    ],
    "backend": {
        "read_all": {
            "method": "GET",
            "url": "{{backend_host}}/lbb_process_numbers",
            "mock_enabled": true,
            "mock_data": {
                "total_data": 2,
                "data": [
                    {
                        "process_number": "PGJ-2026-001",
                        "period": "2026-12",
                        "endpoint_source": "/lbb_process_numbers",
                        "status": "OPEN"
                    },
                    {
                        "process_number": "PGJ-2026-002",
                        "period": "2026-12",
                        "endpoint_source": "/lbb_process_numbers",
                        "status": "APPROVED"
                    }
                ]
            },
            "url_variants": [
                {
                    "when": {
                        "all": [
                            {
                                "field": "filters.process_type",
                                "op": "=",
                                "value": "REALISASI"
                            }
                        ]
                    },
                    "url": "{{backend_host}}/lbb_process_realizations",
                    "mock_data": {
                        "total_data": 1,
                        "data": [
                            {
                                "process_number": "RLS-2026-014",
                                "period": "2026-12",
                                "endpoint_source": "/lbb_process_realizations",
                                "status": "APPROVED"
                            }
                        ]
                    }
                },
                {
                    "when": {
                        "all": [
                            {
                                "field": "filters.process_type",
                                "op": "=",
                                "value": "PENYELESAIAN"
                            },
                            {
                                "field": "filters.settlement_type",
                                "op": "=",
                                "value": "HO_TO_AREA"
                            }
                        ]
                    },
                    "url": "{{backend_host}}/lbb_process_settlement_ho_to_areas",
                    "mock_data": {
                        "total_data": 1,
                        "data": [
                            {
                                "process_number": "STL-HO-2026-007",
                                "period": "2026-12",
                                "endpoint_source": "/lbb_process_settlement_ho_to_areas",
                                "status": "SETTLED"
                            }
                        ]
                    }
                },
                {
                    "when": {
                        "all": [
                            {
                                "field": "filters.process_type",
                                "op": "=",
                                "value": "PENYELESAIAN"
                            }
                        ]
                    },
                    "url": "{{backend_host}}/lbb_process_settlement_area_to_hos",
                    "mock_data": {
                        "total_data": 1,
                        "data": [
                            {
                                "process_number": "STL-AREA-2026-003",
                                "period": "2026-12",
                                "endpoint_source": "/lbb_process_settlement_area_to_hos",
                                "status": "SETTLED"
                            }
                        ]
                    }
                }
            ]
        }
    },
    "hide_row_actions": true,
    "freeze_first_column": false,
    "freeze_last_column": false,
    "freezed_column": false
}
''';

  final entity = EntityCustom.fromJson(json.decode(jsonRaw));

  return MenuDataTableCustom.prepare(
    entity: entity,
    embedded: false,
    bypassPermission: true,
    parentData: [],
  );
}
