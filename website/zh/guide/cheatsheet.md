---
description: 一页看完 request_validation：字段、类型、约束、规则、输入、结果和错误。
outline: [2, 2]
---

# 速查表

知道要做什么、只是忘了怎么写时看这里。每一节都链接到详细说明。

## 一个契约

```crystal
class OrderContract < RequestValidation::Contract
  schema do
    required :title, String, filled: true, strip: true, max_size: 80
    required :quantity, Int64, gteq: 1, lteq: 100
    optional :note, String, nullable: true
    optional :sort, String, allowed_values: ["newest", "oldest"]
    optional :tags, Array(String), max_size: 5, items: {filled: true, max_size: 30}
    optional :extra, JSON::Any
  end

  rule :title, :note do |title, note, errors|
    errors.add(:note, :same_as_title) if title == note
  end
end
```

## 字段

| | 没传 | `null` | 得到 |
| --- | --- | --- | --- |
| `required :a, Int32` | 报错 | 报错 | `Int32` |
| `required :a, Int32, nullable: true` | 报错 | 通过 | `Int32?` |
| `optional :a, Int32` | 通过 | 报错 | `Int32?` |
| `optional :a, Int32, nullable: true` | 通过 | 通过 | `Int32?` |

`output.a_present?` 表示有没有传。[字段](/zh/guide/fields)

## 类型

`String` `Int32` `Int64` `Float64` `Bool` `JSON::Any`，以上类型的 `Array(T)`，另一个契约，以及 `Array(某个契约)`。[类型](/zh/guide/types) · [对象与数组](/zh/guide/nested)

## 约束

| | |
| --- | --- |
| 字符串、数组 | `filled:` `min_size:` `max_size:` `size:` `allow_blank:` |
| 字符串 | `strip:` `allowed_values:` |
| 数字 | `gt:` `gteq:` `lt:` `lteq:` |
| 数组的元素 | `items: {...}` |

[约束](/zh/guide/constraints)

## 规则

| | |
| --- | --- |
| `rule :a, :b do \|a, b, errors\|` | 两个字段都有效时执行 |
| `rule do \|errors\|` | 总会执行 |
| `errors.add(:a, :code)` | 某个字段的错误 |
| `errors.base(:code)` | 整个输入的错误 |
| `errors.present?(:a)` | 有没有传 |

[规则](/zh/guide/rules)

## 读取

```crystal
contract = OrderContract.new                       # 或 .new(unknown_keys: :strip)
contract.from_json(%({"title": "Tea", "quantity": 2}))
contract.from_params(HTTP::Params.parse("title=Tea&quantity=2"))
contract.from_params({"title" => "Tea", "quantity" => "2"})
```

[读取输入](/zh/guide/input)

## 结果

```crystal
result = OrderContract.new.from_json(%({"title": "Tea", "quantity": 2}))
if result.success?
  result.value!.title                              # 有类型
  result.value!.to_input                           # 只包含传了的字段
else
  result.errors.each { |error| puts error.path, error.code, error.params }
end
```

[结果与错误](/zh/guide/results) · [错误码](/zh/reference/errors)
