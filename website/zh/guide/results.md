---
description: 读取校验通过后的输出、传给别处，以及把错误变成响应。
---

# 结果与错误

结果要么成功，带一个值；要么失败，带一组错误。

```crystal
class NoteContract < RequestValidation::Contract
  schema do
    required :title, String, max_size: 80
    optional :body, String, nullable: true
  end
end

result = NoteContract.new.from_json(%({"title": "Tea", "body": null}))

if result.success?
  note = result.value!
  puts note.title
else
  puts result.errors.to_json
end
```

失败时调用 `value!` 会抛 `RequestValidation::InvalidResultError`，没有办法读到只检查了一半的数据。

## 输出

输出是一个结构体，每个字段都有对应的方法，旁边还有 [`_present?`](/zh/guide/fields#left-out-or-cleared)。类型名来自契约，写方法签名很方便：

```crystal
def save(note : NoteContract::Output)
  puts "Saving #{note.title}"
end
```

### 变成哈希

`to_input` 只返回传了的字段，已经检查并转换过：

```crystal
note = NoteContract.new.from_json(%({"title": "Tea", "body": null})).value!
note.to_input.to_json   # => {"title":"Tea","body":null}

note = NoteContract.new.from_json(%({"title": "Tea"})).value!
note.to_input.to_json   # => {"title":"Tea"}
```

可以用它把请求转发给别的服务，或者保存一份修改清单。

## 错误

每条错误有三部分，可以直接转成 JSON：

```json
{"path": ["lines", 0, "quantity"], "code": "gt", "params": {"num": 0}}
```

| | |
| --- | --- |
| `path` | 位置：字段名，数组元素用数字。`[]` 表示整个输入 |
| `code` | 是什么问题，给程序看。见[全部错误码](/zh/reference/errors) |
| `params` | 细节，比如限制的数值 |

错误里不包含传来的值，所以密码不会出现在响应或日志里。但未声明字段的名字会出现在路径里。

## 放进响应

一般用 `422`；如果请求体根本没法解析，用 `400`：

```crystal
status = result.errors.any? { |error| error.code == :invalid_json } ? 400 : 422
body = {errors: result.errors}.to_json
```

其他格式，以及给人看的提示文字，见[常见写法](/zh/guide/recipes)。

## 写测试

```crystal
it "needs a title" do
  result = NoteContract.new.from_json("{}")
  result.errors.map { |error| {error.path, error.code} }.should eq([{["title"], :missing}])
end
```

契约不需要服务器，也不需要数据库，测试跑得很快。
