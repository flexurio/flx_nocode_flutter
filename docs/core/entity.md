# Entity JSON Documentation

This document outlines the structure and fields of an entity's JSON configuration file. These files define the data models, backend interactions, and UI layouts for different modules within the application.

## Root Object

The root of the JSON file is a single object that contains all the properties for a single entity.

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | String | Yes | The unique identifier for the entity (e.g., "products", "customers"). |
| `label` | String | Yes | The human-readable name for the entity, used in UI elements like titles and labels. |
| `description` | String | Yes | A brief summary of the entity's purpose. |
| `fields` | Array<Object> | Yes | An array of objects defining the data schema for the entity. See the [Field Documentation](./field.md) for more details. |
| `backend` | Object | Yes | Defines the API endpoints for CRUD operations. See [Backend Object](#backend-object). |
| `layout_form` | Array<Object> | No | An array of objects that define the layout of the entity's creation and editing form. See the [Layout Form Documentation](../forms/layout_form.md) for details. |
| `layout_list_tile`| Object | No | Defines the layout for displaying a single entity instance in a list. See [Layout List Tile Object](#layout-list-tile-object). |
| `layout_table` | Object | No | A map defining the columns and their flex-based widths in a data table view. The key is the field reference, and the value is an integer flex factor. |
| `custome_layout`| Array<Object> | No | An array of custom table column layout presets that can be dynamically switched using checkboxes. Defaults to showing only root `layout_table` columns when all checkboxes are unchecked. |
| `views` | Array<Object> | No | A list of custom view configurations for displaying entity data in different ways. See [View Object](#view-object). |
| `exports` | Array<Object> | No | A list of configurations for exporting entity data. See [Export Object](#export-object). |
| `actions` | Array<Object> | No | A list of custom actions that can be performed on the entity. See [Action Object](#action-object). |
| `hide_row_actions`| Boolean | No | Whether to hide row action buttons (default `false`) on the data table. |
| `hide_filters` | Boolean | No | Whether to hide all filter UI controls (inline filter boxes, chips, and filter button) on the data table (default `false`). |
| `badges` | Array<String \| Object> | No | Opt-in list of field references or badge objects to display as top contextual badges (e.g. `["tahun", "bulan"]` or `["area", "customer"]`). Can also be configured on fields via `"is_badge": true`. When omitted or empty, no badges are displayed. |
| `pinned_columns` | Array<String> | No | List of field references to pin on the data table (e.g., `["subordinate_name", "description", "area_value"]`). Pinned columns stay fixed on the left during horizontal scrolling. |
| `freezed_column` | Boolean / String | No | Controls whether the first and last (actions) columns are frozen in the table. If `false`, no columns are frozen. If `true` (default), both first and last columns are frozen. String values `"first"` or `"last"` freeze only that specific column. |
| `freeze_first_column` | Boolean | No | Fine-grained override to freeze or unfreeze only the first column (`true`/`false`). |
| `freeze_last_column` | Boolean | No | Fine-grained override to freeze or unfreeze only the last column/actions (`true`/`false`). |
| `highlight_top_rows` | Object \| Integer | No | Configuration to highlight the top N rows in the data table with a distinct background color (e.g. `5` or `{"count": 5, "color": "#EFF6FF"}`). |
| `embedded_table` | Object \| String | No | Embeds a secondary entity table below summary cards in dialog/detail views (e.g. `{"entity": "target_entity_id", "title": "Section Title"}` or `"target_entity_id"`). Alias: `embedded_entity`. |

### Pinned Columns (`pinned_columns`)

The `pinned_columns` property allows pinning one or multiple columns on the data table so that they remain fixed on the left side while the user scrolls horizontally:

```json
{
  "id": "lbb_expense_transaction_details",
  "label": "Expense Transaction Detail",
  "description": "LBB marketing submission",
  "pinned_columns": [
    "subordinate_name",
    "description",
    "area_value"
  ],
  "layout_table": {
    "subordinate_name": 10,
    "description": 10,
    "area_value": 8,
    "nip": 4
  }
}
```

- Each field specified in `pinned_columns` (or with `"is_pinned": true` in field definition) is pinned to the left.
- When `layout_table` places pinned columns at the beginning, they align with the composite selection checkbox and stay permanently visible.

### Row Actions Visibility (`hide_row_actions`)

The `hide_row_actions` property controls whether the dynamic data table displays the "Actions" column (usually rendered as a column with three dots menu button containing operations like view, edit, delete, or custom actions).

- **`true`**: The actions column is hidden entirely, even if row-level actions are defined.
- **`false` (or omitted)**: The actions column is displayed on the right-hand side of the table if there is at least one active row-level action.

### Filters Visibility (`hide_filters`)

The `hide_filters` property controls whether filter UI controls are displayed above the data table:

- **`true`**: Hides inline filter input boxes (`_buildActionLeft`), active filter chips (`_buildFilterInformation`), and the header `Filter` button. This is especially useful for embedded sub-tables or popup dialogs where filters are fixed by contextual parameters passed through `initialFilters`.
- **`false` (or omitted)**: Filter controls are displayed normally based on `filters` configuration.

### Context Badges (`badges`)

The `badges` property is **opt-in**: it displays contextual information badges at the top of the entity view (above the table or card grid) only when `badges` (or `"is_badge": true` on fields) is explicitly configured. If `badges` is omitted or empty, no context badges are rendered.

Any parameter or field can be configured as a badge:

```json
{
  "id": "sales_target_monthly_trend_details",
  "label": "Sales Target Monthly Trend Details",
  "badges": [
    "tahun",
    "bulan"
  ]
}
```

Or with custom labels and icons per badge:

```json
{
  "badges": [
    "tahun",
    {
      "reference": "area",
      "label": "Wilayah",
      "icon": "location"
    }
  ]
}
```

Alternatively, fields can be marked individually in `fields`:

```json
{
  "label": "Year",
  "reference": "tahun",
  "type": "text",
  "is_badge": true,
  "icon": "calendar"
}
```

Supported icon names include: `calendar`, `user` / `person`, `business`, `location` / `area`, `product` / `box`, `category` / `type`, `money`, `flag` / `status`, `phone`, `email`, `document`, `info`. If omitted, the icon is automatically resolved from the field reference and type.

### Highlight Top Rows (`highlight_top_rows`)

The `highlight_top_rows` property visually distinguishes the top N rows in a data table with a highlight background color (useful for leaderboards, top rankings, or top performers):

```json
{
  "highlight_top_rows": {
    "count": 5,
    "color": "#EFF6FF"
  }
}
```

Or simply:
```json
{
  "highlight_top_rows": 5
}
```

- **`count`**: Number of top rows to highlight (e.g. 5).
- **`color`**: Hex color code for the highlight background (default: soft blue `#EFF6FF`).
- **`striped_color`**: Optional alternating striped color for odd-numbered highlighted rows.

### Embedded Table (`embedded_table`)

The `embedded_table` property embeds a secondary entity data table below the KPI cards or view:

```json
{
  "embedded_table": {
    "entity": "sales_target_monthly_trend_detail_asm_summaries",
    "title": "Performa Per Area Sales Manager (ASM)"
  }
}
```

Or simply:
```json
{
  "embedded_entity": "sales_target_monthly_trend_detail_asm_summaries"
}
```

The embedded table automatically inherits the parent view's `initialFilters` and contextual `parentData`.

---

## Nested Objects

### Field Object

Defines a single data field within the entity's schema. For a more detailed explanation, see the [Field Documentation](./field.md).

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `label` | String | Yes | Human-readable label to display in UI. |
| `reference` | String | Yes | Unique reference/key for the field. |
| `type` | String | Yes | The data type of the field. See [Supported Field Types](./field.md#supported-field-types) for a list of available types. |
| `column_width` | Number | No | Optional width of the column when rendered in tables/grids. |
| `auto_generated` | Boolean | No | Whether the field value is automatically generated. |
| `required` | Boolean | No | Whether the field value is required. Defaults to `false`. |
| `pattern` | String | No | Regex pattern for validating the field. |
| `pattern_error` | String | No | Error message shown if `pattern` does not match. |
| `options_source` | String | No | Source identifier for option-based fields. |
| `min_length` | Integer | No | Minimum text length for this field. |
| `max_length` | Integer | No | Maximum text length for this field. |
| `allow_create` | Boolean | No | Whether this field is allowed to be set on create. |
| `allow_update` | Boolean | No | Whether this field can be updated after creation. |
| `is_copyable` | Boolean | No | Whether the field value can be copied from UI. |
| `is_tooltip` | Boolean | No | Whether hovering over the cell shows a tooltip with the value. |
| `is_chip` | Boolean | No | Whether to render the field value as a colored status chip. |
| `chip_colors` | Object | No | Map of custom color overrides for chips (key is status name, value is hex color). |
| `options` | Object | No | Additional options for dropdown/lookup type fields. See [Field Options Object](#field-options-object). |

### Backend Object

Defines the API endpoints for the entity's Create, Read, Update, and Delete (CRUD) operations.

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `find` | Object | No | Endpoint for retrieving multiple entity instances. See [Endpoint Object](#endpoint-object). |
| `find_one` | Object | No | Endpoint for retrieving a single entity instance by its ID. See [Endpoint Object](#endpoint-object). |
| `create` | Object | No | Endpoint for creating a new entity instance. See [Endpoint Object](#endpoint-object). |
| `update` | Object | No | Endpoint for updating an existing entity instance. See [Endpoint Object](#endpoint-object). |
| `delete` | Object | No | Endpoint for deleting an entity instance. See [Endpoint Object](#endpoint-object). |
| `others` | Array<Object> | No | A list of other, non-standard endpoints. See [Endpoint Object](#endpoint-object). |

### Endpoint Object

Defines the properties of a single API endpoint.

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `url` | String | Yes | The URL template for the endpoint (e.g., `"{{backend_host}}/users"`). Supports `{{ ... }}` JS interpolation including `filters.*` and `parent.*`. |
| `method` | String | Yes | The HTTP method (e.g., `"GET"`, `"POST"`, `"PUT"`, `"DELETE"`). |
| `url_variants` | Array<Object> | No | Ordered list of conditional URL overrides (`{ "when": <Rule \| String>, "url": "..." }`) evaluated against the active request scope (`filters`, `parent`, `user`). The first matching variant overrides `url`; if none match, `url` is used as fallback. |
| `cached` | Boolean | No | Whether the response should be cached (default `false`). |
| `cache_duration` | String | No | Cache TTL string (e.g., `"30s"`, `"5m"`, `"1h"`). |
| `mock_enabled` | Boolean | No | Whether to use mock data instead of calling the actual API. Defaults to `false`. |
| `mock_data` | Object \| Array | No | The data to return when `mock_enabled` is true. |

### Layout Form Object

Defines the layout of the entity's creation and editing forms. For a more detailed explanation, see the [Layout Form Documentation](../forms/layout_form.md).

### Layout List Tile Object

Defines the fields to be displayed in a list item view of the entity.

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `title` | String | Yes | The field `reference` to use for the main title of the list item. |
| `subtitle` | String | Yes | The field `reference` to use for the subtitle. |
| `leading` | String | No | The field `reference` to use for a leading element (e.g., an avatar or icon). |
| `trailing`| String | No | The field `reference` to use for a trailing element (e.g., a status indicator). |

### Field Options Object

Defines the options for a dropdown or lookup field.

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `source` | String | Yes | The source of the data (e.g., an API endpoint or a Hive box name). |
| `label_field` | String | Yes | The field from the source data to use as the display label. |
| `value_field` | String | Yes | The field from the source data to use as the selected value. |

### Filter Object

Defines an inline filter configuration rendered on the data table action bar.

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `reference` | String | Yes | The field reference that this filter applies to. Best practice is to define the field in `fields[]` (use `"hide_in_table": true` and `"hide_in_form": true` for UI-only/routing filters). |
| `type` | String | No | Input type override for the filter (e.g. `"select"`, `"dropdown"`). When set to `"select"`, `options_source`, `value_labels`, or `options` is provided, renders a searchable dropdown filter. |
| `label` | String | No | Optional display label override for the filter input (defaults to the matching `fields[].label`). |
| `options_source` | String | No | Dynamic options source for dropdown filter. E.g. `backend.vw_search({key}:{value})?header_id.eq={{header_id}}`. Supports `{{field}}`, `{parent.field}`, `{field}`, and `{page[i].field}` placeholders. Options are automatically deduplicated and empty/null values are omitted. |
| `value_labels` | Object | No | Optional inline map of `value -> label` for dropdown filters (prefer defining `value_labels` on `fields[]` so labels are shared across table, detail, and exports). |
| `always_include` | Boolean | No | When `true`, the parameter is always included in backend requests (e.g. `field.eq=`) even when empty or reset. |
| `send_as_param` | Boolean | No | Whether this filter value is appended as an HTTP query parameter (default `true`). Set to `false` (or `exclude_from_query: true`) for UI-only / endpoint-routing filters. |
| `visible_if` | Object \| String | No | Condition controlling whether this filter is rendered (aliases: `rule`, `visibilityCondition`, `visible_when`). Accepts either a declarative `Rule` (`{"all": [{"field": "filters.type", "op": "=", "value": "A"}]}`) or a JS boolean expression (`"filters.type == 'A'"`). |
| `reset_when_hidden` | Boolean | No | When `true` (default), clears this filter's active value whenever `visible_if` evaluates to `false`, and restores its `default` when it becomes visible again. |
| `clearable` | Boolean | No | Whether dropdown clear (`×`) button is shown (default `true`). Set `false` for mode-switcher filters that must always have a selection. |
| `reset_page_on_change` | Boolean | No | Resets table pagination to page `1` when this filter changes (also triggered automatically whenever `url_variants` resolves to a different endpoint). |
| `mode` | String | No | Filter mode for date type. Options: `"date_range"`, `"year_month"`, `"year"`, `"date"`. |
| `default` | String | No | Default value of filter. Can be `""` for empty default, or `"now"` for date type. |
| `backend_key` | String | No | Overrides the query parameter key sent to backend. E.g. `visit_customers.period.eq`. |
| `width` | Number | No | Custom width of the filter input in pixels (defaults to `240.0`). |

> **Layout Separation**:
> - **Inline Filters (`filters`)**: Rendered directly on the left side of the table toolbar (`actionLeft`), adjacent to action buttons on the right.
> - **Views / Parent Context Filters (`views.filter`)**: Rendered as dismissible chips on a **dedicated top row** above the toolbar, preventing horizontal layout crowding and overflow.

#### Dynamic `read_all` Endpoint Switching & Conditional Sub-Filters

When a single data table needs to switch between multiple backend endpoints (or show dependent sub-filters based on another filter's selection), combine `backend.read_all.url_variants` (or `{{ filters.<ref> }}` in `url`) with `send_as_param: false` and `visible_if`:

```json
{
  "fields": [
    {
      "label": "Period",
      "reference": "period",
      "type": "date",
      "date_time_format": "yyyy-MM"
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
    }
  ],
  "backend": {
    "read_all": {
      "method": "GET",
      "url": "{{backend_host}}/lbb_process_numbers",
      "url_variants": [
        {
          "when": {
            "all": [{ "field": "filters.process_type", "op": "=", "value": "REALISASI" }]
          },
          "url": "{{backend_host}}/lbb_process_realizations"
        },
        {
          "when": {
            "all": [
              { "field": "filters.process_type", "op": "=", "value": "PENYELESAIAN" },
              { "field": "filters.settlement_type", "op": "=", "value": "HO_TO_AREA" }
            ]
          },
          "url": "{{backend_host}}/lbb_process_settlement_ho_to_areas"
        },
        {
          "when": {
            "all": [
              { "field": "filters.process_type", "op": "=", "value": "PENYELESAIAN" },
              { "field": "filters.settlement_type", "op": "=", "value": "AREA_TO_HO" }
            ]
          },
          "url": "{{backend_host}}/lbb_process_settlement_area_to_hos"
        }
      ]
    }
  },
  "filters": [
    { "reference": "period", "mode": "year_month", "always_include": true, "default": "" },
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
        "all": [{ "field": "filters.process_type", "op": "=", "value": "PENYELESAIAN" }]
      }
    }
  ]
}
```

- **Best Practice**: Define virtual/routing fields inside `fields[]` using `value_labels` so labels remain consistent across the engine and pass JSON schema validation.
- **Template Interpolation Alternative**: For simple path interpolation without `url_variants`, `backend.read_all.url` also receives `filters` in its JS scope (e.g., `"{{backend_host}}/reports/{{filters.report_type}}"`).
- **Auto-Reset Behavior**: Switching endpoints automatically resets pagination to page `1`, and hiding a conditional sub-filter automatically removes its inactive value (`reset_when_hidden: true`).

### View Object

Defines a custom view navigation action on a data table row to link to another entity page. Natively renders a back button and breadcrumb trails for navigation.

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | String | No | Unique identifier of the view configuration (optional, defaults to label). |
| `label` | String | Yes | Display label on the UI (e.g., in row action popup menus). |
| `entity` | String | Yes | The ID of the target entity JSON configuration to navigate to. |
| `filter` | Object | Yes | A mapping of target filter references (keys) to source field names (values) used as initial filters on target entity page. |
| `rule` | Object | No | Optional conditional rule layout defining when the view action is visible. |

#### Dynamic Cascading Filter Resolution

When navigating to a target entity, each entry `{"target_filter_reference": "source_field_name"}` in `filter` is resolved dynamically without hardcoding, using the following cascading lookup order:

1. **Current Row Data (`data`)**: Checks if `source_field_name` exists on the clicked row (`data[source_field_name]`).
2. **Active Page Filters (`activeFilters`)**: If not found on the row, checks if `source_field_name` is present in the active filters applied to the current page (e.g. filters carried over from earlier parent navigations).
3. **Ancestor Parent Data (`parentData.reversed`)**: If still not found, traverses upward through the ancestor navigation stack from nearest parent to root, extracting the first match (`parent[source_field_name]`).

This allows passing parameters seamlessly across multi-tiered navigation chains (e.g., `Header` ➔ `Detail` ➔ `Detail Sub` ➔ `Realization`) without requiring redundant HTTP GET queries on each level:

```json
// In parent entity (e.g. expense_transaction_details.json):
"views": [
  {
    "id": "view_subs",
    "label": "Expense Transaction Detail Sub",
    "entity": "expense_transaction_detail_subs",
    "filter": {
      "subordinate_nip": "subordinate_nip",
      "expense_transaction_header_id": "expense_transaction_header_id",
      "expense_transaction_detail_id": "id"
    }
  }
]

// In child entity (e.g. expense_transaction_detail_subs.json):
"views": [
  {
    "id": "view_realizations",
    "label": "Realization Details",
    "entity": "realization_details",
    "filter": {
      "transaction_detail_sub_id": "id",
      "expense_transaction_header_id": "expense_transaction_header_id",
      "expense_transaction_detail_id": "expense_transaction_detail_id"
    }
  }
]
```
In the example above, `expense_transaction_detail_id` will be resolved automatically from the parent context when opening `Realization Details`, even if the intermediate `Detail Sub` table API response does not include that column.

### Custom Layout Object

Defines a custom table layout configuration. Multiple custom layouts can be defined to allow users to dynamically switch visible table columns via a multi-select checkbox group. By default, all checkboxes are unchecked and only the base columns defined in the root `layout_table` configuration are displayed. When one or more checkboxes are checked, their respective layout columns are appended dynamically to the base columns. Unchecking a checkbox hides the columns belonging to that layout, returning to the combination of the remaining active checkboxes (or only the root columns if no checkboxes are checked).

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `label` | String | Yes | The display label of the layout option (rendered next to the checkbox). |
| `key` | String | Yes | Unique key for identifying the layout state. |
| `layout_table` | Object | Yes | A map of field references to column flex weights (e.g. `{"period": 5, "name": 8}`). |

### Export and Action Objects

These objects define custom behaviors. Their structure can vary. Please refer to the source code for `Export` for detailed implementation. For the `Action` object, see the [Action Documentation](../actions/actions.md).

---

## Example `entity.json`

```json
{
  "id": "products",
  "label": "Products",
  "description": "Manages the company's product catalog.",
  "fields": [
    {
      "reference": "product_name",
      "label": "Product Name",
      "type": "text",
      "required": true,
      "allow_update": true,
      "is_copyable": true
    },
    {
      "reference": "category_id",
      "label": "Category",
      "type": "select",
      "required": true,
      "options": {
        "source": "categories",
        "value_field": "id",
        "label_field": "category_name"
      }
    },
    {
      "reference": "price",
      "label": "Price",
      "type": "number",
      "required": true
    },
    {
      "reference": "in_stock",
      "label": "In Stock",
      "type": "boolean"
    }
  ],
  "backend": {
    "find": {
      "path": "/products",
      "method": "GET"
    },
    "create": {
      "path": "/products",
      "method": "POST"
    },
    "update": {
      "path": "/products/:id",
      "method": "PUT"
    },
    "delete": {
      "path": "/products/:id",
      "method": "DELETE"
    }
  },
  "layout_form": [
    {
      "widget": "Text",
      "reference": "product_name"
    },
    {
      "widget": "Dropdown",
      "reference": "category_id"
    },
    {
      "widget": "Text",
      "reference": "price"
    },
    {
      "widget": "CheckBox",
      "reference": "in_stock"
    }
  ],
  "layout_list_tile": {
    "title": "product_name",
    "subtitle": "price",
    "trailing": "in_stock"
  },
  "layout_table": {
    "product_name": 3,
    "category_id": 2,
    "price": 1
  },
  "views": [
    {
      "id": "view_product_transactions",
      "label": "Product Transactions",
      "entity": "product_transactions",
      "filter": {
        "product_id": "id"
      }
    }
  ]
}
```
