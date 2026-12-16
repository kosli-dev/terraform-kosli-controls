# terraform-kosli-controls

Terraform module that manages [Kosli](https://www.kosli.com) controls from a directory of YAML files.

Each control is one file, so a change to a control is a pull request that a reviewer can read. The module loads the files, checks them at plan time, and creates one [`kosli_control`](https://registry.terraform.io/providers/kosli-dev/kosli/latest/docs/resources/control) per identifier. Controls can also be given inline in HCL.

## Usage

```hcl
module "controls" {
  source  = "kosli-dev/controls/kosli"
  version = "0.1.0"

  controls_dir = "${path.module}/controls"

  common_tags       = { managed-by = "terraform" }
  required_tag_keys = ["lifecycle"]
  allowed_tag_values = {
    lifecycle = ["build", "run", "ongoing"]
  }
}
```

With the one file shown under [File format](#file-format) saved as `controls/CTRL-001-code-review.yaml`, `terraform plan` creates one control, `CTRL-001`.

- **Requirements:** Terraform 1.10 or later, and the [`kosli-dev/kosli`](https://registry.terraform.io/providers/kosli-dev/kosli/latest) provider 0.15 or later. The module has no provider block. Configure the provider in your own configuration.
- **Pass `controls_dir` as `"${path.module}/controls"`.** A relative path resolves against the directory you run Terraform in, not against your module.
- **Only `*.yaml` and `*.yml` files at the top level of the directory are read.** Subdirectories are ignored.
- **Name the module call `controls` and keep that name.** It is part of every state address.

[`examples/basic`](examples/basic) is a complete configuration with three controls.

### Inline controls

A control can also be given in HCL, keyed by its identifier. Inline controls are merged with the files. An identifier must not be in both.

```hcl
module "controls" {
  source  = "kosli-dev/controls/kosli"
  version = "0.1.0"

  controls = {
    "CTRL-002" = {
      name        = "Static Analysis"
      description = "Every build runs static analysis."
      links       = { runbook = "https://example.com/runbook" }
      tags        = { lifecycle = "build" }
    }
  }
}
```

## File format

One control per YAML file, with five top-level keys. `identifier` and `name` are required.

```yaml
# controls/CTRL-001-code-review.yaml
identifier: CTRL-001
name: Code Review
description: |-
  First paragraph.

  Second paragraph.
links:
  runbook: https://example.com/runbook
tags:
  lifecycle: build
  control-id: "1.10"
```

| Key | Required | Value |
| --- | --- | --- |
| `identifier` | Yes | Text. Starts with a letter or number, then letters, numbers, `.`, `-`, `_` and `~`. |
| `name` | Yes | Text, not empty. |
| `description` | No | Text. |
| `links` | No | A mapping of link name to URL. |
| `tags` | No | A mapping of tag key to text. A key follows the same pattern as an identifier. |

Four things about YAML to know:

- **Quote numbers and booleans.** YAML reads an unquoted `1.10` as the number `1.1`, and `true` as a boolean. The module rejects a value that is not text, so the plan tells you which one to quote.
- **Quote a tag key that YAML reads as a boolean.** A bare key `y`, `n`, `yes`, `no`, `on` or `off` becomes a tag named `true` or `false`. The module cannot see this. Write `"no": ...`.
- **Use `|-` for a description of several paragraphs.** It keeps the line breaks and drops the final newline. With `|` the description ends in a newline, which also works: the module sends it as written, and Kosli drops it.
- **One control per file.** A file with several documents separated by `---` is rejected.

## Checks at plan time

A plan fails when a check does not hold. Each message lists every offending file or control, not only the first.

Checks on `controls_dir`:

- The directory holds at least one `*.yaml` or `*.yml` file. A wrong path gives no files, and no files would plan every control for removal, so the module rejects it. To manage only inline controls, leave `controls_dir` unset.

Checks on each file:

- It parses as YAML and is one mapping.
- It has no top-level key other than the five above.
- It has an `identifier` and a `name`, both text.
- `description` and every value under `links` and `tags` is text. `links` and `tags` are mappings.

Checks on every control, from a file or inline:

- Its identifier is used once. Not by two files, and not by a file and the inline map.
- No two identifiers differ only in case. Kosli compares identifiers without regard to case.
- Its identifier matches `^[a-zA-Z0-9][a-zA-Z0-9._~-]*$`, the provider's own rule.
- Its name is not empty.
- Every tag key, in the control and in `common_tags`, matches the same pattern as an identifier.
- It carries every key in `required_tag_keys`, after `common_tags` are merged in.
- For each key in `allowed_tag_values` that it carries, the value is in the list. A key listed there is not made mandatory. Use `required_tag_keys` for that.

Two optional rules, both off by default:

- `require_filename_prefix`: each file name starts with its identifier and a hyphen, such as `CTRL-001-code-review.yaml` for `CTRL-001`.
- `require_description`: every control has a description that is not empty.

The module does not check that a link is a valid URL or that an identifier is at most 256 characters. Kosli rejects those when you apply.

## Behaviour to know before changing a control

- **An identifier cannot change.** A new identifier is a new control, and the old one is removed. To Terraform, renaming is a removal and a creation.
- **Removing a control archives it in Kosli.** It is not deleted. An archived identifier stays taken: to use it again, unarchive the control in Kosli and run `terraform import`.
- **Deleting a control file, or moving it out of `controls_dir`, removes the control.** Read the plan before you apply.
- **Editing a name, description or link updates the control in place** and creates a new control version in Kosli.
- **Kosli stores some values in its own form.** It trims spaces and newlines from both ends of a name and a description, and drops a `/` from the end of a link. Terraform keeps the value as you wrote it, and the plan stays empty. An edit that changes only those characters shows as an update in the plan but creates no new control version. The first plan after a `terraform import` can show the same kind of update.
- **Editing tags updates in place and does not create a new control version.**
- **`common_tags` are added to every control.** A control's own tag wins when both set the same key.
- **A control without links sends none.** An empty `links` mapping and a missing one are the same.

State addresses read `module.<name>.kosli_control.this["<identifier>"]`.

## Switching from an in-repo copy

A repo that has its own copy of this module can move to the registry release with no changes in Kosli. This holds when the module call is named `controls` and the copy creates `kosli_control.this`, because every state address then stays `module.controls.kosli_control.this["<identifier>"]`.

1. Check that your CI may download modules from registry.terraform.io. If it may not, vendor a release into your repo and update it on each release.
2. Replace the local `source`, and any file-loading `locals` of your own, with `source = "kosli-dev/controls/kosli"`, an exact `version` and `controls_dir`.
3. Keep your tag rules in the module call as they are.
4. Point your own tests at the module's `controls` and `files` outputs. Drop the assertions the module now makes itself.
5. Delete the local copy and its tests.
6. Run `terraform init`, then `terraform plan`. It must say `No changes`. Use plain `init`: `-upgrade` would also move every other provider to the newest version its constraint allows.

## Testing your own catalogue

The `controls` and `files` outputs let a repo test its catalogue with `terraform test` and a mocked provider, without a Kosli token:

```hcl
mock_provider "kosli" {}

run "catalogue" {
  command = plan

  assert {
    condition     = length(module.controls.identifiers) == 42
    error_message = "Expected 42 controls."
  }

  assert {
    condition     = module.controls.files["CTRL-001"] == "CTRL-001-code-review.yaml"
    error_message = "CTRL-001 must come from its own file."
  }
}
```

## Development

`make init` once, then `make check` before every commit. It runs `fmt`, `validate`, tflint, the terraform-docs drift check and the tests. Every target is read-only and needs no Kosli token: the tests plan against a mocked provider.

The tables below are generated. Run `make docs` after changing a variable or an output.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10 |
| <a name="requirement_kosli"></a> [kosli](#requirement\_kosli) | >= 0.15 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_kosli"></a> [kosli](#provider\_kosli) | >= 0.15 |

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
