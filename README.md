# request_validation

面向 Crystal 请求边界的契约校验库。通过声明生成静态类型的输出，提供必填与可选字段、来源明确的类型转换、结构化错误和跨字段规则。

需要 Crystal 1.22 或更高的 1.x 版本，仅使用标准库，无第三方运行依赖。当前版本为 1.1.0，自 1.0.0 起遵循语义化版本。

## 安装

在应用的 `shard.yml` 中加入：

```yaml
dependencies:
  request_validation:
    github: shootingfly/request-validation
    version: ~> 1.0
```

也可以使用下面的本地路径依赖。

## 本地使用

本目录是独立的 shard，可单独移出或作为独立仓库使用。在应用的 `shard.yml` 中声明本地路径：

```yaml
dependencies:
  request_validation:
    path: /absolute/path/to/request-validation
```

执行 `shards install` 后引入：

```crystal
require "request_validation"

class RegisterContract < RequestValidation::Contract
  schema do
    required :email, String
    required :password, String
    required :password_confirmation, String
    optional :age, Int32
    optional :nickname, String, nullable: true
  end

  rule :password_confirmation, :password do |confirmation, password, errors|
    errors.add(:password_confirmation, :does_not_match) unless confirmation == password
  end

  rule :age do |age, errors|
    errors.add(:age, :too_young) if age && age < 18
  end
end

result = RegisterContract.new.from_params({
  "email"                 => "alice@example.com",
  "password"              => "a-long-password",
  "password_confirmation" => "a-long-password",
  "age"                   => "20",
})

if result.success?
  input = result.value!     # RegisterContract::Output
  input.email              # String
  input.age                # Int32?
  input.nickname           # String?
  input.nickname_present?  # Bool
else
  puts result.errors.to_json
end
```

示例不自带邮箱格式或密码强度检查；需要的业务约束写在规则中。可直接运行 `make example`。

## 字段语义

类型参数支持 `String`、`Int32`、`Int64`、`Float64`、`Bool`、`JSON::Any`，这些值的一维 `Array(T)`，另一个直接继承的契约类型，以及契约的一维数组 `Array(契约类型)`。可空性使用 `nullable: true` 声明，不在类型参数中使用 `T?`。

| 声明 | 缺失 | 显式空值 | 输出类型 |
| --- | --- | --- | --- |
| `required :age, Int32` | 报错 | 报错 | `Int32` |
| `required :age, Int32, nullable: true` | 报错 | 通过 | `Int32?` |
| `optional :age, Int32` | 通过 | 报错 | `Int32?` |
| `optional :age, Int32, nullable: true` | 通过 | 通过 | `Int32?` |

每个字段都生成 `<字段名>_present?` 方法，以区分字段缺失和显式空值。`false`、`0`、空字符串均为有效值；库不自动去除空白，也不把空字符串变成空值。必填只检查存在性。

## 输入和转换

`from_params` 接受标准库的 `HTTP::Params`（HTTP 为 Hypertext Transfer Protocol，超文本传输协议）或键为字符串、值为字符串或字符串数组的字典。数组恰好包含一个值时取该值；零个或多个值返回 `multiple_values`，不静默选择第一个或最后一个值。

`from_json` 接受 JSON（JavaScript Object Notation，JavaScript 对象表示法）字符串或已解析的标准库动态值对象。根节点必须是对象。解析失败返回根错误，字段错误会尽量完整收集。

| 目标类型 | 表单和查询参数 | 结构化请求体 |
| --- | --- | --- |
| `String` | 保留字符串 | 只接受字符串 |
| `Int32` / `Int64` | 完整十进制整数字符串，允许正负号和前导零 | 只接受范围内的原生整数，不截断浮点数 |
| `Float64` | 十进制或指数形式字符串 | 接受原生整数、浮点数 |
| `Bool` | 仅接受小写 `"true"` / `"false"` | 只接受原生布尔值 |

整数溢出、浮点溢出和非有限浮点值均返回错误。整数转浮点数遵循 `Float64` 的精度限制，不适合表示精确金额。

未知字段默认返回 `unexpected_key`。显式忽略未知字段：

```crystal
contract = RegisterContract.new(unknown_keys: :strip)
```

库不会修改调用方传入的字典。

字符串标量必须为有效编码；非法编码返回 `invalid_type`。完整结构化请求文本的编码不合法时，返回根错误 `invalid_json`。非法编码的字段名返回当前对象路径上的 `invalid_key`，不将非法字节复制到错误中；忽略未知字段时也执行此检查。

