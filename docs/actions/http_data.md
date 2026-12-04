# HttpData JSON Documentation

`HttpData` is a reusable configuration object used to define network requests within the NOCode framework. It is used in [Entity Backend](../core/entity.md#backend-object), [Field Options](../core/field.md#field-options-object), [Submit Workflow](../forms/submit_workflow.md#1-http-request-http), and [Actions](./actions.md).

---

## 1. Properties

| Key | Type | Required | Default | Description |
| --- | --- | :---: | :---: | --- |
| `method` | String | Yes | — | HTTP Method: `GET`, `POST`, `PUT`, `PATCH`, `DELETE`. |
| `url` | String | Yes | — | Full URL or path. Supports templating (e.g., `{{ backend_host }}/users`). |
| `headers` | Map\<String, String\> | No | `{}` | Key-value map of HTTP headers. `X-Signature-Token` is auto-injected when an e-signature token is active unless explicitly overridden. |
| `body` | Map \| List \| String \| null | No | `{}` | Request payload: JSON Object (`{...}`), top-level JSON Array (`[{...}]`), or a template expression string (e.g., `"{{ vars.journal_payload }}"` or `"{{ selected }}"`). Supports recursive nested objects/arrays and templating. |
| `use_form_data` | Boolean | No | `false` | If `true`, sends `body` as `multipart/form-data`. **Only supported when `body` is a JSON Object (`Map`)**; combining `use_form_data: true` with a JSON Array (`List`) fails fast with an error. |
| `mock_enabled` | Boolean | No | `false` | If `true`, returns `mock_data` instead of calling the live API. |
| `mock_data` | Dynamic | No | `null` | Response payload returned when `mock_enabled` is `true` (can be an object, array, or scalar). |
| `error_message_path` | String | No | `null` | Optional dot-notation JSON path to extract error messages from failed responses (e.g., `error.detail`). |

---

## 2. Supported `body` Shapes & Semantics

`HttpData` supports both JSON Objects and top-level JSON Arrays across `submit_workflow` (`HttpAction`), standalone `ActionType.http` (`HttpDataExtension`), and `EntityCustomRepository.modify()`:

1. **JSON Object (`{...}`)**:
   - For `POST`, `PUT`, `PATCH`: sent as JSON body (or `FormData` when `use_form_data: true`).
   - For `GET` / `DELETE`: converted to query parameters in `HttpRequestExecutor`.
2. **Top-Level JSON Array (`[{...}]`)**:
   - Sent directly as a top-level JSON Array (`Content-Type: application/json`) for endpoints that expect batch/array payloads (e.g. `POST {{ backend_host }}/transaction-journal-accountings`).
   - `use_form_data` **must** be `false`. Setting `use_form_data: true` with an array body throws `WorkflowExecutionException` (in workflows) or `ArgumentError` (in `EntityCustomRepository.modify`).
3. **Dynamic Expression String (`"{{ ... }}"`)**:
   - Resolves an entire `List` or `Map` from context (e.g., `"body": "{{ vars.journal_payload }}"`, `"body": "{{ form.items }}"`, or `"body": "{{ selected }}"` in `is_multiple: true` actions).
   - Must resolve to a JSON Object (`Map`) or JSON Array (`List`). Resolving to a scalar (`number`, `boolean`, etc.) throws `WorkflowExecutionException`.
4. **`null` or omitted**:
   - Normalized to an empty map `{}` when parsed from JSON.

---

## 3. Templating & Type Preservation

Properties like `url`, `headers`, and `body` support recursive **JS Interpolation (`{{ ... }}`)**.

### Common Variables
- `{{ auth_token }}`: Current user's JWT session token.
- `{{ backend_host }}`: Base URL defined in the active application configuration/flavor.
- `{{ data.id }}`: Current row/record field (row actions & detail views).
- `{{ form.field_name }}`: Current form input value (forms & `submit_workflow`).
- `{{ vars.var_name }}`: Workflow variables created via `set_var`, `append_var`, or `loop`.
- `{{ selected }}`: Array of selected row maps in bulk table actions (`is_multiple: true`).

### Native Types vs. Inline Strings
- **Pure expression string** in `submit_workflow` (`HttpAction`), e.g. `"debit": "{{ Number(form.debit || 0) }}"`, `"tb": false`, `"release_date": null`:
  - Preserves native JSON types (`int`, `double`, `bool`, `null`, `List`, `Map`).
- **Mixed text + expression**, e.g. `"unique": " : {{ form.transaction_no }}"` or `"transaction_date": "{{ form.transaction_date }}T00:00:00Z"`:
  - Evaluates to a formatted `String`.
- **Legacy `ActionType.http` (`HttpDataExtension`)**:
  - Leaf strings inside `Map`/`List` preserve legacy string interpolation (`renderWithData().interpolateJavascript()` including `$datetimeFormat(...)`, `$numberFormat(...)`, and `{key}` placeholders) for backward compatibility.
  - A top-level string `body` (`"body": "{{ selected }}"`) evaluates and decodes directly into a `List` or `Map`.

### Example: Authorization Header
```json
"headers": {
  "Authorization": "Bearer {{ auth_token }}",
  "Content-Type": "application/json"
}
```

---

## 4. Usage Examples

### Simple GET Request
```json
{
  "method": "GET",
  "url": "{{ backend_host }}/categories?status=active",
  "headers": { "Authorization": "Bearer {{ auth_token }}" }
}
```

### POST with JSON Object Body
```json
{
  "method": "POST",
  "url": "{{ backend_host }}/orders",
  "headers": { "Authorization": "Bearer {{ auth_token }}" },
  "body": {
    "product_id": "{{ data.id }}",
    "quantity": "{{ form.qty }}",
    "notes": "Order placed via app"
  }
}
```

### POST with Top-Level JSON Array (`[{...}]`)
Useful when a backend endpoint requires a top-level `[...]` array rather than `{...}`:
```json
{
  "method": "POST",
  "url": "{{ backend_host }}/transaction-journal-accountings",
  "headers": {
    "Authorization": "Bearer {{ auth_token }}",
    "Content-Type": "application/json"
  },
  "body": [
    {
      "department_id": "{{ form.department_id }}",
      "chart_of_account_id": "{{ form.chart_of_account_id }}",
      "debit": "{{ Number(form.debit || 0) }}",
      "credit": "{{ Number(form.credit || 0) }}",
      "transaction_no": "{{ form.transaction_no }}",
      "transaction_date": "{{ form.transaction_date }}T00:00:00Z",
      "unique": " : {{ form.transaction_no }}",
      "value": "{{ Number(form.debit || 0) > 0 ? 'D' : 'C' }}",
      "username": "{{ user_name }}",
      "description": "{{ form.description || '' }}",
      "trans": "FS",
      "tb": false,
      "budget_type_id": "{{ Number(form.budget_type_id || 0) }}",
      "release_date": null
    }
  ],
  "use_form_data": false
}
```

### POST with Dynamic Batch Array (`set_var` + `loop` + `append_var`)
When sending N dynamic rows in a single batch HTTP request, construct the array in `submit_workflow` and reference `"{{ vars.journal_payload }}"` as `body`:
```json
{
  "type": "workflow",
  "actions": [
    { "type": "set_var", "key": "journal_payload", "value": [] },
    {
      "type": "loop",
      "items": "{{ form.journal_rows }}",
      "item_var": "row",
      "actions": [
        {
          "type": "append_var",
          "key": "journal_payload",
          "value": {
            "department_id": "{{ vars.row.department_id }}",
            "chart_of_account_id": "{{ vars.row.chart_of_account_id }}",
            "debit": "{{ Number(vars.row.debit || 0) }}",
            "credit": "{{ Number(vars.row.credit || 0) }}",
            "transaction_no": "{{ form.transaction_no }}",
            "tb": false
          }
        }
      ]
    },
    {
      "type": "http",
      "name": "create_journal_batch",
      "http": {
        "method": "POST",
        "url": "{{ backend_host }}/transaction-journal-accountings",
        "headers": {
          "Authorization": "Bearer {{ auth_token }}",
          "Content-Type": "application/json"
        },
        "body": "{{ vars.journal_payload }}",
        "use_form_data": false
      }
    }
  ]
}
```

### Bulk Action (`is_multiple: true`) Sending Selected Rows as Array
```json
{
  "method": "POST",
  "url": "{{ backend_host }}/items/batch-approve",
  "headers": {
    "Authorization": "Bearer {{ auth_token }}",
    "Content-Type": "application/json"
  },
  "body": "{{ selected }}",
  "use_form_data": false
}
```

### File Upload (Form Data — Object Body Only)
```json
{
  "method": "POST",
  "url": "{{ backend_host }}/upload",
  "use_form_data": true,
  "body": {
    "file": "{{ form.picked_file }}",
    "category": "documents"
  }
}
```
