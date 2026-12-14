# ComponentTable JSON Documentation

The `ComponentTable` is a powerful component designed to display dynamic data fetched from an API in a grid format. It supports custom column widths, deep data paths, and even nested components within table cells.

> **When to use `field_array` instead of `table`:**
> If you are building **editable child rows inside a form or `multi_forms` wizard** (with built-in Add/Delete row buttons, `min_rows`/`max_rows`/`unique_by` validation, per-cell `required` validation, and native JSON array output in `{{ form.<id> }}`), use [`field_array`](./field_array.md) instead of `table`. Keep using `table` for server-backed data grids (`http`), row actions, and legacy configs that rely on `JSON.parse(form.<table_id>)`.

## Component Properties

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | String | Yes | Unique identifier for the component. |
| `type` | String | Yes | Must be `"table"`. |
| `http` | Object | Yes | Configuration for fetching table data. See [HttpData Properties](#httpdata-properties). |
| `columns` | Array<Object> | Yes | List of column definitions. See [TColumn Properties](#tcolumn-properties). |
| `actions` | Array<Object> | No | List of actions available for each row. See [Action Properties](#action-properties). |
| `width` | Double | No | The total width of the table in pixels. |
| `reference_id` | String | No | Optional identifier used for referencing this table in other parts of the system. |
| `initial_value` | dynamic | No | Local data to load into the table. Supports JSON lists, JSON strings, or templates like `{{form.table_var}}`. Alias: `data`. |
| `reload_with_refresh` | Boolean | No | Default `false`. If `true`, table refresh resets temporary editable inputs on the page (used for sub-form add panels like LBB realization) and discards local data. Default `false` preserves all page inputs and filter fields (used for standard tables like Change Controls). |
| `show_refresh` | Boolean | No | Default `true`. Determines whether the "Refresh" button is displayed in the table header. Set to `false` to hide the refresh button (e.g. for review or summary tables). Also accepts `showRefresh` or `show_refresh_button`. |
| `refresh_gap_top` | Double | No | Default `12.0`. Top margin/spacing above the "Refresh" button in pixels. Alias: `refreshGapTop`. |
| `refresh_gap_bottom` | Double | No | Default `12.0`. Bottom margin/spacing below the "Refresh" button in pixels. Alias: `refreshGapBottom`. |
| `freeze_first_column` | Boolean | No | Default `false`. If `true`, freezes the first column on the left during horizontal scrolling. |
| `freeze_last_column` | Boolean | No | Default `false`. If `true`, freezes the last column (typically `Actions`) on the right during horizontal scrolling. |
| `freezed_column` | Boolean / String | No | Shorthand to freeze first/last columns (`true`, `false`, `"first"`, `"last"`). Overridden by `freeze_first_column` / `freeze_last_column`. |
| `visibilityCondition` | String | No | A logic expression to determine if the table should be visible. |
| `events` | Object | No | A map of event listeners (e.g., `onLoad`). |

---

## TColumn Properties

Each object in the `columns` array defines a single column.

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `header` | String | Yes | The label displayed in the table header. |
| `body` | String | Yes | The key or expression used to extract a value from each row. Supports dot notation (e.g., `user.name`) or simple templates. |
| `width` | Double | No | The width of this specific column in pixels. |
| `component` | Object | No | A nested component to be rendered inside every cell of this column. Can be any component type, including `conditional` for dynamic logic. |


---

## HttpData Properties

Defines how the table fetches its data.

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `method` | String | `"GET"` | HTTP method (`GET`, `POST`, `PUT`, etc.). |
| `url` | String | - | API endpoint URL. Supports variable interpolation using `${var}`. |
| `headers` | Object | `{}` | HTTP headers to include in the request. |
| `body` | Object | `{}` | Request body (for `POST`/`PUT`) or query parameters (for `GET`). |
| `use_form_data`| Boolean | `false` | Whether to send the body as `multipart/form-data`. |
| `mock_enabled` | Boolean | `false` | If true, uses `mock_data` instead of making a real request. |
| `mock_data` | Object | - | The data returned when `mock_enabled` is true. |

---

## Action Properties

Row actions define structured operations that can be performed on each row (e.g., Edit, Delete, View).

| Key | Type | Description |
| --- | --- | --- |
| `id` | String | Unique identifier for the action. |
| `type` | String | Type of action (`http`, `open_page`, `show_dialog`, etc.). |
| `name` | String | Display label for the action. |
| `icon` | String | Name of the icon to display. |
| `permission` | String | Optional. Specific permission string. If not provided, it defaults to `{table_id}_{action_id}` (e.g., `customer_table_edit`). |
| `http` | Object | Config for network requests (for `type: "http"`). |
| `layout_form_id` | String | ID of the form to open (for `type: "open_page"` or `"show_dialog"`). |
| `on_success` | String | What to do on success (`toast`, `refresh`). |

---

## Row Actions vs. Custom Cell Components

There are two ways to add interaction to a table row:

### 1. Structured Row Actions (`actions` array)
Recommended for standard operations like "Edit" or "Delete". These are typically rendered in a dedicated "Actions" column at the end of the row and support built-in permission checks.

### 2. Custom Cell Components (`component` in `TColumn`)
Recommended for inline interactions (like a status toggle or a navigation link on a specific field). These give you full control over the UI of a specific cell.

When a `component` is defined in a `TColumn`:
1. The table renders that component for every row in that column.
2. The component's context is automatically injected with the current row's data.
3. Use `${body}` or standard interpolation to access row fields within the nested component.

### Example: Table with a "Delete" Button in a column

```json
{
  "header": "Action",
  "body": "id",
  "component": {
    "id": "btn_delete",
    "type": "icon_button",
    "icon": "delete",
    "onClick": {
      "type": "http",
      "method": "DELETE",
      "url": "https://api.example.com/items/${id}"
    }
  }
}
```

---

## Full Example

Below is a complete JSON configuration for a customer table with a nested "View Detail" button.

```json
{
  "id": "customer_list",
  "type": "table",
  "width": 1200,
  "http": {
    "method": "GET",
    "url": "https://api.example.com/customers",
    "headers": {
      "Authorization": "Bearer ${user_token}"
    }
  },
  "columns": [
    {
      "header": "ID",
      "body": "id",
      "width": 80
    },
    {
      "header": "Customer Name",
      "body": "full_name",
      "width": 250
    },
    {
      "header": "Email",
      "body": "contact.email",
      "width": 300
    },
    {
      "header": "Status",
      "body": "status",
      "width": 150
    }
  ],
  "actions": [
    {
      "id": "edit",
      "type": "open_page",
      "name": "Edit Customer",
      "icon": "edit",
      "layout_form_id": "customer_editor_form",
      "permission": "customer_edit_permission"
    },
    {
      "id": "delete",
      "type": "http",
      "name": "Delete",
      "icon": "delete",
      "permission": "customer_delete_permission",
      "http": {
        "method": "DELETE",
        "url": "https://api.example.com/customers/${id}"
      },
      "on_success": "refresh"
    }
  ]
}
```

- **Data Loading**: The table executes the `http` request on initialization (or when dependencies change). 
- **Data Parsing**: The component is flexible with response formats:
    - If the response is a **List**, it uses it directly.
    - If the response is a **Map**, it looks for a `"data"` key containing a list.
    - If neither, it wraps the response object in a single-row list.
- **Path Resolution**: The `body` field supports deep resolution (dot notation). If a row is `{"user": {"name": "John"}}`, setting `body: "user.name"` will correctly display "John".
- **Dynamic Updates**: If the `http.url` contains variables that change (e.g., a search query), the table will automatically re-fetch data.

## Advanced Usage

### Context Variables

When rendering cells or executing actions, you can pass special flags in the `data` context provided to `toWidget(data)`:

| Key | Description |
| --- | --- |
| `bypassPermission` | If set to `true`, all row actions will be visible and clickable regardless of user permissions. Primarily used for Widgetbook or development demos. |
| `parentData` | A list of objects from the parent context, accessible by actions for complex workflows. |
| `onRowChanged` | (Internal) Callback used by nested components to notify the table of row changes. |

### Local State & Deletion Preservation (`reference_id`)

When `reference_id` is configured on a `ComponentTable`:
1. The table binds to that variable in the form context (e.g. `form.my_table_list`).
2. When the table initially loads without an existing local state, it fetches data from its configured `http` endpoint and populates the reactive `rows` and `reference_id` variable.
3. Mutations performed via `append_variable` or `remove_variable` update this local state directly.
4. **Empty State & Deletion Retention**: If the user deletes all rows (including when the table has only 1 row left), the table variable becomes an empty list `[]`. The `ComponentTableController` preserves this empty state and **will not** fall back to or re-fetch data from `http`. This ensures delete operations (e.g. submitting a form with an empty table to trigger backend DELETE workflows) execute reliably without having previously deleted records re-appear.

### Table Refresh Behavior (`Refresh Button`)

Tables rendered with an `http` endpoint feature a built-in **Refresh** button at the top-right toolbar:
1. **Endpoint Re-fetch (`isRefresh: true`)**: Clicking **Refresh** explicitly bypasses the local `reference_id` cache and re-queries the backend `http` endpoint, restoring pure server-side records.
2. **Safe Form Input Reset**: On refresh, any unsubmitted new row entries or active addition forms are cleanly reset:
   - **Entry Collapse**: The `is_adding` flag is automatically reset to `'false'`, closing any active addition panels.
   - **Protection of Record Data**: Components whose values originated from the page's initial record (`initialDataInput`, such as record IDs, header IDs, and user NIPs) are strictly preserved and never overwritten.
   - **Protection of Disabled & Context Fields**: Disabled inputs (`enabled: false`) and hidden context variables (`visibilityCondition: "false"`) are ignored during reset.
   - **Template Interpolation**: If any user input defines dynamic template expressions in its `initialValue` (e.g. `{{ ... }}`), the value is interpolated against `contextData` before assignment, ensuring raw template strings never leak into text editing controllers.
3. **Custom Spacing (`refresh_gap_top` & `refresh_gap_bottom`)**:
   - The "Refresh" button header toolbar is padded by default with `12.0` pixels top and `12.0` pixels bottom.
   - You can customize this spacing by setting `refresh_gap_top` (or `refreshGapTop`) and `refresh_gap_bottom` (or `refreshGapBottom`) on the table configuration.
   - When `show_refresh: false`, the button and padding are completely excluded from the widget tree, leaving no unwanted vertical gap.

## Reactive Row Updates

Tables support inline updates when using nested components (like `dropdown` or `text_field`) inside a column. This allows the table to act as a dynamic data entry tool.

### How it works

1. The table passes an `onRowChanged` callback to all components rendered within its cells.
2. When a component (e.g., a Dropdown or Text Field) triggers an update, it calls this callback.
3. The `ComponentTableController` updates its reactive `rows` list.
4. The table then serializes its entire state (all rows) into a JSON string.
5. This JSON string is pushed to the parent form's `TextEditingController` matching the table's `id` or `reference_id`.

### Inline Cell Editing with `text_field`

When a `text_field` is specified as a column's `component`, it automatically renders in compact table mode (`FTextFieldSmall`).

#### Key Capabilities
- **Dynamic Initial Value Evaluation**:
  If the row cell value is empty or `null`, the text field evaluates its `initialValue` against the row's context (`row`, `data`). It supports JS expressions and interpolations (e.g., `{{ row.confirmation_realization_value || row.realization_value || '' }}`).
- **Automatic Row Map Population**:
  When an `initialValue` expression resolves to a non-empty string, it immediately sets `row[columnBody] = evaluatedValue`, guaranteeing that the value is present in form submissions and batch updates even before the user types in the cell.
- **Value Preservation**:
  If the row cell already has data (such as from an existing record retrieved from the backend API), the existing value is strictly preserved and not overwritten.
- **Instant Synchronization**:
  As the user edits the input, changes immediately trigger `onRowChanged`, updating the reactive table model and syncing changes to the form state.

#### Configuration Example: Inline Realization Confirmation & Remark

```json
{
  "id": "actual_realization_table",
  "type": "table",
  "reference_id": "actual_realization_table",
  "refresh_gap_top": 16.0,
  "refresh_gap_bottom": 16.0,
  "columns": [
    {
      "header": "Item ID",
      "body": "id",
      "width": 100
    },
    {
      "header": "Realization Value",
      "body": "realization_value",
      "width": 180
    },
    {
      "header": "Confirmation Realization Value",
      "body": "confirmation_realization_value",
      "width": 250,
      "component": {
        "id": "confirmation_realization_value",
        "type": "text_field",
        "label": "Confirmation Realization Value",
        "initialValue": "{{ row.confirmation_realization_value || row.realization_value || '' }}"
      }
    },
    {
      "header": "Confirmation Realization Remark",
      "body": "confirmation_realization_remark",
      "width": 300,
      "component": {
        "id": "confirmation_realization_remark",
        "type": "text_field",
        "label": "Confirmation Realization Remark",
        "initialValue": "{{ row.confirmation_realization_remark || '' }}"
      }
    }
  ]
}
```

### Configuration Example

To enable row updates for a dropdown in a table, use the `update_row` action type in the component's `on_change` (or `onChangeActions`):

```json
{
  "header": "DIC",
  "body": "department_id",
  "component": {
    "id": "dic_dropdown",
    "type": "dropdown",
    "on_change": {
      "type": "update_row",
      "reference": "department_id"
    },
    "httpData": { ... }
  }
}
```

- **`type: "update_row"`**: Tells the component to notify its parent table.
- **`reference`**: (Optional) Specifies which key in the row object should be updated with the component's new value. If omitted, the component's `id` is used.
- **`mappings`**: (Optional) A map of field names to values (supports JS interpolation). Use this to update multiple fields at once (e.g., updating both an ID and a Name from a dropdown selection).

### Example with Mappings

```json
"on_change": {
  "type": "update_row",
  "target_id": "detail_table",
  "mappings": {
    "department_id": "{{ key }}",
    "department_name": "{{ item.name }}"
  }
}
```
In this example, choosing an item from a dropdown will update both the `department_id` and `department_name` fields in the table row, using the selected item's key and its `name` property.

---

## Conditional Components (`type: "conditional"`)

You can use the `conditional` component type to render different components based on a logic expression. This is particularly useful in table columns where you might want to show a dropdown for some rows and a text field for others.

### Properties

| Key | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | String | Yes | Unique identifier. |
| `type` | String | Yes | Must be `"conditional"`. |
| `condition` | String | Yes | JS expression to evaluate (e.g., `data.is_editable == true`). |
| `then` | Object | Yes | The component to render if the condition is true. |
| `else` | Object | No | The component to render if the condition is false. |

### Example in TColumn

```json
{
  "header": "Department",
  "body": "department_id",
  "component": {
    "id": "dept_conditional",
    "type": "conditional",
    "condition": "data.is_all_department == true",
    "then": {
      "id": "dept_dropdown",
      "type": "dropdown",
      "label": "Select Department",
      "httpData": { ... }
    },
    "else": {
      "id": "dept_display",
      "type": "field_display",
      "label": "Dept",
      "value": "{{department_name}}"
    }
  }
}
```
