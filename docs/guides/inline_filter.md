# Inline Filter Configuration (`InlineFilter`)

`InlineFilter` adalah widget filter inline pada `DataTable` yang mendukung tipe `date`, `select`, dan `text` dengan kontrak konfigurasi JSON yang seragam (`InlineFilterConfig`).

## Canonical JSON Schema

```json
{
  "filters": [
    {
      "reference": "period",
      "label": "Periode",
      "type": "date",
      "mode": "year_month",
      "format": "yyyy-MM",
      "width": 200,
      "clearable": true,
      "default": null,
      "query": {
        "operator": "eq",
        "always_include": true,
        "empty_value": ""
      }
    }
  ]
}
```

## Properti Konfigurasi

| Properti | Tipe | Default | Keterangan |
| :--- | :--- | :--- | :--- |
| `reference` | `String` | - | Nama field target pada entity. |
| `label` | `String?` | `field.label` | Override label tampilan filter. |
| `type` | `String?` | Auto dari `field` | Kategori filter: `"date"`, `"select"`, `"text"`. |
| `mode` | `String?` | `"date_range"` | Varian untuk `date`: `"year_month"`, `"year"`, `"date"`, `"date_range"`. |
| `format` | `String?` | `field.dateTimeFormat` | Format output tanggal (mis. `"yyyy-MM"`). |
| `width` | `double?` | `240` (select) / `200` (text) | Lebar widget filter. Berlaku untuk semua tipe. |
| `clearable` | `bool` | `true` | Menampilkan tombol reset (`✕`) saat nilai terisi. |
| `default` | `String?` | `null` | Nilai awal filter (`""` dinormalisasi ke `null` di UI). |
| `query.operator` | `String?` | - | Operator query backend (mis. `"eq"`, `"like"`). |
| `query.always_include` | `bool` | `false` | Tetap mengirim parameter query meski nilai kosong/di-clear. |
| `query.empty_value` | `String` | `""` | Nilai yang dikirim saat `always_include: true` dan filter di-clear. |

## Backward Compatibility

`InlineFilterConfig.fromJson` tetap mendukung format JSON lama:
- `always_include` di root JSON otomatis terbaca sebagai fallback `query.always_include`.
- `default: ""` dinormalisasi menjadi `null` pada state UI.
- `type` yang tidak diisi tetap di-infer dari `field.type` / `field.isDateTime` / `options_source`.
- `clearable` default `true` di semua tipe; set `"clearable": false` jika filter tidak boleh di-reset.
