# Phase 1 report: port the module unchanged

Dec 15, 2026 · branch `phase-1-port` · [pull request 4](https://github.com/kosli-dev/terraform-kosli-controls/pull/4)

## Result

Both exit checks pass, with one more run than the plan counts.

- `make check` is green locally on Terraform 1.17.3, and CI is green on 1.10.5 and 1.17.3. Six runs pass: the five from the plan and one added after review.
- `diff` of each ported `.tf` file against the original reports no difference at all, not only no change to the logic.

The module now creates one `kosli_control` per entry in `var.controls`. It reads no files yet.

## Tests first

Commit `f77a4bb` replaced the placeholder with the ported runs and `rejects_empty_name`, before any module code. `terraform test` failed:

```text
tests/module.tftest.hcl... in progress
  run "module_plans_controls"... fail

Warning: Value for undeclared variable

The module under test does not declare a variable named "controls", but it is
declared in run block "module_plans_controls".

(and 3 more similar warnings elsewhere)

Error: Reference to undeclared resource

  on tests/module.tftest.hcl line 40, in run "module_plans_controls":
  40:     condition     = kosli_control.this["CTRL-998"].tags["origin"] == "test-suite"

A managed resource "kosli_control" "this" has not been declared in the root
module.

  run "rejects_disallowed_tag_value"... skip
  run "rejects_missing_required_tag"... skip
  run "rejects_bad_identifier"... skip
  run "rejects_empty_name"... skip
tests/module.tftest.hcl... tearing down
tests/module.tftest.hcl... fail

Failure! 0 passed, 1 failed, 4 skipped.
```

The same error repeats for each of the six assertions. The plan expected the failure to be that `var.controls` does not exist. Terraform reports that only as a warning. The error is the missing resource. The cause is the same.

Commit `4f83961` copied the four files. After it, and after the extra run in `6e34d1e`:

```text
tests/module.tftest.hcl... in progress
  run "module_plans_controls"... pass
  run "required_tag_from_common_tags"... pass
  run "rejects_disallowed_tag_value"... pass
  run "rejects_missing_required_tag"... pass
  run "rejects_bad_identifier"... pass
  run "rejects_empty_name"... pass
tests/module.tftest.hcl... tearing down
tests/module.tftest.hcl... pass

Success! 6 passed, 0 failed.
```

## Diff against the original

`main.tf`, `variables.tf`, `outputs.tf` and `versions.tf` were copied with `cp`. `diff -q` of each against its original printed nothing. The files are byte for byte the same.

Changes to the tests while porting, as the plan lists them:

- The `module { source = "./modules/controls" }` blocks are gone.
- `SDLC-99x` identifiers became `CTRL-99x`.
- `rejects_empty_name` is new. Its name is three spaces, because the check trims first.
- The two catalogue runs were not ported.
- The header comment was rewritten. The original described the catalogue runs.

## Error messages as printed

`expect_failures` cannot assert the text of an error. To read the text, each rejected run was executed once from a temporary copy without its `expect_failures` line. The copy was deleted and is not in the branch. Each run fails on exactly one rule, and each message names the identifier.

| Run | Message |
| --- | --- |
| `rejects_bad_identifier` | Invalid control identifiers: -CTRL-998. An identifier must start with a letter or number and contain only letters, numbers, '.', '-', '_' and '~'. |
| `rejects_empty_name` | Controls with an empty name: CTRL-998. |
| `rejects_missing_required_tag` | Missing required tags: CTRL-998 has no 'size'. |
| `rejects_disallowed_tag_value` | Tag values not allowed: CTRL-998 has colour = 'blue', allowed: red, green. |

Each is printed under `Error: Invalid value for variable`, followed by the line of the validation rule in `variables.tf`.

## Claude review

The first full review ran on this pull request. It raised four points.

| Finding | What was done |
| --- | --- |
| The phase report was missing | It was not written yet when the review ran. This file is it. |
| No test that required keys are checked after `common_tags` are merged | Added `required_tag_from_common_tags` in `6e34d1e`. It is not in the plan's test map. |
| `versions.tf` has a comment that says the feature needs 1.9, next to a 1.10 minimum | Left as copied. See point 2 below. |
| No variable sets `nullable = false`, so a null input crashes a validation with a generic error | Left for a later phase, because it changes the logic. See point 3 below. |

## Where this differs from the plan, and what it leaves open

1. **Six runs, not five.** The extra run came from review. It passed at once, because the behaviour was already there.
2. **`versions.tf` gained a comment.** The plan says to copy `versions.tf` too. Phase 0 had already written it with the same constraints, so the copy only added the original's comment: "Validations reference other input variables, which needs Terraform 1.9 or later." The stated minimum is 1.10, which reads like a mismatch. Phase 5 can reword it when it writes the README.
3. **`var.controls` has no default.** The spec's interface gives it `{}`. The original has none, and this phase copies without edits. Phase 2 needs the default: its runs `loads_yaml_and_yml` and `empty_directory` pass no inline map. The plan's phase 2 work list does not mention it. `nullable = false` on the four variables fits the same change.
4. **The README shows the generated tables already.** `make docs` writes them whenever a variable or an output changes, and the drift check requires it. The stub text above them is unchanged.

## Changed outside this phase

[Pull request 5](https://github.com/kosli-dev/terraform-kosli-controls/pull/5) moved the pull request title check from `ci.yaml` to its own workflow, `pr.yaml`. This departs from the plan, which puts the check in `ci.yaml`. The reason: `ci.yaml` had to run on the `edited` event for the title check, and GitHub sends that event for a changed description too. Editing this pull request's description re-ran every test on an unchanged commit. The check is still named `Validate PR title`.

## What to know for later phases

- The test file sets `test_common_tags`, `test_required_tag_keys` and `test_allowed_tag_values` in a file-level `variables` block. The module does not declare them. Terraform 1.10.5 and 1.17.3 both accept that without a warning.
- `expect_failures = [var.controls]` is the target in all four rejected runs. Phase 4 moves the checks and changes this target.
