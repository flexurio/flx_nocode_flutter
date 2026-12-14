# Custom Action Buttons di View Detail (`CardForm` Modal & `EntityViewPage`)

Modal View Detail (`CardForm(popup: true)` pada `CreateForm`) dan halaman `EntityViewPage` mendukung custom action buttons dari konfigurasi `actions` entity secara konsisten dengan action button pada row tabel (icon, warna, varian tombol, permission, dan conditional `rule`).

## Canonical JSON Schema (`actions`)

```json
{
  "actions": [
    {
      "id": "approve_doc",
      "name": "Approve",
      "type": "http",
      "placements": ["row", "detail"],
      "order": 1,
      "icon": "check_circle",
      "color": "#16A34A",
      "variant": "filled",
      "permissions": ["approve_document"],
      "rule": {
        "all": [
          {
            "field": "status",
            "op": "=",
            "value": "pending"
          }
        ]
      },
      "confirm_title": "Konfirmasi Approve",
      "confirm_message": "Apakah Anda yakin ingin menyetujui data ini?",
      "http": {
        "method": "POST",
        "url": "/documents/{{id}}/approve"
      },
      "on_success": ["toast", "refresh"]
    }
  ]
}
```

## Properti Penempatan & Tampilan

| Properti | Tipe | Default | Keterangan |
| :--- | :--- | :--- | :--- |
| `placements` | `List<String>` | `["row"]` (`is_multiple: false`) | Lokasi tampil action: `"row"`, `"detail"`, `"row_multiple"`, `"home"`. |
| `color` | `String?` | Fallback ke `icon_color` | Warna hex/token tombol & icon. |
| `variant` | `String?` | `"filled"` | Gaya tombol di View Detail (`"filled"`, `"outlined"`, `"tonal"`, `"text"`). |
| `order` | `int?` | Urutan array | Urutan tampil action di View Detail. |
| `permissions` / `permission` | `List<String>` / `String?` | `[]` | Aturan permission yang dievaluasi via `AccessPolicyEvaluator`. |
| `rule` | `Rule?` | `null` | Aturan visibilitas kondisional berbasis data row. |

## Backward Compatibility

- Action lama tanpa `placements` tetap hanya tampil di row tabel (`isRowPlacement == true`, `isDetailPlacement == false`), sehingga tampilan View Detail existing tidak berubah tanpa opt-in.
- `effectiveColor` otomatis membaca `color` dan fallback ke `icon_color`.
- Untuk menampilkan row action lama di View Detail, cukup tambahkan `"placements": ["row", "detail"]` pada action terkait.
