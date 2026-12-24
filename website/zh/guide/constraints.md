---
description: 限制文本和数组的长度、数字的范围，以及字符串的可选值。
---

# 约束

约束用来限制字段，写在类型后面：

```crystal
class ProductContract < RequestValidation::Contract
  schema do
    required :name, String, filled: true, strip: true, max_size: 80
    required :price, Int64, gteq: 0, lt: 1_000_000
    optional :rating, Float64, gteq: 0.0, lteq: 5.0
    optional :status, String, allowed_values: ["draft", "published"]
    optional :tags, Array(String), max_size: 5, items: {filled: true, max_size: 30}
  end
end
```

类型正确之后才检查约束，`nil` 会跳过。一个字段可以有多条错误。

## 字符串和数组 {#strings-and-arrays}

| 选项 | 什么时候通过 | 错误 |
| --- | --- | --- |
| `filled: true` | 不为空 | `filled` |
| `min_size: 3` | 至少 3 个 | `min_size`，`{"num": 3}` |
| `max_size: 80` | 最多 80 个 | `max_size`，`{"num": 80}` |
| `size: 6` | 正好 6 个 | `size`，`{"num": 6}` |

字符串按字符计数，不按字节，所以 `é` 和 `中` 各算一个。

### 空格

`"   "` 不算空，除非加上 `strip: true`，这样检查时会忽略两端的空格。值本身不变，所以保存前还要自己去掉：

```crystal
product = ProductContract.new.from_json(%({"name": "  Tea ", "price": 300})).value!
product.name         # => "  Tea "
product.name.strip   # => "Tea"
```

### 允许为空

可选的表单字段常常传来 `""`。`allow_blank: true` 会放行空值，并跳过其他检查：

```crystal
optional :coupon, String, size: 8, allow_blank: true
```

不能和 `filled: true` 一起用。

## 数字

| 选项 | 什么时候通过 | 错误 |
| --- | --- | --- |
| `gt: 0` | 大于 0 | `gt`，`{"num": 0}` |
| `gteq: 1` | 大于或等于 1 | `gteq`，`{"num": 1}` |
| `lt: 100` | 小于 100 | `lt`，`{"num": 100}` |
| `lteq: 5` | 小于或等于 5 | `lteq`，`{"num": 5}` |

## 可选值

`allowed_values:` 用于字符串。错误码是 `enum`，并列出可选的值：`{"list": "draft, published"}`。

## 数组的元素

`items:` 里写每个元素的约束。数组本身通过后才检查元素，错误会指明是第几个：

```json
{"path": ["tags", 2], "code": "filled", "params": {}}
```

以上选项都能用，取决于元素的类型。对象数组的约束写在[它们自己的契约](/zh/guide/nested)里。

## 常量 {#constants}

长度、范围和可选值可以用常量，方便和应用的其他部分共用：

```crystal
module Posts
  STATUSES  = %w[draft published]
  MAX_TITLE = 80
end

class PostContract < RequestValidation::Contract
  schema do
    required :title, String, max_size: Posts::MAX_TITLE
    required :status, String, allowed_values: Posts::STATUSES
  end
end
```

常量由编译器读取，所以必须是直接写出的值。`80` 和 `["a", "b"]` 可以，`40 * 2` 和 `A + B` 不行。

## 写错会编译失败

选项拼错、给字符串写 `gt:`、长度为负、`min_size:` 大于 `max_size:`，都会编译失败，并说明原因。
