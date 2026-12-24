---
description: request_validation 支持什么、不支持什么、怎么测试的，以及性能如何。
---

# 限制

## 不支持的

| | 替代办法 |
| --- | --- |
| 默认值 | `value \|\| 20` |
| 邮箱、网址和日期格式 | [写规则](/zh/guide/rules#check-a-format) |
| 自定义类型和转换器 | 用 `String` 接收，之后再转换 |
| 数组的数组 | `JSON::Any` 加规则 |
| 契约继承契约 | [常量](/zh/guide/constraints#constants)和[嵌套契约](/zh/guide/nested) |
| 提示文案，不管有没有翻译 | [自己准备一张表](/zh/guide/recipes#turn-codes-into-messages) |
| 查询参数或表单里的对象 | 改用 JSON |
| 正则表达式约束 | 写规则 |

## 可以放心的

- **恶意文本。** 损坏的 UTF-8、嵌套很深的 JSON、巨大的数字，都会得到错误，不会抛异常。
- **大量并发请求。** 每次调用都有独立的状态。
- **敏感信息。** 错误里不包含传来的值。

它不限制读取多少数据，[这要由你负责](/zh/guide/http-server#what-s-your-job)。

## 测试情况 {#tested-with}

每次推送都会在 Linux 上用 Crystal 1.22.0 和最新版测试，在 macOS 上用最新版测试。除了单元测试，每次还会：

- 在一个新项目里安装本库；
- 用 16 个客户端向真实的服务器发送 4,000 个请求，逐个检查响应；
- 一次检查 1 万条错误，重复 50 次，再确认内存降了下来。

在 Apple M4 上，这 4,000 个请求总共用了 0.15 秒。它只说明数量级，不代表你的应用能达到多少。各系统的数据见[完整记录](https://github.com/shootingfly/request-validation/blob/v1.2.0/docs/validation-0.1.1.md)，怎么自己重跑见[参与开发](/zh/contributing)。
