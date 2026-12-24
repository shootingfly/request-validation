---
description: 所有内置错误码，什么时候出现，带哪些细节。
---

# 错误码

错误码属于公开接口，同一个主版本内不会改变。在 Crystal 里是符号，如 `:missing`，在 JSON 里是字符串。

## 读取输入时

| 错误码 | 什么时候 | `params` |
| --- | --- | --- |
| `invalid_json` | 文本不是 JSON，或不是有效的 UTF-8 | |
| `expected_object` | 是 JSON，但该是对象的地方不是对象 | |
| `invalid_key` | 字段名不是有效的 UTF-8 | |
| `unexpected_key` | 契约里没有这个字段 | |

`invalid_json` 只会单独出现，路径是 `[]`。`expected_object` 也一样，除非说的是内层对象。

## 读取字段时

| 错误码 | 什么时候 | `params` |
| --- | --- | --- |
| `missing` | 没传必填字段 | |
| `null_not_allowed` | 传了 `null`，但没有声明 `nullable: true` | |
| `invalid_type` | 类型不对、无法转换，或超出范围 | `expected`：`"Int32"` |
| `multiple_values` | 只该有一个的值传了多次，或传了空列表 | |

## 约束

| 错误码 | 来自 | `params` |
| --- | --- | --- |
| `filled` | `filled: true` | |
| `min_size`、`max_size`、`size` | 同名选项 | `num`：`80` |
| `gt`、`gteq`、`lt`、`lteq` | 同名选项 | `num`：`0` |
| `enum` | `allowed_values:` | `list`：`"draft, published"` |

## 顺序

先是未声明的字段，再是读取字段的问题，然后是约束，最后是规则。每一组内按声明的顺序排列。

读取失败的字段不再检查约束。规则依赖的字段只要有一个出错，这条规则就跳过。

## 你自己的错误码

[规则](/zh/guide/rules#report-an-error)里可以用任何错误码。如果上面有合适的，就直接用，客户端可以用同样的方式处理。
