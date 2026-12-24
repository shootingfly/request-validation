---
description: request_validation 做什么，为什么不直接用 JSON::Serializable，它不管什么，以及适不适合你的项目。
---

# 为什么用 request_validation？

它检查进入程序的数据。你在**契约**里声明字段，得到有类型的值，或者一份错误列表。

```crystal
class SignUpContract < RequestValidation::Contract
  schema do
    required :email, String, filled: true
    optional :age, Int32, gteq: 18
  end
end

result = SignUpContract.new.from_json(%({"email": "ada@example.com"}))
result.value!.email   # String
result.value!.age     # Int32 | Nil
```

## 为什么不用 `JSON::Serializable`？

数据可信时，它很好用。但面对客户端发来的数据，它有四个不便：

- **遇到第一个问题就停下**，抛出一个写给开发者看的异常。而表单需要一次拿到所有问题，每个都对应到字段。
- **只管类型，不管限制。** 标题为空、年龄是 -5，它都接受。
- **分不清“没传”和 `null`**，除非另写代码，而 `PATCH` 请求正需要区分。
- **只能读 JSON。** 查询参数和表单都是文本，还要自己转换。

## 它怎么工作

<Flow>
<FlowStep title="读取" note="JSON、查询参数或表单" />
<FlowStep title="转换" note="严格转换成声明的类型" />
<FlowStep title="检查" note="长度、范围、可选值" />
<FlowStep title="规则" note="涉及多个字段的检查" />
</Flow>

最后要么得到一个完全可靠的值，要么得到一份错误列表，不会两者都有。某个字段在一步失败后，就不再参加下一步，所以你会得到一条有用的错误，而不是五条。

契约在编译时就已经处理好，不用反射。不合理的声明会直接编译失败。

## 它不管什么

- **文案。** 你得到的是 `min_size` 这样的错误码，[怎么变成用户的语言](/zh/guide/recipes#turn-codes-into-messages)由你决定。
- **格式。** 没有内置的邮箱、网址检查，请写成[规则](/zh/guide/rules)。
- **默认值。** 没传的字段是 `nil`，用 `||` 补上就行。
- **HTTP 部分。** 它不读取请求体，不限制大小，也不发送响应。怎么做好这些，见[这一页](/zh/guide/http-server)。

它适合 JSON 接口、表单，以及任何接收外部数据的地方。读自己的配置文件，用 `YAML::Serializable` 更简单。

::: tip 在用 Runcobo？
已经自带了。`validate(CreatePostContract)` 会读取请求、执行契约，出错时直接返回错误。见 Runcobo 的[契约文档](https://runcobo.github.io/runcobo/guide/contracts)。
:::

## 从这里开始

<div class="card-grid">
<a class="card link" href="./quick-start">

**快速开始** →

一步步写出一个契约。

</a>
<a class="card link" href="./cheatsheet">

**速查表** →

所有内容都在一页里。

</a>
<a class="card link" href="./http-server">

**用在 HTTP 服务里** →

不用框架，写一个完整的接口。

</a>
</div>
