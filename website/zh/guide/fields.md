---
description: 必填和可选字段、null，以及怎么区分没传的字段和被清空的字段。
---

# 字段

`schema` 里每一行是一个字段，写明是否必填、名字和类型。

```crystal
class ProfileContract < RequestValidation::Contract
  schema do
    required :name, String
    optional :age, Int32
    optional :bio, String, nullable: true
  end
end
```

## 必填、可选和 `null`

这是两个独立的问题：字段是不是必须有？可不可以是 `null`？

| 声明 | 没传 | `null` | 得到 |
| --- | --- | --- | --- |
| `required :age, Int32` | `missing` | `null_not_allowed` | `Int32` |
| `required :age, Int32, nullable: true` | `missing` | 通过 | `Int32?` |
| `optional :age, Int32` | 通过 | `null_not_allowed` | `Int32?` |
| `optional :age, Int32, nullable: true` | 通过 | 通过 | `Int32?` |

要写 `nullable: true`，不要写 `Int32?`。在声明里用可空类型会编译不过。

`required` 只要求字段存在，`""`、`0`、`false` 和 `[]` 都算。不接受空字符串时，加上 [`filled: true`](/zh/guide/constraints#strings-and-arrays)。

## 没传还是清空？ {#left-out-or-cleared}

编辑个人资料时，不传 `bio` 表示“别动它”，传 `null` 表示“清空它”。两种情况得到的都是 `nil`，所以每个字段还有一个 `_present?` 方法：

| 客户端发送 | `bio_present?` | `bio` | 含义 |
| --- | --- | --- | --- |
| `{"name": "Ada"}` | `false` | `nil` | 不改 |
| `{"name": "Ada", "bio": null}` | `true` | `nil` | 清空 |
| `{"name": "Ada", "bio": "Hi"}` | `true` | `"Hi"` | 修改 |

```crystal
profile = ProfileContract.new.from_json(%({"name": "Ada", "bio": null})).value!

if profile.bio_present?
  puts "Set bio to #{profile.bio.inspect}"
end
```

## 默认值

有意不提供：传了什么，得到的就是什么。在用到的地方补上即可：

```crystal
profile = ProfileContract.new.from_json(%({"name": "Ada"})).value!
age = profile.age || 18
```

## 命名

用小写字母、数字和下划线，以字母或下划线开头，如 `:postal_code`。契约里的名字就是输入里的名字，如果客户端传的是 `postalCode`，要么改客户端，要么先转换键名。

字段不能重名。有了 `bio`，就不能再有叫 `bio_present` 的字段。
