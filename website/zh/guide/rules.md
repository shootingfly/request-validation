---
description: 检查单个约束做不到的事：比较两个字段、验证格式，或者依赖你自己的数据。
---

# 规则

[约束](/zh/guide/constraints)表达不了的，就写成规则。先写明需要哪些字段，代码块按同样的顺序收到它们的值，最后是 `errors`：

```crystal
class BookingContract < RequestValidation::Contract
  schema do
    required :from, Int64
    required :to, Int64
    optional :email, String
    optional :phone, String
  end

  rule :from, :to do |from, to, errors|
    errors.add(:to, :before_start) if to < from
  end

  rule :email, :phone do |email, phone, errors|
    errors.base(:contact_required) unless email || phone
  end
end
```

## 什么时候执行

只有所有依赖的字段都有效时才执行。所以第一条规则不会遇到文本或缺失的值：`from` 和 `to` 是 `Int64`，不是 `Int64?`。

可选字段没传也算有效，规则会收到 `nil`，第二条规则正是靠这一点工作的。

规则按书写顺序执行，前一条发现错误，不影响后一条。

## 报告错误 {#report-an-error}

| | |
| --- | --- |
| `errors.add(:to, :before_start)` | 某个字段的问题 |
| `errors.base(:contact_required)` | 整个输入的问题，路径是 `[]` |
| `errors.add(["lines", 2, "sku"] of RequestValidation::PathSegment, :sold_out)` | 更深层的问题 |

错误码由你定。它是接口的一部分，定了就不要随便改。

要附带细节，就传一个哈希，值可以是字符串、`Int64`、`Float64` 或布尔值：

```crystal
errors.add(:to, :too_long, {"days" => 30_i64} of String => RequestValidation::ErrorParam)
```

## 有没有传

只要客户端传了这个字段，哪怕是 `null`，`errors.present?(:email)` 就是真。只能查询这条规则依赖的字段。

## 检查格式 {#check-a-format}

```crystal
class SignUpContract < RequestValidation::Contract
  EMAIL = /\A[^@\s]+@[^@\s]+\z/

  schema do
    required :email, String, max_size: 254
    optional :born_on, String
  end

  rule :email do |email, errors|
    errors.add(:email, :invalid_email) unless EMAIL.matches?(email)
  end

  rule :born_on do |born_on, errors|
    errors.add(:born_on, :invalid_date) if born_on && !date?(born_on)
  end

  private def date?(text)
    Time.parse_utc(text, "%F")
    true
  rescue Time::Format::Error
    false
  end
end
```

规则可以调用契约里的方法，第二条就是这样。

## 需要外部数据的规则 {#rules-that-need-data}

契约就是一个类，给它写构造方法即可。记得调用 `super`，否则未声明字段的处理方式不会设置：

```crystal
class TransferContract < RequestValidation::Contract
  def initialize(@limit : Int64, unknown_keys : RequestValidation::UnknownKeys = :reject)
    super(unknown_keys: unknown_keys)
  end

  schema do
    required :amount, Int64, gt: 0
  end

  rule :amount do |amount, errors|
    errors.add(:amount, :over_limit) if amount > @limit
  end
end

TransferContract.new(500_i64).from_json(%({"amount": 900})).errors.first.code   # => :over_limit
```

## 不适合写在这里的

“邮箱是否已注册”最好交给数据库的唯一索引，因为两个请求可能同时通过检查。

规则里抛出的异常不会变成校验错误。那是 bug，会照常抛出。

如果所有请求共用一个契约对象，就不要在规则里往它身上存东西。
