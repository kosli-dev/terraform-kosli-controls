# terraform-kosli-controls

Terraform module that manages [Kosli](https://www.kosli.com) controls from a directory of YAML files.

> [!NOTE]
> This module is under construction and has no release yet. Do not use it.

## Development

`make init` once, then `make check` before every commit. Every target is read-only and needs no Kosli token.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10 |
| <a name="requirement_kosli"></a> [kosli](#requirement\_kosli) | >= 0.14 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_kosli"></a> [kosli](#provider\_kosli) | >= 0.14 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [kosli_control.this](https://registry.terraform.io/providers/kosli-dev/kosli/latest/docs/resources/control) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_allowed_tag_values"></a> [allowed\_tag\_values](#input\_allowed\_tag\_values) | Allowed values per tag key. A key listed here is checked only when a control carries it; use required\_tag\_keys to make it mandatory. | `map(list(string))` | `{}` | no |
| <a name="input_common_tags"></a> [common\_tags](#input\_common\_tags) | Tags added to every control. A control's own tags win on a key clash. | `map(string)` | `{}` | no |
| <a name="input_controls"></a> [controls](#input\_controls) | Controls given inline, keyed by identifier. The identifier is the key, never a field. Merged with the controls loaded from `controls_dir`. An identifier must not appear both here and in a control file. | <pre>map(object({<br/>    name        = string<br/>    description = optional(string)<br/>    links       = optional(map(string), {})<br/>    tags        = optional(map(string), {})<br/>  }))</pre> | `{}` | no |
| <a name="input_controls_dir"></a> [controls\_dir](#input\_controls\_dir) | Directory of control files, one control per file. Only `*.yaml` and `*.yml` files at the top level are read; subdirectories are ignored. Pass an absolute path such as `"${path.module}/controls"`, because a relative path resolves against the working directory, not against the calling module. Leave unset to manage only the inline `controls`. When set, the directory must hold at least one control file. | `string` | `null` | no |
| <a name="input_require_description"></a> [require\_description](#input\_require\_description) | When true, every control must have a description that is not empty, whether it comes from a file or from the inline map. | `bool` | `false` | no |
| <a name="input_require_filename_prefix"></a> [require\_filename\_prefix](#input\_require\_filename\_prefix) | When true, the name of each control file must start with the control's identifier and a hyphen, for example `CTRL-001-code-review.yaml` for `CTRL-001`. Inline controls have no file name and are not affected. | `bool` | `false` | no |
| <a name="input_required_tag_keys"></a> [required\_tag\_keys](#input\_required\_tag\_keys) | Tag keys every control must carry, after common\_tags are merged in. | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_controls"></a> [controls](#output\_controls) | Every control this module manages, from files and from the inline map, keyed by identifier. Each has `name`, `description`, `links` and `tags` as written, before `common_tags` are merged in. |
| <a name="output_files"></a> [files](#output\_files) | File name of each control loaded from `controls_dir`, keyed by identifier. Inline controls are not listed. |
| <a name="output_identifiers"></a> [identifiers](#output\_identifiers) | Identifiers of every control this module manages, sorted. |
| <a name="output_versions"></a> [versions](#output\_versions) | Control version in Kosli, keyed by identifier. Kosli increments it on every update. |
<!-- END_TF_DOCS -->
