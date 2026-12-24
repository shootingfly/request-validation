---
layout: home
title: request_validation — 给 Crystal 请求加上类型
titleTemplate: false

hero:
  name: request_validation
  text: 给请求加上类型
  tagline: 声明接受哪些字段，就能得到类型确定的值，或者一份列出所有问题的清单。任何框架都能用，只依赖 Crystal 标准库。
  image:
    src: /logo.svg
    alt: request_validation
  actions:
    - theme: brand
      text: 快速开始
      link: /zh/guide/quick-start
    - theme: alt
      text: 为什么用它？
      link: /zh/guide/introduction
    - theme: alt
      text: GitHub
      link: https://github.com/shootingfly/request-validation
---

<div class="home-section home-first">

## 先声明，再使用

<p class="home-lead">契约里列出字段和限制。校验通过后，每个值都是你声明的类型。</p>

::: code-group

```crystal [契约]
class CreatePostContract < RequestValidation::Contract
  schema do
    required :title, String, filled: true, max_size: 80
    required :views, Int32, gteq: 0
    optional :tags, Array(String), max_size: 3
  end
end
```

```crystal [使用]
result = CreatePostContract.new.from_json(%({"title": "Hello", "views": 3}))

if result.success?
  post = result.value!
  post.title   # String
  post.views   # Int32
  post.tags    # Array(String) | Nil
else
  puts result.errors.to_json
end
```

:::

</div>

<div class="home-section">

## 一次列出所有问题

<p class="home-lead">每条错误都说明在哪里、是什么问题，用的是程序能识别的错误码，不会重复客户端发来的内容。</p>

```json [{"title": "", "views": "3", "tags": ["a", 2]}]
[
  {"path": ["views"], "code": "invalid_type", "params": {"expected": "Int32"}},
  {"path": ["tags", 1], "code": "invalid_type", "params": {"expected": "String"}},
  {"path": ["title"], "code": "filled", "params": {}}
]
```

</div>

<div class="home-section">

## 写错了，构建就停下

<p class="home-lead">契约由编译器读取，写错了会直接编译失败，不会影响到用户。</p>

::: code-group

```text [值可能不存在]
 8 | puts post.title.upcase
                     ^-----
Error: undefined method 'upcase' for Nil (compile-time type is (String | Nil))
```

```text [限制用错了类型]
required :views, Int32, filled: true

Error: filled is only supported for strings and arrays
```

```text [选项拼错]
required :title, String, max: 3

Error: Unknown schema option: max
```

```text [规则引用了不存在的字段]
rule :titel do |title, errors|

Error: Unknown rule dependency: titel
```

:::

</div>

<div class="home-section">

## 功能一览

<div class="card-grid home-features">
<a class="card" href="./guide/fields">
<img src="/icons/shield.svg" alt="" width="24" height="24">

**没传还是 null**

能区分字段没有传，和特意传了 null。

</a>
<a class="card" href="./guide/types">
<img src="/icons/route.svg" alt="" width="24" height="24">

**严格转换**

URL 里的文本会转成数字，JSON 里的字符串不会。

</a>
<a class="card" href="./guide/constraints">
<img src="/icons/layers.svg" alt="" width="24" height="24">

**约束**

长度、范围和可选值，直接写在字段旁边。

</a>
<a class="card" href="./guide/nested">
<img src="/icons/database.svg" alt="" width="24" height="24">

**嵌套对象**

契约可以当类型用，错误会指到具体的元素。

</a>
<a class="card" href="./guide/rules">
<img src="/icons/queue.svg" alt="" width="24" height="24">

**规则**

字段都有效之后，用普通的 Crystal 代码比较它们。

</a>
<a class="card" href="./guide/results">
<img src="/icons/terminal.svg" alt="" width="24" height="24">

**错误就是数据**

包含路径、错误码和细节，怎么措辞由你决定。

</a>
<a class="card" href="./guide/http-server">
<img src="/icons/server.svg" alt="" width="24" height="24">

**任何服务都能用**

JSON 字符串、查询参数、表单都行，不要求用框架。

</a>
<a class="card" href="./reference/metadata">
<img src="/icons/book.svg" alt="" width="24" height="24">

**工具可以读取**

能列出契约的字段和限制，用来生成文档。

</a>
</div>

</div>

<div class="home-section home-start">

## 现在就试试

只要加一个依赖，它自己没有别的依赖。

[写第一个契约 →](/zh/guide/quick-start){.home-cta}

</div>
