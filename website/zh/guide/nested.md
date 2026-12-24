---
description: 把契约放进契约里，检查对象列表，并读懂指向具体元素的错误。
---

# 对象与数组

契约可以当作字段的类型：

```crystal
class AddressContract < RequestValidation::Contract
  schema do
    required :city, String, filled: true
    optional :zip, String
  end
end

class LineContract < RequestValidation::Contract
  schema do
    required :sku, String
    required :quantity, Int32, gt: 0
  end
end

class OrderContract < RequestValidation::Contract
  schema do
    required :shipping, AddressContract
    required :lines, Array(LineContract), min_size: 1, max_size: 50
    optional :notes, Array(String)
  end
end
```

输出的结构和契约一致，每一层都有类型：

```crystal
order = OrderContract.new.from_json(%({
  "shipping": {"city": "London"},
  "lines": [{"sku": "tea", "quantity": 2}]
})).value!

order.shipping.city          # String
order.lines.first.quantity   # Int32
order.lines.sum(&.quantity)  # => 2
```

`order.shipping` 的类型是 `AddressContract::Output`。方法要接收它时，就用这个名字。

## 错误

路径会指到具体位置，数组元素用数字表示：

```json
[
  {"path": ["shipping", "city"], "code": "missing", "params": {}},
  {"path": ["lines", 1, "quantity"], "code": "gt", "params": {"num": 0}}
]
```

## 检查的顺序

先检查内层，包括内层自己的约束和[规则](/zh/guide/rules)；再检查数组的限制，如 `max_size:`；最后执行外层契约的规则。依赖 `lines` 的外层规则，只有在每一行都有效时才执行。

## 未声明的字段 {#unknown-fields}

内层对象始终拒绝没有声明的字段，即使外层契约用了 [`unknown_keys: :strip`](/zh/guide/input#unknown-fields)。

## 做不到的事

- 数组的数组。
- 把[带参数](/zh/guide/rules#rules-that-need-data)的契约放在内层。内层契约由库用 `.new` 创建。
- 契约继承契约。每个契约都要直接继承 `RequestValidation::Contract`。
- 从查询参数或表单读取对象。它们是平铺的，对象只能来自 JSON。

其他结构的数据，用 [`JSON::Any`](/zh/guide/types#free-form-data) 接收，再用规则检查。
