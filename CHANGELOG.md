# Changelog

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
