# Changelog

Notable changes to this module. Versions follow [Semantic Versioning](https://semver.org).

## Unreleased

### Fixed

- The plan rejects an unquoted date or time in a control name, description, link or tag when YAML would change it, such as `2026-06-30` to `2026-06-30T00:00:00Z`. Before, the changed value was sent to Kosli.

## 0.1.0

First release.

### Added

- Controls are loaded from a directory of YAML files, one control per file, through `controls_dir`. Both `*.yaml` and `*.yml` are read, at the top level of the directory only.
- Controls can be given inline through `controls`, and are merged with the files.
- `common_tags` adds tags to every control. `required_tag_keys` and `allowed_tag_values` set tag rules.
- `require_filename_prefix` and `require_description` are optional rules, off by default.
- Every control file and every control is checked at plan time. Each error lists every offending file or control. The README lists the checks.
- Outputs `versions`, `identifiers`, `controls` and `files`.
- `examples/basic`, with three controls.

### Requirements

- Terraform 1.10 or later.
- Provider `kosli-dev/kosli` 1.0 or later. Versions before 0.15 fail an apply when Kosli stores a value in a different form from the one written, such as a description that ends in a newline or a link that ends in `/`. Versions before 1.0 fail every plan after a control is imported whose identifier in Kosli differs from the configured one only in letter case.
