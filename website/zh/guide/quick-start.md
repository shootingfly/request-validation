---
description: 一步步为注册表单写出契约，看清每一部分的作用。
---

# 快速开始

你会检查一个注册表单：先声明字段，再加限制，最后用规则比较两个字段。每一步都能单独运行。

## 1. 创建项目

```sh
crystal init app signup
cd signup
```

在 `shard.yml` 末尾加上：

```yaml [shard.yml]
dependencies:
  request_validation:
    github: shootingfly/request-validation
    version: ~> 1.2
```

```sh
shards install
```

## 2. 声明字段

```crystal [src/demo.cr]
require "request_validation"

class SignUpContract < RequestValidation::Contract
  schema do
    required :email, String
    required :password, String
    optional :age, Int32
  end
end

result = SignUpContract.new.from_json(%({"email": "ada@example.com", "password": "correct horse"}))
puts result.value!.email
```

```sh
crystal run src/demo.cr
# ada@example.com
```

`email` 必填，所以类型是 `String`。`age` 可能没有，所以是 `Int32?`，忘了处理就编译不过。

## 3. 发一些错误数据

把最后两行换成：

```crystal [src/demo.cr]
result = SignUpContract.new.from_json(%({"email": 42, "agee": 30}))
if result.success?
  puts result.value!.email
else
  result.errors.each { |error| puts error.to_json }
end
```

```text
{"path":["agee"],"code":"unexpected_key","params":{}}
{"path":["email"],"code":"invalid_type","params":{"expected":"String"}}
{"path":["password"],"code":"missing","params":{}}
```

三个问题一次全部列出，包括拼错的 `agee`。这时调用 `value!` 会抛异常，所以不会误用错误的数据。

## 4. 加上限制

目前空邮箱也能通过，因为 `""` 也是 `String`。说得更具体些：

```crystal
schema do
  required :email, String, filled: true, max_size: 254
  required :password, String, min_size: 12
  optional :age, Int32, gteq: 18
end
```

传入 `{"email": "", "password": "short", "age": 7}`，会得到：

```text
{"path":["email"],"code":"filled","params":{}}
{"path":["password"],"code":"min_size","params":{"num":12}}
{"path":["age"],"code":"gteq","params":{"num":18}}
```

`params` 里是限制的数值，可以直接用来拼“至少 12 个字符”这样的提示。

## 5. 比较两个字段

`rule` 先写明需要哪些字段，代码块依次收到它们的值，最后一个参数 `errors` 用来报告错误：

```crystal
class SignUpContract < RequestValidation::Contract
  schema do
    required :email, String, filled: true, max_size: 254
    required :password, String, min_size: 12
    required :password_confirmation, String
    optional :age, Int32, gteq: 18
  end

  rule :password, :password_confirmation do |password, confirmation, errors|
    errors.add(:password_confirmation, :does_not_match) unless password == confirmation
  end
end
```

这里的 `password` 是 `String`，不是 `String?`。只有两个字段都传了而且有效，规则才会执行。

## 6. 换成读表单

同一个契约也能读查询参数和表单，那里的内容全是文本：

```crystal
form = HTTP::Params.parse("email=ada%40example.com&password=correct+horse&password_confirmation=correct+horse&age=36")
SignUpContract.new.from_params(form).value!.age   # => 36
```

`"36"` 变成了数字。在 JSON 里则不会，`"age": "36"` 算错误。原因见[类型与转换](/zh/guide/types)。

## 接下来

- **了解字段。** [字段](/zh/guide/fields)讲解 `null`，以及“必填”到底是什么意思。
- **更复杂的结构。** [对象与数组](/zh/guide/nested)把契约放进契约里。
- **用到服务里。** [用在 HTTP 服务里](/zh/guide/http-server)有一个完整的接口。
- **随手查。** [速查表](/zh/guide/cheatsheet)把所有内容放在一页。
