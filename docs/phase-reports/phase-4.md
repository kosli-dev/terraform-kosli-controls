# Phase 4 report: rules on the merged map, and the two optional rules

Dec 15, 2026 · branch `phase-4-rules` · [pull request 8](https://github.com/kosli-dev/terraform-kosli-controls/pull/8)

## Result

Both exit checks pass.

- All 48 runs pass on Terraform 1.10.5 and 1.17.3, locally and in CI. That is the whole test map up to phase 4, plus the runs added along the way.
- The inputs and outputs match the spec's Module interface table, name for name and default for default. See Interface against the spec.

Every control is now held to the same rules, whether it comes from a file or from the inline map. All checks are preconditions on the `controls` output, except the one on `controls_dir` itself.

## Tests first

Commit `b1743b4` added `tests/rules.tftest.hcl` and its fixtures, and moved the phase 1 runs' `expect_failures` from `var.controls` to `output.controls`. Each run was then executed on its own against the phase 3 code. 11 failed and 6 passed:

| Run | Before the work |
| --- | --- |
| `rejects_file_bad_identifier` | Failed. The provider itself rejected it, see below. |
| `rejects_file_empty_name` | Failed: the plan was accepted. |
| `rejects_file_missing_required_tag` | Failed: the plan was accepted. |
| `rejects_file_disallowed_tag_value` | Failed: the plan was accepted. |
| `rejects_filename_without_prefix` | Failed: the plan was accepted, with a warning that `require_filename_prefix` is not declared. |
| `rejects_missing_description` | Failed: the plan was accepted, with the same warning for `require_description`. |
| `rejects_inline_missing_description` | Failed: the plan was accepted. |
| The four phase 1 rejected runs | Failed: rejected by `var.controls`, not by `output.controls`. |
| `tag_rules_default_off`, `filename_prefix_rule_default_off`, `description_rule_default_off`, `optional_rules_pass_when_met` | Passed. They assert the behaviour with a rule off or met, which already held. |
| `module_plans_controls`, `required_tag_from_common_tags` | Passed, untouched. |

**The plan asked whether the provider already rejects a bad identifier from a file. It does.** Before the work, `rejects_file_bad_identifier` printed the provider's own `Error: Invalid Attribute Value Match`. The provider's validation runs even when the provider is mocked. Its message names the identifier but not the file.

Commit `c414979` added the work. After it, the review fixes and the two checks under Rules taken from the Kosli server, on 1.10.5 and 1.17.3:

```text
tests/checks.tftest.hcl... pass      (19 runs)
tests/loader.tftest.hcl... pass      (6 runs)
tests/module.tftest.hcl... pass      (7 runs)
tests/rules.tftest.hcl... pass       (16 runs)

Success! 48 passed, 0 failed.
```

## What changed

- **The four basic rules moved.** Identifier pattern, empty name, required tag keys and allowed tag values were `validation` blocks on `var.controls`. They are now lists in `local.control_problems`, computed over the merged map, with one precondition each on the `controls` output.
- **Two optional rules**, `require_filename_prefix` and `require_description`, both `bool`, default `false`, not nullable.
  - `require_filename_prefix` reads every file that has an identifier, also a file that fails another check. It says nothing about an inline control.
  - `require_description` covers files and inline controls. A description of only spaces counts as missing.
- **Messages name the identifier, and the file when there is one**, through `local.control_labels`.
- **A control with a bad identifier or a null name is left out of `for_each`.** The plan is rejected for it by the precondition. When it was planned as well, the provider added its own error for the same problem, so the user saw two errors. A `validation` on the variable used to prevent that by stopping the plan earlier. An output precondition does not.

## Every error message

Captured with `terraform test` on a temporary copy of the runs with `expect_failures` removed. Each run prints exactly one error. The source location lines are cut.

```text
  run "rejects_bad_common_tag_key"
Error: Module output value precondition failed
Invalid tag keys: common_tags has 'managed by'. A tag key must start with a
letter or number and contain only letters, numbers, '.', '-', '_' and '~'.
  run "rejects_bad_identifier"
Error: Module output value precondition failed
Invalid control identifiers: -CTRL-998. An identifier must start with a
letter or number and contain only letters, numbers, '.', '-', '_' and '~'.
  run "rejects_case_duplicate_file_and_inline"
Error: Module output value precondition failed
Identifiers that differ only in case: CTRL-001 (CTRL-001-code-review.yaml)
and ctrl-001. Kosli compares identifiers without regard to case, so these
would be the same control.
  run "rejects_disallowed_tag_value"
Error: Module output value precondition failed
Tag values not allowed: CTRL-998 has colour = 'blue', allowed: red, green.
  run "rejects_empty_name"
Error: Module output value precondition failed
Controls with an empty name: CTRL-998.
  run "rejects_file_bad_identifier"
Error: Module output value precondition failed
Invalid control identifiers: -CTRL-001 (CTRL-001-leading-hyphen.yaml). An
identifier must start with a letter or number and contain only letters,
numbers, '.', '-', '_' and '~'.
  run "rejects_file_bad_tag_key"
Error: Module output value precondition failed
Invalid tag keys: CTRL-001 (CTRL-001-code-review.yaml) has 'review board'. A
tag key must start with a letter or number and contain only letters, numbers,
'.', '-', '_' and '~'.
  run "rejects_file_disallowed_tag_value"
Error: Module output value precondition failed
Tag values not allowed: CTRL-001 (CTRL-001-blue.yaml) has colour = 'blue',
allowed: red, green.
  run "rejects_file_empty_name"
Error: Module output value precondition failed
Controls with an empty name: CTRL-001 (CTRL-001-blank-name.yaml).
  run "rejects_file_missing_required_tag"
Error: Module output value precondition failed
Missing required tags: CTRL-001 (CTRL-001-no-size.yaml) has no 'size'.
  run "rejects_filename_without_prefix"
Error: Module output value precondition failed
Control files whose name does not start with the identifier and a hyphen:
code-review.yaml (expected CTRL-001-...). This rule is on because
require_filename_prefix is true.
  run "rejects_identifiers_that_differ_only_in_case"
Error: Module output value precondition failed
Identifiers that differ only in case: CTRL-001 (CTRL-001-code-review.yaml)
and ctrl-001 (ctrl-001-peer-review.yaml). Kosli compares identifiers without
regard to case, so these would be the same control.
  run "rejects_inline_bad_tag_key"
Error: Module output value precondition failed
Invalid tag keys: CTRL-998 has 'review board'. A tag key must start with a
letter or number and contain only letters, numbers, '.', '-', '_' and '~'.
  run "rejects_inline_missing_description"
Error: Module output value precondition failed
Controls without a description: CTRL-998. This rule is on because
require_description is true.
  run "rejects_missing_description"
Error: Module output value precondition failed
Controls without a description: CTRL-001 (CTRL-001-code-review.yaml). This
rule is on because require_description is true.
  run "rejects_missing_required_tag"
Error: Module output value precondition failed
Missing required tags: CTRL-998 has no 'size'.
  run "rejects_null_name"
Error: Module output value precondition failed
Controls with an empty name: CTRL-998.
```

## Rules taken from the Kosli server

Dan asked whether the module enforces anything the server would allow. The server's rules for a control were read from its source and compared.

| Rule | Module | Server |
| --- | --- | --- |
| Identifier's first character | Letter or number | Also `-`, `.`, `_`, `~`. The provider enforces the stricter rule itself, so the module only repeats it. |
| Empty name | Rejected, also a name of only spaces | Accepted on create, rejected on update |
| Identifier longer than 256 characters | Not checked | Rejected |
| Identifiers that differ only in case | **Rejected, new** | The same control |
| Tag key outside the entity-name pattern | **Rejected, new** | Rejected |
| Link value that is not a URL | Not checked | Rejected |
| HTML tags or control characters in name or description | Not checked | Rejected |

Dan chose to add the two marked new. Five runs were written first and failed with a missing expected failure: `rejects_identifiers_that_differ_only_in_case`, `rejects_case_duplicate_file_and_inline`, `rejects_file_bad_tag_key`, `rejects_inline_bad_tag_key` and `rejects_bad_common_tag_key`. The tag key rule also covers `common_tags`.

Two server behaviours could show as a change on every plan, and are for phase 6 to check against a real org. The server trims leading and trailing whitespace from name and description, so a description written with `|` instead of `|-` loses its final newline. It also strips a trailing `/` from a link URL.

## Interface against the spec

| Input in the spec | Type | Default | `variables.tf` |
| --- | --- | --- | --- |
| `controls_dir` | `string` | `null` | Same |
| `controls` | `map(object)` | `{}` | Same |
| `common_tags` | `map(string)` | `{}` | Same |
| `required_tag_keys` | `list(string)` | `[]` | Same |
| `allowed_tag_values` | `map(list(string))` | `{}` | Same |
| `require_filename_prefix` | `bool` | `false` | Same |
| `require_description` | `bool` | `false` | Same |

Outputs: `versions`, `identifiers`, `controls` and `files`, as the spec lists them. Every input except `controls_dir` has `nullable = false`, which the spec does not mention: a null falls back to the default.

## Claude review

| Finding | What was done |
| --- | --- |
| An inline control with `name = null` crashed `trimspace` with a generic error that does not name the control. The old validation had the same fault. | Fixed. Commit `b046e2e` added `rejects_null_name`, which failed with that error and with the provider's `Missing Configuration for Required Attribute`. Commit `4e2cb36` counts a null name as empty and leaves the control out of `for_each`. |
| The comment in `versions.tf` gave "validations reference other input variables" as the reason for the version floor. No validation does that any more. | Reworded in `4e2cb36`. |

## Where this differs from the plan

1. **`optional_rules_default_off` is two runs.** A run has one `controls_dir`, and the plan names two fixtures. They are `filename_prefix_rule_default_off` and `description_rule_default_off`.
2. **The passing run with both rules on uses a third fixture, `rules-met`.** The plan allowed that or a description on the second `valid` file. A loader run asserts that file has no description.
3. **Nine runs beyond the test map:** `rejects_file_empty_name`, `rejects_inline_missing_description`, `tag_rules_default_off`, `rejects_null_name`, and the five under Rules taken from the Kosli server.
4. **The `for_each` filter.** The plan does not mention it. See What changed.
5. **The phase 1 runs have exactly the one edit the plan allows**, the `expect_failures` target. `rejects_null_name` is a new run in the same file.

## What to know for phase 5

- The README's file format section should say: one control per file, the five allowed keys, quote numbers and booleans, and that a bare key such as `y` or `no` is read as a boolean.
- The README should say that an empty or wrong `controls_dir` is rejected, and that an identifier may not be both in a file and inline.
- `docs/spec.md` is now out of date in two places: where the checks run, and the empty directory. It is gitignored, so only the local copy needs the edit.
- A message for a file control reads `CTRL-001 (CTRL-001-blue.yaml)`. An inline control reads `CTRL-998`.