## 字段约束

基础校验可以直接声明在字段上：

```crystal
schema do
  required :title, String, filled: true, strip: true, min_size: 4, max_size: 80
  required :count, Int64, gteq: 2, lteq: 100
  optional :ratio, Float64, gt: 0.0, lt: 1.0
  optional :tags, Array(String), max_size: 3
  optional :kind, String, nullable: true, allow_blank: true, allowed_values: ["one", "two"]
  optional :language, String, allowed_values: Languages::SUPPORTED
  optional :phrases, Array(String), max_size: Phrases::MAX, items: {filled: true, max_size: 50}
end
```

- 字符串和数组支持 `filled`、`min_size`、`max_size`、`size`。
- 数值支持 `gt`、`gteq`、`lt`、`lteq`，边界使用数值字面量。整数边界必须在 `Int64` 范围内，浮点边界必须为该字面量类型的有限值；超出范围的声明在编译期拒绝。
- 字符串支持 `allowed_values`，取值集合使用非空字符串数组字面量。
- 长度、数值边界和 `allowed_values` 也可以写常量，编译期展开成字面量，字段元数据里看到的是展开后的值。常量的值本身要是字面量（`%w[...]`、`[A, B]`、`{"a", "b"}`、`500`），`[...] + [...]` 这类表达式在编译期报错。
- 标量数组用 `items:` 约束每个元素，选项与该元素类型的字段相同（`nullable` 除外），错误路径带下标。元素约束在数组自身的约束通过后才检查。
- `strip: true` 在检查时忽略字符串两端空白，返回值仍保留原字符串。
- `allow_blank: true` 让空字符串或空数组跳过该字段的约束，不改变其值，不能与 `filled: true` 同时使用。

缺省、空值与类型检查通过后才执行字段约束；可空字段的空值跳过约束。约束错误使用字段路径及稳定错误码，数值参数位于 `params["num"]`，枚举选项位于 `params["list"]`。字段约束失败会跳过依赖该字段的自定义规则；自定义规则之间仍独立执行。

未知选项、选项类型错误、不适用的字段类型、负长度、反向长度范围等声明在编译时报告。转换及输出类型与未声明约束时保持一致。

## 规则

`rule` 的符号参数是依赖字段；块参数按相同顺序接收转换后的值，最后一个参数是本条规则的上下文。

必填且不可空字段直接传递 `T`，可选或可空字段传递 `T?`。只有依赖字段均通过存在性、空值和类型检查时才执行规则；缺失的可选字段属于合法状态，会以 `nil` 传入规则。

```crystal
class LoginContract < RequestValidation::Contract
  schema do
    optional :login, String
    optional :password, String
  end

  rule :login, :password do |login, password, errors|
    if errors.present?(:login) && !errors.present?(:password)
      errors.add(:password, :required_with_login)
    end
  end
end
```

`present?` 仅能查询当前规则声明的依赖字段。对可空字段，该方法可区分缺失与显式空值。

规则按声明顺序执行；一条规则的业务错误不阻止后续规则。规则可以调用普通实例方法。无依赖规则使用 `rule do |errors| ... end`，整体错误使用 `errors.base(:code)`。规则的编程异常继续抛出，不伪装成参数错误。

如需构造器依赖，直接定义自己的构造器并调用 `super`：

```crystal
def initialize(@minimum_age : Int32, unknown_keys : RequestValidation::UnknownKeys = :reject)
  super(unknown_keys: unknown_keys)
end
```

规则依赖未知字段、字段重复、未知声明选项、错误块参数数量、不支持的字段类型会在编译期报错。当前只支持直接继承 `RequestValidation::Contract`，不支持契约之间继承。

## 结果与错误

结果类型是 `RequestValidation::Result(具体契约::Output)`，提供 `success?`、`failure?`、`value!` 和 `errors`。校验失败时不构造输出，调用 `value!` 会抛出 `RequestValidation::InvalidResultError`。

错误包含路径 `path`、稳定错误码 `code`、文案参数 `params`。路径由字符串字段名与整数下标组成，空路径表示整体错误。内置错误不会保存原始输入值或文案，调用方负责翻译和展示。

```json
{
  "path": ["age"],
  "code": "invalid_type",
  "params": {"expected": "Int32"}
}
```

