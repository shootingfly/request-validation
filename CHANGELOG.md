# Changelog

[简体中文](https://shootingfly.github.io/request-validation/zh/changelog)

## 1.2.0 - 2026-12-19

- Sizes, numeric bounds and `allowed_values` accept constants. They're replaced by their values while compiling, and field metadata shows those values.
- Arrays of scalars accept `items:` constraints for each element, such as `items: {filled: true, max_size: 50, allowed_values: LIST}`. Error paths include the index, and elements are checked once the array passes its own constraints. Field metadata gains `items` (`ItemMetadata`).
- `Errors#size` returns the number of errors collected so far.

## 1.1.0 - 2026-12-11

- Support arrays of contracts with `Array(ContractType)`. The output is `Array(ContractType::Output)`, element errors carry an index in their path, and `to_input` exports them recursively.
- Add `Contract.fields`, which describes a contract's names, types, presence, nullability and constraints, and `RequestValidation.contracts`, which lists all contracts, for tools that write documentation. Neither is compiled in unless it's called, and validation is unaffected.

## 1.0.0 - 2026-11-30

- First stable release, with the same code as 0.1.1. The [0.1.1 validation record](https://github.com/shootingfly/request-validation/blob/v1.2.0/docs/validation-0.1.1.md) (in Chinese) applies.
- Follow semantic versioning from 1.0.0: incompatible changes to the public interface are released only in a new major version.
- The repository is public, and installs with `github: shootingfly/request-validation` without read permission.

## 0.1.1 - 2026-11-27

- Reject integer bounds outside `Int64` while compiling, so that error parameters can't overflow. Non-finite floating-point bounds don't compile either.
- Reject structured request text with invalid encoding as `invalid_json`, and scalar strings with invalid encoding as `invalid_type`, instead of raising from the parameter patterns.
- Report field names with invalid encoding as `invalid_key`, so that error paths never produce an invalid response.
- Add tests for numeric extremes, invalid input, large numbers of errors, random integer round trips and a real network server.
- Add an example registration server with a request size limit and timeouts, and a reproducible check of concurrent requests and memory.
- Add automated tests on Linux with the oldest supported and the current Crystal, and on macOS with the current one, covering optimized builds, installation, version consistency and saved validation logs.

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
