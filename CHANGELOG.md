## [Unreleased]

## [0.2.0] - 2026-04-24

### Breaking

- Renamed the top-level module from `Literal::Openapi` to `Literal::OpenAPI`.
  All classes, modules, and constants previously under `Literal::Openapi::*`
  now live under `Literal::OpenAPI::*`.
- Adapter selection is now `Literal::OpenAPI["3.0"]` / `Literal::OpenAPI["3.1"]`
  directly on the top-level module. The nested `Literal::Openapi::OpenAPI`
  namespace and `lib/literal/openapi/open_api.rb` have been removed.
- `Serializable#openapi_schema`'s default adapter changed to
  `Literal::OpenAPI["3.0"]` to match the new selector syntax.

### Added

- `Serializable#prop` now accepts an `optional: true` kwarg — declared
  props are otherwise required by default, mirroring a "no surprises"
  schema contract.
- `Serializable#prop` now accepts OpenAPI schema constraint kwargs and
  stashes them on the class for the adapter to emit: `minimum`, `maximum`,
  `exclusive_minimum`, `exclusive_maximum`, `multiple_of`, `min_length`,
  `max_length`, `pattern`, `min_items`, `max_items`, `unique_items`,
  `min_properties`, `max_properties`, `const`, `examples`.
- `__openapi_required__` is now populated automatically by `prop` (every
  declared prop is required unless `optional: true` was passed).
  `__openapi_constraints__` stores the constraint kwargs above.
- New rake task `openapi:swagger_routes` — invokes the app's
  `openapi:schema` (fallback: the gem's `literal_openapi:schema`), then
  `rswag:specs:swaggerize`, then prepends an autogen banner to the
  emitted `openapi/swagger.yaml`.
- New rake task `openapi:swagger_routes:install` — copies a
  ready-to-edit rswag config template to `spec/support/swagger.rb` and
  prints the require instructions for `spec/swagger_helper.rb`.
- New template: `lib/literal/openapi/templates/swagger_config.rb.tt`
  (installable rswag config with sensible defaults).

### Security / hardening

- `BaseAdapter#build_schema` now tracks an in-progress stack and raises
  `Literal::OpenAPI::Error` on a reference cycle (two serializers inlining
  each other without `_Ref`) instead of recursing forever into a
  `SystemStackError`.
- `openapi:swagger_routes:install` refuses to follow a symlink at its
  destination (`spec/support/swagger.rb`) and writes via `O_CREAT|O_EXCL`
  so a TOCTOU race can't redirect the write.
- Pinned the `literal` dependency pessimistically (`~> 1.0`). The adapter
  reaches into literal internals, so a future `literal` major release
  should be validated deliberately.

### Changed

- `literal_openapi:schema` rake task emits a 5-line banner header per
  YAML, including the source serializer file path resolved via
  `Object.const_source_location`.
- `literal_openapi:schema` now prefers `ActiveSupport::Inflector`'s
  `String#underscore` (when available) for class-path derivation so custom
  acronym inflections (e.g. `inflect.acronym "OAuth"` → `"oauth"`) are
  honored. Falls back to a regex-based camel-to-snake translation outside
  Rails.
- `literal_openapi:schema` compares full file contents (not just parsed
  YAML) for change detection, so header-only updates are picked up as
  `MOD` and rewritten on the next run.
- When `prop` is called with `enum:` on a nilable type, the enum
  predicate now wraps only the non-nil inner type. Previously
  `prop :x, _Nilable(String), enum: [...]` would reject `nil` at runtime
  because the intersection required both halves to match.

## [0.1.0] - 2026-04-17

- Initial release
