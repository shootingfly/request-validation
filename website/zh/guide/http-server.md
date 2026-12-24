---
description: 用 Crystal 自带的 HTTP 服务器写一个完整接口，以及契约执行之前要注意什么。
---

# 用在 HTTP 服务里

本库从数据到达之后开始工作。这一页用 Crystal 自带的服务器，补上之前的部分。

## 一个完整的接口

```crystal [src/server.cr]
require "http/server"
require "request_validation"

class SignUpContract < RequestValidation::Contract
  schema do
    required :email, String, filled: true, max_size: 254
    required :password, String, min_size: 12, max_size: 128
  end
end

MAX_BODY = 64 * 1024

# 以文本返回请求体，超过上限时返回 nil。
def read_body(request) : String?
  source = request.body
  return "" unless source
  text = IO::Memory.new
  copied = IO.copy(source, text, MAX_BODY + 1)
  copied > MAX_BODY ? nil : text.to_s
end

contract = SignUpContract.new

server = HTTP::Server.new do |context|
  context.response.content_type = "application/json"

  unless body = read_body(context.request)
    context.response.status_code = 413
    context.response.headers["Connection"] = "close"
    context.response.print({error: "body_too_large"}.to_json)
    next
  end

  result = contract.from_json(body)
  if result.success?
    context.response.status_code = 201
    context.response.print({email: result.value!.email}.to_json)
  else
    unreadable = result.errors.any? { |error| error.code == :invalid_json }
    context.response.status_code = unreadable ? 400 : 422
    context.response.print({errors: result.errors}.to_json)
  end
end

server.bind_tcp 8080
server.listen
```

```sh
curl localhost:8080 -d '{"email":"ada@example.com","password":"short"}'
# {"errors":[{"path":["password"],"code":"min_size","params":{"num":12}}]}
```

仓库里有一个[更完整的版本](https://github.com/shootingfly/request-validation/tree/main/examples)，带超时和 `Content-Type` 检查。

## 要你负责的事 {#what-s-your-job}

**读取前先限制请求体大小。** `max_size: 80` 要等全部内容都进了内存才检查，挡不住 2 GB 的请求体。只看 `Content-Length` 也不够，客户端可以不传。

**设置超时。** 每分钟只发一个字节的客户端，会一直占着连接。这一点和大小限制都可以交给 nginx 这样的代理。

**留意错误的数量。** 错误会全部收集，1 万个错误元素就有 1 万条错误，响应可能比请求还大。用较小的请求体限制来控制，或者只返回前面几条：

```crystal
context.response.print({errors: result.errors.first(50)}.to_json)
```

**只返回你选定的内容。** 像上面那样输出需要的字段，不要把整个输入原样返回。

## 查询参数和表单

```crystal
result = contract.from_params(context.request.query_params)
result = contract.from_params(HTTP::Params.parse(body))        # 表单
```

一个请求两种都有时，[把它们合并](/zh/guide/input#several-sources)。

## 配合框架

只要框架能把请求体作为字符串给你，用法都一样。[Runcobo](https://runcobo.github.io/runcobo/guide/contracts) 会替你做完这些，包括合并。
