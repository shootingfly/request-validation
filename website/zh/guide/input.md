---
description: 读取 JSON、查询参数、表单和混合来源，并决定怎么处理没有声明的字段。
---

# 读取输入

每个方法都返回一个[结果](/zh/guide/results)，输入有错时不会抛异常。

```crystal
class NoteContract < RequestValidation::Contract
  schema do
    required :title, String
    optional :page, Int32
  end
end

contract = NoteContract.new
```

## JSON

```crystal
contract.from_json(%({"title": "Tea"}))               # 字符串
contract.from_json(JSON.parse(%({"title": "Tea"})))   # 或者已经解析好的
```

文本不是 JSON 时报 `invalid_json`，是 JSON 但不是对象时报 `expected_object`。两者的路径都是空的，因为问题出在整个输入上。

同一个键出现两次时，以最后一个为准，和 Crystal 的解析器一致。

## 查询参数和表单

```crystal
contract.from_params(HTTP::Params.parse("title=Tea&page=2"))
contract.from_params({"title" => "Tea", "page" => "2"})
contract.from_params({"title" => ["Tea"], "page" => ["2"]})
```

文本会[自动转换](/zh/guide/types#two-sets-of-rules)。只该有一个的值传了两次，比如 `?page=1&page=2`，会报 `multiple_values`，库不会替你挑一个。[`Array`](/zh/guide/types) 字段则传一个或多个都可以。

## 同时有多个来源 {#several-sources}

一个请求可能路径里有 id，查询里有选项，请求体是 JSON。把它们合并，并说明哪些字段原本是文本：

```crystal
values = JSON.parse(%({"title": "Tea"})).as_h
values["page"] = JSON::Any.new("2")

input = RequestValidation::SourcedInput.new(values, {"page" => RequestValidation::Mode::Params})
contract.from_sources(input).value!.page   # => 2
```

没有列出的字段按 JSON 的规则处理。同一个名字出现在两个来源时，用哪个由你决定。

## 未声明的字段 {#unknown-fields}

默认情况下，契约里没有的字段会报 `unexpected_key`。这样能发现拼写错误，也能挡住想偷偷设置 `admin` 的客户端。想忽略这些字段：

```crystal
contract = NoteContract.new(unknown_keys: :strip)
contract.from_json(%({"title": "Tea", "admin": true})).success?   # => true
```

不管哪种方式，它们都不会出现在输出里。公开接口常有新客户端访问旧服务的情况，忽略更实用。这个设置只对最外层对象有效，[内层对象](/zh/guide/nested#unknown-fields)始终严格。

## 重复使用同一个契约

契约在两次调用之间不保留任何东西，所以一个对象可以处理所有请求，同时处理也没问题。只要不在[规则](/zh/guide/rules)里修改它的变量就行。
