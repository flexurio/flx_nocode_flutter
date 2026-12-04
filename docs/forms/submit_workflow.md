# Submit Workflow JSON Documentation

The `SubmitWorkflow` is a powerful engine in **FlxNocode** that allows you to define complex, multi-step business logic directly in your JSON layouts. It is executed when a form is submitted or an action is triggered.

---

## 📋 Table of Contents
- [Core Configuration](#core-configuration)
- [Template Syntax & Expressions](#template-syntax--expressions)
- [Workflow Actions](#workflow-actions)
    - [HTTP Request](#1-http-request-http)
    - [Validation](#2-validation-validate)
    - [Variables](#3-variables-set_var-append_var)
    - [UI Interactions](#4-ui-interactions-toast-close_modal-refresh)
    - [Control Flow](#5-control-flow-condition-loop-try_catch)
    - [Data Export](#6-data-export-export)
- [Full Example](#full-example)

---

## ⚙️ Core Configuration

The `SubmitWorkflow` object is the root configuration for submission logic.

| Key | Type | Required | Default | Description |
| :--- | :--- | :---: | :---: | :--- |
| `type` | String | Yes | `workflow` | Must be exactly `"workflow"`. |
| `lock_ui_while_submitting` | Boolean | No | `true` | If true, disables the form UI during execution. |
| `submit_label` | String | No | - | Custom label for the primary submit button. |
| `show_submit_button` | Boolean | No | `true` | Whether to display the default submit button. |
| `signature` | Object | No | - | E-Signature configuration (CPOB/GMP). Prompts for password and meaning before workflow runs, and auto-injects `X-Signature-Token` header. |
| `actions` | Array<Action> | Yes | - | The main sequence of actions to execute. |
| `on_success` | Array<Action> | No | `[]` | Actions to run if the main sequence completes without errors. |
| `on_error` | Array<Action> | No | `[]` | Actions to run if any action in the sequence fails. |

---

## 🧪 Template Syntax & Expressions

Workflows support dynamic data through the `{{ }}` interpolation syntax.

### Available Scopes:
- `{{ form }}`: The current form input values.
- `{{ data }}`: The initial data/record values (also spread to the root scope).
- `{{ vars }}`: Temporary variables created during the workflow (via `set_var` or `loop` item var).
- `{{ http.STEP_NAME }}`: Results of previous HTTP steps (contains `status`, `data`, and `headers`).
- `{{ auth }}`: Current user authentication state (permissions, token).
- `{{ signature }}`: E-Signature metadata if `signature` config is present (`{{ signature.token }}`, `{{ signature.meaning }}`, `{{ signature.signer_name }}`).
- `{{ parent }}` / `{{ parentData }}`: Ancestor navigation data when navigating across multi-level entities (e.g. `{{ parent.id }}`).
- `{{ filter }}` / `{{ filters }}`: Active page filters applied to the current context.

### Expression Examples:
- `{{ form.first_name + " " + form.last_name }}`
- `{{ http.login.status == 200 }}`
- `{{ vars.items.length > 0 }}`

---

## 🚀 Workflow Actions

### 1. HTTP Request (`http`)
Performs a network request (GET, POST, PUT, DELETE, etc.).

| Key | Type | Required | Description |
| :--- | :--- | :---: | :--- |
| `name` | String | Yes | Unique name for this step. Result will be stored in `http.NAME`. |
| `http` | Object | Yes | [HttpData](../actions/http_data.md) config (`method`, `url`, `headers`, `body`, `use_form_data`). `body` supports JSON Objects (`{...}`), top-level JSON Arrays (`[{...}]`), and dynamic expressions (`"{{ vars.payload }}"`). |
| `retry` | Object | No | Optional `WorkflowRetryPolicy` (max attempts, delay). |
| `save_result_to` | String | No | Optional alias path to save results (e.g., `vars.last_response`). |
| `error_message_path` | String | No | Optional JSON path to extract error message from response (e.g. `error.detail`). |

> [!NOTE]
> When `http.body` resolves to a JSON Array (`List`), `http.use_form_data` **must** be `false`. Pure expressions inside objects or array elements (e.g. `"{{ Number(form.debit || 0) }}"`) preserve native JSON types (`int`, `double`, `bool`, `null`).

**Example (JSON Object Body):**
```json
{
  "type": "http",
  "name": "create_user",
  "http": {
    "method": "POST",
    "url": "{{ backend_host }}/users",
    "body": { "email": "{{ form.email }}", "role": "admin" }
  }
}
```

**Example (Top-Level JSON Array Body):**
```json
{
  "type": "http",
  "name": "create_journal",
  "http": {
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
        "tb": false,
        "release_date": null
      }
    ],
    "use_form_data": false
  }
}
```

### 2. Validation (`validate`)
Triggers form validation. If validation fails, the workflow stops.

| Key | Type | Default | Description |
| :--- | :--- | :---: | :--- |
| `scope` | String | `all` | `all` (entire form) or `current_step` (for multi-step forms). |

### 3. Variables (`set_var`, `append_var`)
Manage temporary state within the workflow.

- **`set_var`**: Assigns a value to a key.
- **`append_var`**: Adds a value to a list.

| Key | Type | Required | Description |
| :--- | :--- | :---: | :--- |
| `key` | String | Yes | The variable name (accessible via `vars.KEY`). |
| `value` | Any | Yes | The value to store (supports expressions, objects, and arrays). |

**Batch Array Builder Example (`set_var` + `loop` + `append_var` + `http`):**
```json
[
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
          "debit": "{{ Number(vars.row.debit || 0) }}"
        }
      }
    ]
  },
  {
    "type": "http",
    "name": "post_batch",
    "http": {
      "method": "POST",
      "url": "{{ backend_host }}/transaction-journal-accountings",
      "body": "{{ vars.journal_payload }}",
      "use_form_data": false
    }
  }
]
```

### 4. UI Interactions (`toast`, `close_modal`, `refresh`, `navigate`)

- **`toast`**: Shows a message to the user. `variant` can be `success`, `error`, `info`, or `warning`.
- **`close_modal`**: Closes the current view.
- **`refresh`**: Reloads a component or data source by ID. Specify the ID of the component to refresh using the `target` parameter (e.g. `{ "type": "refresh", "target": "customer_table" }`).
- **`navigate`**: Navigates to a different entity page after the workflow completes. Useful for redirecting the user to a detail page after creating a record.

| Key | Type | Required | Description |
| :--- | :--- | :---: | :--- |
| `entity_id` | String | Yes | The ID of the destination entity (e.g. `lbb_expense_transaction_details`). Supports template expressions. |
| `params` | Object | No | Key-value pairs passed to the destination page as `parentData`. Values support `{{ }}` expressions. |

**Example — navigate to detail page after create:**
```json
{
  "type": "navigate",
  "entity_id": "lbb_expense_transaction_headers",
  "params": {
    "id": "{{ http.request.data.id }}"
  }
}
```

> [!NOTE]
> The `navigate` action requires the host app to register a `NavigateWidgetFactory` via `NavigateActionHandler.register(...)` during initialization. Without a registered factory, the action falls back to a simple placeholder screen.
>
> **Host-app setup example:**
> ```dart
> NavigateActionHandler.register(({required entityId, required params, required primaryColor}) {
>   return MenuCustom.fromId(
>     entityId: entityId,
>     parentData: [params],
>     firstPage: false,
>     embedded: true,
>   );
> });
> ```

### 5. Control Flow (`condition`, `loop`, `try_catch`)

- **`condition`**: Basic `if/then/else` logic.
- **`loop`**: Iterates through a list. Exposes current item as `vars.ITEM_VAR`.
    > [!NOTE]
    > **Auto-decoding JSON String to List:** If the resolved value is a JSON array string (e.g. from table controllers storing stringified arrays `"[{\"id\": 1}]"`), the engine will automatically parse it into a List before iteration. You do not need to use `JSON.parse` wrappers. Empty strings `""` are handled safely as empty lists (loop is skipped).

- **`try_catch`**: Wraps actions in a safety block. If `try` fails, `catch` runs.

**Loop Example:**
```json
{
  "type": "loop",
  "items": "{{ form.selected_ids }}",
  "item_var": "id",
  "actions": [
    {
      "type": "http",
      "name": "delete_item",
      "http": { "method": "DELETE", "url": "/items/{{ vars.id }}" }
    }
  ]
}
```


### 6. Data Export (`export`)
Generates and downloads files (Excel, CSV, PDF).

| Key | Type | Required | Description |
| :--- | :--- | :---: | :--- |
| `format` | String | Yes | `xlsx`, `csv`, or `pdf`. |
| `data_source` | String | Yes | Path to the list of items to export. |
| `columns` | Array | Yes | List of objects with `header` and `body` (expression). |

---

## 🛡️ Error Handling & Extraction

The workflow engine includes a robust system for extracting and cleaning error messages from API responses.

### Automatic Extraction
When an HTTP step fails (Status 4xx/5xx), the system automatically looks for an error message in the response body using the following priority:
1.  **Custom Path**: If `error_message_path` is provided, it uses that dot-notation path.
2.  **Default Fields**: It checks for `message`, `error`, or `detail` fields in the root of the JSON response.
3.  **Fallback**: It uses the standard HTTP status message.

### Recursive Message Cleaning
All extracted messages are recursively cleaned to remove technical prefixes before they are displayed or stored in `vars.last_error`. This removes:
-   Class names (e.g., `ApiException:`, `WorkflowException:`, `Exception:`)
-   Status codes (e.g., `500::`, `400::`)
-   Leading/trailing whitespace

This ensures that the user sees a clean message like *"duplicate entry '1-1' for key..."* instead of technical stack traces.

---

## 🛠️ Utility Objects

### WorkflowRetryPolicy
Used in HTTP actions to handle transient network errors.

| Key | Type | Default | Description |
| :--- | :--- | :---: | :--- |
| `max` | Integer | `0` | Maximum number of retry attempts. |
| `delay_ms` | Integer | `0` | Wait time between attempts in milliseconds. |

---

## 💡 Full Example

```json
{
  "type": "workflow",
  "lock_ui_while_submitting": true,
  "submit_label": "Process Order",
  "actions": [
    { "type": "validate" },
    {
      "type": "try_catch",
      "try": [
        {
          "type": "http",
          "name": "order_api",
          "http": {
            "method": "POST",
            "url": "/api/orders",
            "body": "{{ form }}"
          }
        },
        {
          "type": "toast",
          "variant": "success",
          "message": "Order #{{ http.order_api.data.id }} processed!"
        }
      ],
      "catch": [
        {
          "type": "toast",
          "variant": "error",
          "message": "{{ vars.last_error }}"
        }
      ]
    }
  ],
  "on_success": [
    { "type": "refresh", "target": "order_list" },
    { "type": "close_modal" }
  ]
}
```