| 内置错误码 | 含义 |
| --- | --- |
| `missing` | 缺少必填字段 |
| `null_not_allowed` | 字段不允许显式空值 |
| `invalid_type` | 类型错误、转换失败或数值超出范围 |
| `multiple_values` | 标量参数没有恰好一个值 |
| `unexpected_key` | 出现未知字段 |
| `invalid_key` | 字段名编码不合法 |
| `invalid_json` | 请求体格式错误 |
| `expected_object` | 请求体根节点不是对象 |

自定义规则可添加自己的错误码及文案参数：

```crystal
errors.add(:age, :too_young,
  {"limit" => 18_i64} of String => RequestValidation::ErrorParam)
```

`ErrorParam` 支持字符串、`Int64`、`Float64` 和布尔值。自定义错误也可以使用完整路径；数组元素错误带整数下标，嵌套对象错误带完整字段路径。

## 实现与测试

契约宏生成独立的输出结构和字段处理代码；普通代码负责输入适配、类型转换、字段状态和错误收集。中间状态只存在于单次校验中；失败字段不会迫使必填输出退化成可空类型。

```sh
make check
make example
```

测试覆盖存在性、空值、所有转换类型、数值边界、重复参数、错误序列化、规则依赖和调用隔离。编译测试同时验证合法类型化调用能编译、错误类型和非法声明不能编译。

当前不包含默认值、内置格式约束、多维数组、自定义转换器、外部查询阶段、多语言消息和框架中间件。

## 生产使用

服务集成示例见 `examples/http_server.cr`，提供请求体大小限制、连接读写超时、结构化错误响应和敏感字段输出控制。运行：

```sh
crystal run examples/http_server.cr
make production-check
```

生产适用范围、复现命令和验证记录见 [生产验证说明](docs/production-readiness.md)。库负责已接收输入的契约校验；调用方负责在读取和解析前限制请求体大小，并设置连接数、超时及业务约束。

## 数组与嵌套契约

```crystal
class PermissionsContract < RequestValidation::Contract
  schema do
    optional :location, String
  end
end

class DeviceContract < RequestValidation::Contract
  schema do
    required :tags, Array(String)
    required :permissions, PermissionsContract
    optional :metadata, JSON::Any, nullable: true
  end
end
```

对象数组写成 `Array(契约类型)`，输出是 `Array(契约类型::Output)`；元素错误的路径带下标，例如 `["lines", 0, "sku"]`。数组的 `filled`、`min_size`、`max_size`、`size` 在所有元素校验通过后检查。参数输入不解析对象，对象数组只能来自结构化请求体。

嵌套字段输出是 `PermissionsContract::Output`，不是未校验的散列表。每层契约独立执行规则与未知字段策略；父契约规则仅在依赖的子对象全部校验成功后执行。子契约默认拒绝未知字段，不随父契约的 `:strip` 设置放宽。结构化输入不对数组元素做字符串到数值的隐式转换；参数数组按元素执行参数转换，单元素和空数组保持数组语义。标量重复参数继续返回 `multiple_values`。

`output.to_input` 返回仅包含已出现、已校验字段的输入字典，保留省略和显式空值的区别，递归处理嵌套输出。`JSON::Any` 是有意选择的动态边界，内部结构需业务规则自行验证，不应用于替代有明确结构的嵌套契约。`validate(input, mode)` 接受已经过输入适配的字典，供嵌套契约保持来源转换语义。

## 字段元数据

文档生成等工具可以读取契约声明，校验过程不使用这些数据，不调用就不会编译进程序：

```crystal
DeviceContract.fields         # Array(RequestValidation::FieldMetadata)，按声明顺序
RequestValidation.contracts   # 程序中全部契约类，不含文件私有（private）的契约
```

`FieldMetadata` 提供字段名 `name`、类型名 `type`（数组时是元素类型）、`array?`、`required?`、`nullable?`，嵌套契约字段的 `contract`（契约类，可以继续调用 `fields`），以及声明的约束：`filled?`、`strip?`、`allow_blank?`、`min_size`、`max_size`、`size`、`gt`、`gteq`、`lt`、`lteq`（`Int64 | Float64`）和 `allowed_values`。用 `items:` 声明了元素约束的数组字段，`items` 返回 `ItemMetadata`，约束的读法同上。

### Combining decoded sources

`from_sources(SourcedInput.new(values, modes))` validates a merged field map once.
`modes` identifies parameter fields with `Mode::Params`; fields without an override
use `Mode::Json`. The caller resolves precedence before validation. This preserves
strict structured body types while allowing native parameter conversions for query
and route fields. Constraints, presence flags and cross-field rules use the same
validation pipeline as `from_params` and `from_json`.
