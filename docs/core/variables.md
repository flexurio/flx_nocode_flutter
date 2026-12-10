# Variables Documentation

This document describes the variables and helper functions available for use within the application, particularly in string interpolation (`{{ ... }}`), visibility conditions, and action workflows.

## Global Variables

These variables are always available throughout the application context (in `{{ ... }}` interpolation, `Rule` / `visible_if` evaluation, `submit_workflow`, and single-brace `{...}` URL templates).

| Key | Description | Example Usage |
| :--- | :--- | :--- |
| `user` | **Dynamic JWT User Object** containing normalized fields (`user.id`, `user.name`, `user.roles`, `user.capabilities`, `user.cs`, `user.custom`, `user.token`, `user.permissions`) **plus every raw claim present in the active JWT payload** (e.g. `user.nip`, `user.department_id`, `user.site_id`, `user.email`, or any JSON keys unpacked from `cs`). `user.capabilities` combines both JWT-embedded and server-synced (`/auth/capabilities`) capabilities consistently across UI rules, JS interpolation, and `submit_workflow`. | `{{ user.nip }}`, `{{ user.roles }}`, `{{ user.capabilities }}` |
| `jwt` / `user_claims` | Raw decoded JWT payload claims map from the active access token. | `{{ jwt.sub }}`, `{{ jwt.nip }}` |
| `user_roles` | Normalized array of role names extracted from JWT (`rl`, `roles`, or `role`, automatically stripping `/127` bitmask suffixes). | `[[ user_roles ]]` |
| `user_id` / `auth_nik` | The unique identifier of the currently logged-in user. | `User: {{ user_id }}` |
| `user_name` | The display name (`nm` or `name`) of the currently logged-in user. | `{{ user_name }}` |
| `user_custom` | The raw custom claim (`cs`) from the active JWT token. | `{{ user_custom }}` |
| `auth_token` | The authentication token used for HTTP requests. | `Bearer {{ auth_token }}` |
| `backend_host` | The base URL of the backend server. | `{{ backend_host }}/api/resource` |

### Dynamic `user.<claim>` Resolution (Best Practice)

Rather than hardcoding project-specific variables in the engine, **any claim included in the JWT payload** is automatically exposed under `user.<claim>`:
- If the JWT contains `"nip": "EMP-QA-001"`, access it via `{{ user.nip }}` (or `{user.nip}` in single-brace URL templates).
- If the JWT contains `"cs": "EMP-QA-001"` without an explicit `nip` claim, `{{ user.cs }}`, `{{ user.custom }}`, and `{{ user.nip }}` automatically resolve to `"EMP-QA-001"`.
- If the JWT contains a JSON-serialized object in `cs` (e.g. `"cs": "{\"nip\":\"EMP-01\",\"shift\":\"A\"}"`), its keys are unpacked automatically so `{{ user.nip }}` and `{{ user.shift }}` work out of the box.
- In declarative `Rule` / `visible_if` conditions, dot-paths like `"field": "user.roles"` or `"value": "{{ user.nip }}"` are resolved **natively in Dart** without invoking the JavaScript runtime:
  ```json
  "rule": {
    "all": [
      { "field": "status", "op": "=", "value": "EVALUATION_APPROVAL" },
      { "field": "prepared_by", "op": "!=", "value": "{{ user.nip }}" },
      { "field": "user.roles", "op": "contains", "value": "plant_qa_manager" }
    ]
  }
  ```

## Contextual Variables

These variables are available depending on the specific UI component or action being executed.

| Key | Description |
| :--- | :--- |
| `form` | Represents the data of the current form being rendered. |
| `record` | Represents the data of the current record (e.g., in a table row). |
| `data` | Alias for `record`, representing the current context's data. |
| `current` | Alias for `record` or the current data context. |
| `parent` | The immediate parent record when rendering nested child forms/sub-details (automatically populated from `parentData.last`). Allows accessing parent fields like `{{ parent.chart_of_account_id }}` in `visibilityCondition`, `initialValue`, `httpData.url`, and table action rules (`rule`). |
| `parentData` | List of all ancestor records in hierarchical navigation or sub-detail views (`parentData.0`, `parentData.1`, etc.). |
| `vars` | Local variables defined within a specific scope or action. |
| `http` | Data returned from an HTTP request (used in post-request actions). |
| `signature` | Verified electronic signature payload (`signature.token`, `signature.meaning`, `signature.signer_name`, `signature.signer_nip`, `signature.signed_at`) available after `ElectronicSignatureDialog` confirmation. |
| `table` | Current data table state (`table.is_empty`, `table.count`, `table.status`) available in `actions_home` and `homeActionForms` visibility rules (`Rule`). |
| `filters` | Active data table inline filter values (`filters.<reference>`) available in `backend.read_all.url`, `backend.read_all.url_variants[].when`, and `filters[].visible_if` / `visibilityCondition`. |

## Custom Global Variables

In addition to the built-in variables, you can define your own **Global Variables** in the **Frontend Configuration > Variables** tab. Any key defined there becomes available as a variable globally.

---

## Helper Functions

When using variables inside `{{ ... }}` blocks, you have access to several JavaScript helper functions to format or calculate values.

### Date Helpers

| Function | Description | Example |
| :--- | :--- | :--- |
| `now(format)` | Returns the current date/time in the specified format. | `{{ now('yyyy-MM-dd') }}` |
| `formatDate(date, format)` | Formats a given Date object or string. | `{{ formatDate(form.created_at, 'MMM dd, yyyy') }}` |

**Supported Format Tokens:**
- `yyyy`: 4-digit year (e.g., 2024)
- `MMMM`: Full month name (e.g., January)
- `MMM`: Short month name (e.g., Jan)
- `MM`: 2-digit month (01-12)
- `dd`: 2-digit day (01-31)
- `HH`: 2-digit hour (00-23)
- `mm`: 2-digit minute (00-59)
- `ss`: 2-digit second (00-59)

### Math & Type Helpers

| Function | Description | Example |
| :--- | :--- | :--- |
| `toNumber(value)` | Converts a value to a number. Returns `0` if invalid. | `{{ toNumber(form.price) * 1.1 }}` |
| `abs(value)` | Returns the absolute value of a number. | `{{ abs(vars.delta) }}` |

### Collection Helpers

| Function | Description | Example |
| :--- | :--- | :--- |
| `length(value)` | Returns the length of a string, array, or object. | `{{ length(form.items) }}` |
| `contains(container, value)` | Checks if a string or array contains a value. | `{{ contains(form.tags, 'featured') }}` |
| `sum(list, formula)` | Calculates the sum of a list. Optional formula supports `key1 * key2`. | `{{ sum(form.items, 'quantity * price') }}` |

---

## Usage Example

### In a Text Component
Displaying a greeting with the user ID:
`Hello, User {{ user_id }}!`

### In an Action URL
Constructing a dynamic API endpoint:
`{{ backend_host }}/api/orders/{{ record.id }}/cancel`

### In a Visibility Condition
Showing a button only if a field has a value:
`{{ length(form.name) > 0 }}`
