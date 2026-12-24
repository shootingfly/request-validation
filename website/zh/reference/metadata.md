---
description: 在运行时列出契约的字段、类型和限制，供文档生成等工具使用。
---

# 字段元数据

程序可以查询契约接受什么。这是给工具用的，比如生成接口文档。校验时不会用到它，从不调用的话，也不会编译进程序。

```crystal
class PostContract < RequestValidation::Contract
  schema do
    required :title, String, filled: true, max_size: 80
    optional :tags, Array(String), max_size: 5, items: {max_size: 30}
  end
end

PostContract.fields.each do |field|
  puts "#{field.name}: #{field.type}#{"[]" if field.array?}#{" (required)" if field.required?}"
end
# title: String (required)
# tags: String[]
```

`fields` 保持声明的顺序。

## 一个字段

| | |
| --- | --- |
| `name` | `"title"` |
| `type` | `"String"`。数组时是元素的类型，对象时是契约的名字 |
| `array?`、`required?`、`nullable?` | 对应声明的内容 |
| `contract` | 内层对象的契约，没有则是 `nil`。可以继续调用它的 `fields` |
| `filled?`、`strip?`、`allow_blank?` | `true` 或 `false` |
| `min_size`、`max_size`、`size` | `Int32?` |
| `gt`、`gteq`、`lt`、`lteq` | `Int64 \| Float64 \| Nil` |
| `allowed_values` | `Array(String)?` |
| `items` | 每个元素的约束，名字同上，没有则是 `nil` |

[常量](/zh/guide/constraints#constants)显示为它的值。

## 所有契约

```crystal
RequestValidation.contracts.each { |contract| puts contract }
```

列出程序里的全部契约，在文件里声明为 `private` 的除外。

[Runcobo](https://runcobo.github.io/runcobo/guide/openapi) 就是用它生成 OpenAPI 文档的。
