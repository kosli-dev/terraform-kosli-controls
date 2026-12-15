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
| <a name="input_controls"></a> [controls](#input\_controls) | Controls to manage, keyed by identifier. The identifier is the key, never a field. | <pre>map(object({<br/>    name        = string<br/>    description = optional(string)<br/>    links       = optional(map(string), {})<br/>    tags        = optional(map(string), {})<br/>  }))</pre> | n/a | yes |
| <a name="input_allowed_tag_values"></a> [allowed\_tag\_values](#input\_allowed\_tag\_values) | Allowed values per tag key. A key listed here is checked only when a control carries it; use required\_tag\_keys to make it mandatory. | `map(list(string))` | `{}` | no |
| <a name="input_common_tags"></a> [common\_tags](#input\_common\_tags) | Tags added to every control. A control's own tags win on a key clash. | `map(string)` | `{}` | no |
| <a name="input_required_tag_keys"></a> [required\_tag\_keys](#input\_required\_tag\_keys) | Tag keys every control must carry, after common\_tags are merged in. | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_identifiers"></a> [identifiers](#output\_identifiers) | Identifiers of every control this module manages, sorted. |
| <a name="output_versions"></a> [versions](#output\_versions) | Control version in Kosli, keyed by identifier. Kosli increments it on every update. |
<!-- END_TF_DOCS -->
