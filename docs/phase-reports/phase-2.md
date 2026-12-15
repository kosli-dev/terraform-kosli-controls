# Phase 2 report: file loader, happy path

Dec 15, 2026 · branch `phase-2-loader` · [pull request 6](https://github.com/kosli-dev/terraform-kosli-controls/pull/6)

## Result

Both exit checks pass.

- `make check` is green locally on Terraform 1.17.3. Phase 1's six runs pass untouched, and `tests/module.tftest.hcl` has no change.
- CI is green on Terraform 1.10.5. The brace glob `*.{yaml,yml}`, `endswith` and the rest of the loader work on the stated minimum.

The module now reads control files from `controls_dir` and merges them with the inline map. It checks nothing about a file's content yet.

## One thing to decide before phase 3

**A misspelled `controls_dir` plans every file-loaded control for removal.** `fileset()` returns an empty set for a directory that does not exist. It raises no error. Removal archives a control in Kosli, and an archived identifier stays taken. The Claude review raised this, and it is right. Confirmed on 1.17.3:

```text
> fileset("tests/fixtures/nope", "*.{yaml,yml}")
toset([])
```

The plan and the spec both say an empty directory gives zero controls, and the run `empty_directory` pins that. So this phase leaves the behaviour as specified. Two ways to close the gap, for Dan to choose:

1. **Reject a path that is not a directory, and keep an empty directory valid.** Terraform has no function that tests for a directory. `fileexists()` returns false for a missing path and raises an error for a directory, so `!can(fileexists(var.controls_dir))` is true only for a directory. This works on 1.17.3. It relies on behaviour that is not documented as a contract, and CI would have to prove it on 1.10.
2. **Reject a directory with no control files.** This is simple and documented, but it changes `empty_directory` from zero controls to a rejected plan, which departs from the spec.

Either one is a `validation` on `var.controls_dir`, which is also one of the three placements the phase 3 spike tries. Phase 3 is the natural place for it.

## Tests first

Commit `af99fba` added the fixtures and `tests/loader.tftest.hcl` before any loader code. `terraform test` failed:

```text
tests/loader.tftest.hcl... in progress
  run "loads_yaml_and_yml"... fail

Warning: Value for undeclared variable

The module under test does not declare a variable named "controls_dir", but
it is declared in run block "loads_yaml_and_yml".

Error: No value for required variable

  on variables.tf line 1:

The module under test for run block "loads_yaml_and_yml" has a required
variable "controls" with no set value.

  run "ignores_subdirectories"... skip
  run "inline_only"... skip
  run "merges_files_and_inline"... skip
  run "empty_directory"... skip
  run "outputs_controls_and_files"... skip
  run "null_inputs_use_defaults"... skip
tests/loader.tftest.hcl... fail
tests/module.tftest.hcl... pass

Failure! 6 passed, 1 failed, 6 skipped.
```

Commit `0f5a029` added the loader, the variable and the outputs. After it, on 1.10.5 and 1.17.3:

```text
tests/loader.tftest.hcl... in progress
  run "loads_yaml_and_yml"... pass
  run "ignores_subdirectories"... pass
  run "inline_only"... pass
  run "merges_files_and_inline"... pass
  run "empty_directory"... pass
  run "outputs_controls_and_files"... pass
  run "null_inputs_use_defaults"... pass
tests/loader.tftest.hcl... pass
tests/module.tftest.hcl... in progress
  run "module_plans_controls"... pass
  run "required_tag_from_common_tags"... pass
  run "rejects_disallowed_tag_value"... pass
  run "rejects_missing_required_tag"... pass
  run "rejects_bad_identifier"... pass
  run "rejects_empty_name"... pass
tests/module.tftest.hcl... pass

Success! 13 passed, 0 failed.
```

## What a malformed file does at this stage

The plan asks what a duplicate identifier and a file without `identifier` do now. Each case was run once against a temporary fixture, which was then deleted. Phase 3 replaces every row.

| Case | What happens today |
| --- | --- |
| Same identifier in two files | Rejected. `Error: Duplicate object key`: "Two different items produced the key "CTRL-001" in this 'for' expression." It is printed twice, once for the loader and once for the `files` output. It names neither file. |
| Same identifier in a file and inline | **Accepted.** The inline control wins silently, and the `files` output still lists the file. The plan expected a generic error here. There is none. |
| File without `identifier` | Rejected. `Error: Unsupported attribute`: "This object does not have an attribute named "identifier"." Printed twice. It does not name the file. |
| File without `name` | Rejected. `Error: Unsupported attribute`: "This object does not have an attribute named "name"." It does not name the file. |
| Unquoted `control-id: 1.10` | **Accepted and changed.** The value becomes the string `1.1`. A map of a number and a string converts to strings without an error. |
| A mix of number and boolean tag values | Rejected. `Error: Invalid function argument`: "cannot convert object to map of any single type." |

One more YAML fact found on the way, which no later phase covers: **a bare tag key `y`, `n`, `yes`, `no`, `on` or `off` is read as a boolean.** `y: 1` loads as a tag named `true`. The spec's check for non-string values looks at values, not keys, so it will not catch this. Quoting the key avoids it. Phase 5 should put it in the README's file format section.

## Claude review

The full review raised four points.

| Finding | What was done |
| --- | --- |
| File controls skip the four checks on `var.controls`: identifier pattern, empty name, required keys, allowed values | Planned. This is open point 3 in the plan, and phase 4 moves the checks to the merged map, with a test for each on a file-loaded control. |
| A misspelled `controls_dir` gives an empty plan | Not changed here. See One thing to decide before phase 3. |
| The phase report was missing | It was not written yet when the review ran. This file is it. |
| Unquoted numeric tags are rewritten | Planned for phase 3: `rejects_non_string_tag` and `rejects_non_string_link`. |

## Where this differs from the plan

1. **Six runs from the test map, not seven.** The plan says "the seven phase 2 runs from the test map". The map has eight rows for phase 2 but six run names, because `loads_yaml_and_yml` covers three rows. All six are there.
2. **A seventh run that is not in the map: `null_inputs_use_defaults`.** It covers the next point.
3. **`controls` gets a default of `{}`, and four inputs get `nullable = false`.** The plan's work list has neither. The default is in the spec's interface table, and the file-only runs cannot pass without it. `nullable = false` came from the review of pull request 4: a null input crashed a validation with a generic error. A null now falls back to the default. `controls_dir` stays nullable, because null is its meaningful default.
4. **The `controls` output holds each control as written, without `common_tags`.** The spec calls it "the merged, checked map" and does not say which. A catalogue test wants to see what the files say, and `common_tags` is the caller's own input. A run pins this.
5. **The loader has one case per extension, as the plan asks, and both cases call `yamldecode`.** It reads as a repeat. It is there so that another format adds one case.

## What to know for later phases

- Locals: `control_files` (the file names), `control_docs` (file name to decoded document), `file_controls` (identifier to control) and `controls` (the merged map).
- `merge({}, try(doc.links, null))` gives an empty map for a missing key and for a key with no value, because `merge` skips a null argument. `tomap` then makes the shape match an inline control.
- `local.controls` is an object, not a map, when file and inline controls are mixed. `for_each` and the outputs accept both.
- Test paths such as `tests/fixtures/valid` are relative to the repo root, where `terraform test` runs.
- `tests/fixtures/empty/` holds a `.gitkeep`. The glob does not match it.
