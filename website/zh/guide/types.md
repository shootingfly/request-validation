---
description: 字段可以是哪些类型，以及为什么 URL 里的文本会转换，JSON 里的字符串不会。
---

# 类型与转换

| 类型 | 在 JSON 里 | 在查询参数或表单里 |
| --- | --- | --- |
| `String` | 字符串 | 任意文本 |
| `Int32`、`Int64` | 范围内的整数 | `42`、`-7`、`+3`、`007` |
| `Float64` | 任意数字 | `1.5`、`.5`、`1e3` |
| `Bool` | `true`、`false` | 只接受 `true` 或 `false` |
| 以上类型的 `Array(T)` | 数组 | `?tag=a&tag=b` |
| `JSON::Any` | 任意内容 | 文本 |
| 另一个契约，或契约的数组 | 对象，或对象的数组 | — |

不符合时报 `invalid_type`，并带上期望的类型。

## 两套规则 {#two-sets-of-rules}

```crystal
class SearchContract < RequestValidation::Contract
  schema do
    optional :page, Int32
    optional :open, Bool
  end
end

SearchContract.new.from_params({"page" => "2"}).success?       # => true
SearchContract.new.from_json(%({"page": "2"})).success?        # => false
SearchContract.new.from_json(%({"page": 2})).success?          # => true
```

URL 没有办法表示“这是数字”，里面全是文本，所以需要转换。JSON 本来就有数字，客户端传 `"2"` 说明它有 bug，接受了反而会掩盖问题。

## 数字

- `Int32` 和 `Int64` 从不取整。JSON 里的 `1.0` 不算整数，表单里的 `"1.5"` 也不算。
- 超出范围的数字会报错，不会变成别的值。
- `Float64` 也接受整数，不接受 `NaN` 和无穷大。
- 金额不要用 `Float64`。用 `Int64` 存分，或者用 `String` 接收，再用 `BigDecimal` 解析。

## 布尔值

在表单里只认 `true` 和 `false`，`1`、`on`、`yes` 和 `TRUE` 都会报错。浏览器勾选复选框时默认发送 `on`，所以要给它写上 `value="true"`。

## 字符串

原样保留，不去空格，`""` 也不会变成 `nil`。不是有效 UTF-8 的文本会报错。

## 日期、UUID 等

用 `String` 接收，用[规则](/zh/guide/rules#check-a-format)检查，在用到的地方再转换。

## 结构不固定的数据 {#free-form-data}

`JSON::Any` 接受任何内容，不做检查。它适合只存储、不关心内部结构的数据，不要为了省事拿它代替[嵌套契约](/zh/guide/nested)。
