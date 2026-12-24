# request_validation

[![Validate](https://github.com/shootingfly/request-validation/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/shootingfly/request-validation/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/shootingfly/request-validation)](https://github.com/shootingfly/request-validation/releases)
[![Docs](https://img.shields.io/badge/docs-online-blue)](https://shootingfly.github.io/request-validation/zh/)
[![Crystal](https://img.shields.io/badge/crystal-%3E%3D%201.22-black?logo=crystal)](https://crystal-lang.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

[English](README.md)

给 Crystal 请求加上类型。声明接受哪些字段，就能得到类型确定的值，或者一份列出所有问题的清单。任何框架都能用，只依赖标准库。

**[快速开始](https://shootingfly.github.io/request-validation/zh/guide/quick-start)** · [为什么用它？](https://shootingfly.github.io/request-validation/zh/guide/introduction) · [速查表](https://shootingfly.github.io/request-validation/zh/guide/cheatsheet) · [完整文档](https://shootingfly.github.io/request-validation/zh/)

## 先声明，再使用

```crystal
require "request_validation"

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

result = SignUpContract.new.from_json(%({"email": "", "password": "short", "age": "20"}))

if result.success?
  result.value!.email   # String
  result.value!.age     # Int32 | Nil
else
  puts result.errors.to_json
end
```

所有问题一次返回，而且是结构化的数据：

```json
[
  {"path": ["password_confirmation"], "code": "missing", "params": {}},
  {"path": ["age"], "code": "invalid_type", "params": {"expected": "Int32"}},
  {"path": ["email"], "code": "filled", "params": {}},
  {"path": ["password"], "code": "min_size", "params": {"num": 12}}
]
```

它也能读查询参数和表单，能区分字段没传和传了 `null`，还能检查嵌套的对象和数组。契约写错了，会直接编译失败。

## 安装

需要 Crystal 1.22 或更新版本。

```yaml
dependencies:
  request_validation:
    github: shootingfly/request-validation
    version: ~> 1.2
```

## 更多

- 契约：[字段](https://shootingfly.github.io/request-validation/zh/guide/fields)、[类型](https://shootingfly.github.io/request-validation/zh/guide/types)、[约束](https://shootingfly.github.io/request-validation/zh/guide/constraints)、[对象与数组](https://shootingfly.github.io/request-validation/zh/guide/nested)、[规则](https://shootingfly.github.io/request-validation/zh/guide/rules)
- [用在 HTTP 服务里](https://shootingfly.github.io/request-validation/zh/guide/http-server)
- [常见写法](https://shootingfly.github.io/request-validation/zh/guide/recipes)
- [错误码](https://shootingfly.github.io/request-validation/zh/reference/errors)
- [更新日志](https://shootingfly.github.io/request-validation/zh/changelog)
- [参与开发](https://shootingfly.github.io/request-validation/zh/contributing)

基于 [MIT 许可证](LICENSE)发布。
