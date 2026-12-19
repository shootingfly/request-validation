# Changelog

## 1.2.0 - 2026-12-19

- 长度、数值边界和 `allowed_values` 可以写常量，编译期展开成字面量，字段元数据随之带上展开后的值。
- 标量数组新增 `items:` 元素约束（如 `items: {filled: true, max_size: 50, allowed_values: LIST}`），错误路径带下标，在数组自身约束通过后检查；字段元数据新增 `items`（`ItemMetadata`）。
- `Errors#size` 返回已收集的错误数。

## 1.1.0 - 2026-12-11

- 支持对象数组 `Array(契约类型)`：输出 `Array(契约类型::Output)`，元素错误带下标路径，`to_input` 递归导出。
- 新增 `Contract.fields` 字段元数据（名字、类型、必填、可空、约束）和 `RequestValidation.contracts` 契约登记，供文档生成工具读取；不调用时不编译进程序，不影响校验。

## 1.0.0 - 2026-11-30

- 首个稳定版本，代码与 0.1.1 相同，生产验证结果沿用 [0.1.1 验证记录](docs/validation-0.1.1.md)。
- 自 1.0.0 起遵循语义化版本：公开接口的不兼容变更只在新的主版本中发布。
- 仓库改为公开，可直接用 `github: shootingfly/request-validation` 安装，无需仓库读取权限。

## 0.1.1 - 2026-11-27

- 在编译期拒绝超出 `Int64` 范围的整数约束边界，防止生成错误参数时溢出；验证非有限浮点边界也不能编译。
- 拒绝非法编码的结构化请求文本，返回 `invalid_json`；非法编码的标量字符串返回 `invalid_type`，避免参数正则转换抛出异常。
- 非法编码字段名返回 `invalid_key`，避免错误路径产生非法编码的响应。
- 补充数值极值、非法输入、大量错误、随机整数往返和真实网络服务集成测试。
- 增加带请求大小限制及读写超时的注册服务示例，以及可复现的并发请求和内存检查。
- 增加 Linux 最低版本、Linux 当前稳定版、macOS 当前稳定版的自动化测试，覆盖优化构建、安装、版本一致性及验证记录保存。

## 0.1.0 - 2026-11-21

Initial tagged release. The repository remains private and installation requires
authenticated repository access.

- Generate typed contract outputs with required, optional and nullable fields.
- Preserve field presence and distinguish parameter coercion from structured input.
- Support scalar arrays, nested contracts and explicit dynamic values.
- Add field constraints and dependency-aware cross-field rules.
- Preserve per-field decoding modes when validating merged request sources.
- Return structured error paths, codes and parameters without retaining raw input.
- Export only validated, present fields with `Output#to_input`.

Requires Crystal >= 1.22.0 and < 2.0.0; no third-party runtime dependencies.
