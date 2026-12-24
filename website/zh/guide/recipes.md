---
description: 部分更新、给人看的提示、换一种错误格式、有条件的字段，以及共用限制。
---

# 常见写法

## 只改传来的字段

处理 `PATCH` 时，把所有字段设为可选，再看 `_present?`：

```crystal
class UpdateProfileContract < RequestValidation::Contract
  schema do
    optional :name, String, filled: true
    optional :bio, String, nullable: true
  end

  rule :name, :bio do |name, bio, errors|
    errors.base(:nothing_to_change) unless errors.present?(:name) || errors.present?(:bio)
  end
end

change = UpdateProfileContract.new.from_json(%({"bio": null})).value!

if (name = change.name) && change.name_present?
  puts "name = #{name}"
end
if change.bio_present?
  puts "bio = #{change.bio.inspect}"   # nil 表示清空
end
```

`name` 不可为 `null`，所以客户端可以改它，但不能删掉它。

## 把错误码变成提示 {#turn-codes-into-messages}

把文案集中放在一处，留出填细节的位置：

```crystal
MESSAGES = {
  "missing"  => "必填",
  "filled"   => "不能为空",
  "min_size" => "至少 %{num} 个字符",
  "max_size" => "最多 %{num} 个字符",
  "enum"     => "只能是：%{list}",
}

def message(error : RequestValidation::Error) : String
  text = MESSAGES.fetch(error.code.to_s, "无效")
  error.params.each { |name, value| text = text.gsub("%{#{name}}", value.to_s) }
  text
end

error = RequestValidation::Error.new(["name"] of RequestValidation::PathSegment, :min_size,
  {"num" => 3_i64} of String => RequestValidation::ErrorParam)
message(error)   # => "至少 3 个字符"
```

要支持多种语言，就每种语言一张表。也可以直接返回错误码，由客户端决定怎么说。

## 按字段分组

表单常常需要每个字段对应一组错误：

```crystal
class LoginContract < RequestValidation::Contract
  schema do
    required :email, String, filled: true
    required :password, String, min_size: 12
  end
end

errors = LoginContract.new.from_json(%({"email": "", "password": "x"})).errors
errors.group_by(&.path.join(".")).transform_values(&.map(&.code)).to_json
# => {"email":["filled"],"password":["min_size"]}
```

## 取决于另一个字段

```crystal
class DeliveryContract < RequestValidation::Contract
  schema do
    required :method, String, allowed_values: ["pickup", "courier"]
    optional :address, String, filled: true
  end

  rule :method, :address do |method, address, errors|
    errors.add(:address, :missing) if method == "courier" && address.nil?
  end
end
```

沿用内置的 `missing`，客户端就不用为它单独处理。

## 列表分页

```crystal
class ListContract < RequestValidation::Contract
  schema do
    optional :page, Int32, gteq: 1
    optional :per_page, Int32, gteq: 1, lteq: 100
    optional :sort, String, allowed_values: ["newest", "oldest"]
  end
end

list = ListContract.new(unknown_keys: :strip).from_params(HTTP::Params.parse("page=2&utm_source=mail")).value!
page = list.page || 1
per_page = list.per_page || 20
offset = (page - 1).to_i64 * per_page
```

链接常会带上 `utm_source` 这类多余的参数，所以这里适合忽略未声明的字段。

## 两个契约共用同样的限制

契约之间不能继承。数值用[常量](/zh/guide/constraints#constants)共用，成组的字段用[嵌套契约](/zh/guide/nested)共用。

## 只要第一条错误

得到的总是全部错误，只想显示一条时：

```crystal
first = errors.first?
```
