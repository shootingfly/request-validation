---
description: 关于 request_validation 的简短回答：框架、JSON::Serializable、性能、严格程度和设计。
---

# 常见问题

### 一定要用 Runcobo 吗？

不用，本库和框架无关。[Runcobo](https://runcobo.github.io/runcobo/) 使用了它，并替你做好[外围的部分](/zh/guide/http-server)。

### 为什么 JSON 里带引号的数字会报错？

因为 JSON 有数字类型，而 `"42"` 不是数字。查询参数和表单里全是文本，所以会转换。[详细说明](/zh/guide/types#two-sets-of-rules)。

### 为什么 `required` 接受空字符串？

`required` 问的是字段在不在，`filled: true` 问的是里面有没有内容。

### 为什么我的字段报 `unexpected_key`？

契约里没有它，或者名字拼错了。想忽略这类字段，用 [`unknown_keys: :strip`](/zh/guide/input#unknown-fields)。

### 能用驼峰命名吗？

不能，字段就是 Crystal 的方法，必须小写。如果客户端坚持用驼峰，就在校验前转换键名。

### 规则里能查数据库吗？

可以，把需要的东西[传给契约](/zh/guide/rules#rules-that-need-data)。但“这个名字有没有被占用”要靠唯一索引，因为检查和插入之间可能有别的请求。

### 能用来检查请求以外的数据吗？

可以，只要是 JSON，或者按名字取值的文本：队列消息、Webhook、CSV 文件的行都行。

### 快吗？

契约在编译时就变成了普通代码，不用反射。[限制](/zh/reference/limits#tested-with)里有一份测量数据。在大多数应用里，解析 JSON 和查询数据库花的时间要多得多。

### 和 dry-validation 像吗？

概念很接近：契约、schema，以及只在字段有效时才执行的规则。不同的是，编译器也会读 schema，所以输出有静态类型。
