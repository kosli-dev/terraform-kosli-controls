# Phase 3 report: check placement spike, then the file checks

Dec 15, 2026 · branch `phase-3-file-checks` · [pull request 7](https://github.com/kosli-dev/terraform-kosli-controls/pull/7)

## Result

Both exit checks pass.

- `make check` is green on Terraform 1.17.3, and all 31 runs pass on 1.10.5 and 1.17.3, locally and in CI.
- Each of the 19 rejected runs in `tests/checks.tftest.hcl` prints exactly one error, and the error names the file. The messages are under Every error message.

Every malformed control file now stops the plan with an error that names it. No file reaches a generic Terraform error.

Two results differ from the spec and the plan, and Dan should know both before phase 4:

1. **The file checks are preconditions on the `controls` output**, not on `kosli_control.this`. The spec's sentence on `lifecycle.precondition` is out of date. See The spike.
2. **`controls_dir` must hold at least one control file.** Dan decided this after phase 2. The spec allowed an empty directory.

## The spike

Commit `81eee8c` added two runs before any check existed: `rejects_unknown_key`, with one bad file beside a good one, and `rejects_when_no_file_is_valid`, with only files that have no identifier. The three placements were then tried in the plan's order, each on 1.10.5 and 1.17.3 with the same result.

| Placement | Both runs pass | Error printed once | Verdict |
| --- | --- | --- | --- |
| 1. `lifecycle.precondition` on `kosli_control.this` | No | No | Rejected |
| 2. `validation` on `var.controls_dir`, reading locals | No | n/a | Not possible |
| 3. `precondition` on the `controls` output | Yes | Yes | **Chosen** |

**Placement 1** has both faults the plan predicted. With only bad files, no instance exists, the precondition never runs, and the plan is accepted:

```text
  run "rejects_unknown_key"... pass
  run "rejects_when_no_file_is_valid"... fail
Error: Missing expected failure
The checkable object, kosli_control.this, was expected to report an error but
did not.
```

With two good files beside one bad file, the same error is printed once per planned control:

```text
Error: Resource precondition failed
  on main.tf line 103, in resource "kosli_control" "this":
Control files with an unknown top-level key: CTRL-002-owner.yaml (owner).
Allowed keys: identifier, name, description, links, tags.
Error: Resource precondition failed
  on main.tf line 103, in resource "kosli_control" "this":
Control files with an unknown top-level key: CTRL-002-owner.yaml (owner).
Allowed keys: identifier, name, description, links, tags.
```

**Placement 2** cannot work. Terraform first requires the condition to mention the variable:

```text
Error: Invalid variable validation condition
The condition for variable "controls_dir" must refer to var.controls_dir in
order to test incoming values.
```

With `var.controls_dir == null ||` in front, it reports a cycle, because the locals are built from the variable being validated:

```text
Error: Cycle:
  local.file_facts (expand)
  local.control_docs (expand)
  local.control_files (expand)
  var.controls_dir (validation)
  local.file_problems (expand)
  local.files_by_identifier (expand)
```

The plan says Terraform allows a validation to read locals from 1.9. That holds only for locals that do not depend on the same variable.

**Placement 3** passes both runs and prints each error once:

```text
Error: Module output value precondition failed
  on outputs.tf line 16, in output "controls":
Control files with an unknown top-level key: CTRL-002-owner.yaml (owner).
Allowed keys: identifier, name, description, links, tags.
```

Two more facts about placement 3 were checked, because a caller does not have to use the output:

- **It runs when the module is a child module and the caller reads none of its outputs.** A temporary caller module with only a `module` block still got the error, on both versions.
- **It adds nothing to state.** An output precondition is not a resource.

The spike used temporary test files and fixtures outside `tests/`. They are deleted.

## Tests first

Commit `502089c` added one fixture directory and one run per check, with `expect_failures` on the chosen placement, before the checks existed. Each run was executed on its own against the phase 2 loader, and all 12 failed:

```text
  run "rejects_duplicate_across_files"... fail
Error: Duplicate object key
Error: Duplicate object key
Error: Missing expected failure
  run "rejects_duplicate_file_and_inline"... fail
Error: Missing expected failure
  run "rejects_empty_directory"... fail
Error: Missing expected failure
  run "rejects_file_that_is_not_a_mapping"... fail
Error: Error in function call
Error: Error in function call
Error: Missing expected failure
  run "rejects_missing_directory"... fail
Error: Missing expected failure
  run "rejects_missing_identifier"... fail
Error: Unsupported attribute
Error: Unsupported attribute
Error: Missing expected failure
  run "rejects_missing_name"... fail
Error: Unsupported attribute
Error: Missing expected failure
  run "rejects_non_string_link"... fail
Error: Missing expected failure
  run "rejects_non_string_tag"... fail
Error: Missing expected failure
  run "rejects_other_wrong_types"... fail
Error: Error in function call
Error: Error in function call
Error: Missing expected failure
  run "rejects_unknown_key"... fail
Error: Missing expected failure
  run "rejects_when_no_file_is_valid"... fail
Error: Unsupported attribute
Error: Unsupported attribute
Error: Unsupported attribute
Error: Unsupported attribute
Error: Missing expected failure
Failure! 0 passed, 12 failed.
```

Commit `7e3ce06` added the checks. Commit `f9bf9c6` split two bundled fixtures after review, which took the 12 runs to 18. Commit `5866024` added a nineteenth, for a file with several YAML documents. After it, on 1.10.5 and 1.17.3:

```text
tests/checks.tftest.hcl... pass      (19 runs)
tests/loader.tftest.hcl... pass      (6 runs)
tests/module.tftest.hcl... pass      (6 runs)

Success! 31 passed, 0 failed.
```

## What the module checks now

Seven preconditions on the `controls` output, and one validation on `controls_dir`. Each message lists every offender, not only the first.

| Check | Catches | Run |
| --- | --- | --- |
| Not a YAML mapping | A list, a file that does not parse, a file with no document, a file with several documents | `rejects_file_that_is_a_list`, `rejects_file_that_does_not_parse`, `rejects_file_with_no_document`, `rejects_file_with_several_documents` |
| Unknown top-level key | Any key other than `identifier`, `name`, `description`, `links`, `tags` | `rejects_unknown_key` |
| No identifier | `identifier` absent, empty of value, or not a string | `rejects_missing_identifier`, `rejects_when_no_file_is_valid` |
| No name | `name` absent, empty of value, or not a string | `rejects_missing_name` |
| A value that is not a string | `description`, any value under `links` or `tags`, and `links` or `tags` that are not mappings | `rejects_non_string_tag`, `rejects_non_string_link`, `rejects_non_string_description`, `rejects_tags_that_are_a_list`, `rejects_links_that_are_a_string`, `rejects_tag_without_value`, `rejects_boolean_tag` |
| Identifier in two files | Names the identifier and both files | `rejects_duplicate_across_files` |
| Identifier in a file and inline | Names the identifier and the file | `rejects_duplicate_file_and_inline` |
| No control files in `controls_dir` | A wrong path, or a directory with no `*.yaml` or `*.yml` at its top level | `rejects_empty_directory`, `rejects_missing_directory` |

How the loader stays total:

- `control_docs` wraps the decode in `try`, so a file that cannot be read or parsed decodes to null.
- `file_facts` works out, per file and without ever failing, whether it is a mapping, its unknown keys, its identifier and name when they are strings, and the paths of its values that are not strings.
- `files_by_identifier` groups file names with `...`, so a duplicate is a list of two names instead of an error.
- `file_problems` holds one list per check.
- Only a file with nothing wrong becomes a control. The resource and the outputs never meet a missing key or a wrong type.

## Every error message

Captured with `terraform test` on a temporary copy of the runs with `expect_failures` removed. The exit check asks for `terraform plan`, but a plan needs a real provider and a token, so the mocked test run stands in for it. The source location lines are cut.

```text
run "rejects_boolean_tag"
Error: Module output value precondition failed
Control files with a value that is not a string: CTRL-001-tag.yaml
(tags.audited). `description` and every value under `links` and `tags` must
be a string, and `links` and `tags` must be mappings. Quote numbers and
booleans: YAML reads an unquoted 1.10 as the number 1.1.

run "rejects_duplicate_across_files"
Error: Module output value precondition failed
Identifiers used by more than one control file: CTRL-001
(CTRL-001-code-review.yaml, CTRL-001-peer-review.yml).

run "rejects_duplicate_file_and_inline"
Error: Module output value precondition failed
Identifiers used by a control file and by the inline `controls` map: CTRL-001
(CTRL-001-code-review.yaml). Keep each control in one place.

run "rejects_empty_directory"
Error: Invalid value for variable
No control files found in controls_dir ("tests/fixtures/empty"). Either the
path is wrong, or the directory has no *.yaml or *.yml file at its top level.
A relative path resolves against the working directory, so pass
"${path.module}/controls". To manage only inline controls, leave controls_dir
unset.

run "rejects_file_that_does_not_parse"
Error: Module output value precondition failed
Control files that are not a YAML mapping: CTRL-001-broken.yaml. Each file
must hold one control as a mapping with the keys identifier, name,
description, links, tags. A file that is empty or does not parse as YAML is
listed here too.

run "rejects_file_that_is_a_list"
Error: Module output value precondition failed
Control files that are not a YAML mapping: CTRL-001-list.yaml. Each file must
hold one control as a mapping with the keys identifier, name, description,
links, tags. A file that is empty or does not parse as YAML is listed here
too.

run "rejects_file_with_no_document"
Error: Module output value precondition failed
Control files that are not a YAML mapping: CTRL-001-comment-only.yaml. Each
file must hold one control as a mapping with the keys identifier, name,
description, links, tags. A file that is empty or does not parse as YAML is
listed here too.

run "rejects_links_that_are_a_string"
Error: Module output value precondition failed
Control files with a value that is not a string: CTRL-001-links.yaml (links).
`description` and every value under `links` and `tags` must be a string, and
`links` and `tags` must be mappings. Quote numbers and booleans: YAML reads
an unquoted 1.10 as the number 1.1.

run "rejects_missing_directory"
Error: Invalid value for variable
No control files found in controls_dir ("tests/fixtures/does-not-exist").
Either the path is wrong, or the directory has no *.yaml or *.yml file at its
top level. A relative path resolves against the working directory, so pass
"${path.module}/controls". To manage only inline controls, leave controls_dir
unset.

run "rejects_missing_identifier"
Error: Module output value precondition failed
Control files without an identifier: CTRL-001-code-review.yaml. Each file
needs a top-level `identifier` that is a string.

run "rejects_missing_name"
Error: Module output value precondition failed
Control files without a name: CTRL-001-code-review.yaml. Each file needs a
top-level `name` that is a string.

run "rejects_non_string_description"
Error: Module output value precondition failed
Control files with a value that is not a string: CTRL-001-description.yaml
(description). `description` and every value under `links` and `tags` must be
a string, and `links` and `tags` must be mappings. Quote numbers and
booleans: YAML reads an unquoted 1.10 as the number 1.1.

run "rejects_non_string_link"
Error: Module output value precondition failed
Control files with a value that is not a string: CTRL-001-code-review.yaml
(links.ticket). `description` and every value under `links` and `tags` must
be a string, and `links` and `tags` must be mappings. Quote numbers and
booleans: YAML reads an unquoted 1.10 as the number 1.1.

run "rejects_non_string_tag"
Error: Module output value precondition failed
Control files with a value that is not a string: CTRL-001-code-review.yaml
(tags.control-id). `description` and every value under `links` and `tags`
must be a string, and `links` and `tags` must be mappings. Quote numbers and
booleans: YAML reads an unquoted 1.10 as the number 1.1.

run "rejects_tag_without_value"
Error: Module output value precondition failed
Control files with a value that is not a string: CTRL-001-tag.yaml
(tags.colour). `description` and every value under `links` and `tags` must be
a string, and `links` and `tags` must be mappings. Quote numbers and
booleans: YAML reads an unquoted 1.10 as the number 1.1.

run "rejects_tags_that_are_a_list"
Error: Module output value precondition failed
Control files with a value that is not a string: CTRL-001-tags.yaml (tags).
`description` and every value under `links` and `tags` must be a string, and
`links` and `tags` must be mappings. Quote numbers and booleans: YAML reads
an unquoted 1.10 as the number 1.1.

run "rejects_unknown_key"
Error: Module output value precondition failed
Control files with an unknown top-level key: CTRL-002-owner.yaml (owner).
Allowed keys: identifier, name, description, links, tags.

run "rejects_when_no_file_is_valid"
Error: Module output value precondition failed
Control files without an identifier: CTRL-001-code-review.yaml,
CTRL-002-sast.yml. Each file needs a top-level `identifier` that is a string.
```

## A file with several documents

Dan asked after the review what a multi-document file does. `yamldecode` refuses a file with more than one document, so the loader treats it as a file that does not parse. Neither control loads, and nothing is dropped silently. A file with one document and a leading `---` loads normally.

Commit `5866024` pins this with `rejects_file_with_several_documents` and says it in the message. The run passed as soon as it was written, because the check already existed. Against the phase 2 loader it fails with `Call to function "yamldecode" failed: on line 2, column 1: unexpected extra content after value.` The message now printed:

```text
Control files that are not a YAML mapping: controls.yaml. Each file must hold
one control as a mapping with the keys identifier, name, description, links,
tags. A file that is empty, does not parse as YAML, or holds several
documents separated by `---` is listed here too: one control per file.
```

The three other messages for this check, under Every error message, were captured before this change and end with the older sentence.

## Claude review

| Finding | What was done |
| --- | --- |
| The `controls` description does not say that an identifier in a file and inline is now an error | Fixed in `f9bf9c6`. The description says it, and the README table is regenerated. |
| `not-a-mapping`, `wrong-types` and `only-bad` bundle several bad cases, so one case could stop being caught while the run still passes | Fixed in `f9bf9c6`. One bad case per fixture and per run. `only-bad` now trips only the identifier check. |

## Where this differs from the plan and the spec

1. **Placement 3, not 1.** The spec's sentence "The file checks run as `lifecycle.precondition` on `kosli_control.this`" is out of date. The spec should say they are preconditions on the `controls` output.
2. **Placement 2 is not a real fallback.** See The spike.
3. **An empty or missing directory is rejected.** The test map's `empty_directory`, 0 controls, became `rejects_empty_directory`. This one check is a `validation` on `controls_dir`, because it needs only the variable. It calls `fileset()` itself for the same reason placement 2 fails.
4. **Eleven runs beyond the test map.** The map lists 8 runs for phase 3. The extra ones cover the directory check (2), a file that is not a mapping (4), and other wrong types (5): a description, `tags` as a list, `links` as a string, a tag with no value, a boolean tag. Without those checks a total loader would have dropped such values silently.
5. **`identifier` and `name` must be strings.** The spec's non-string check covers tags and links only. An unquoted `identifier: 1.10` would otherwise become the control `1.1`.
6. **The duplicate checks are two checks, not one.** A file-and-file clash and a file-and-inline clash get separate messages, so each can say what to do.

## Not covered, on purpose

- **A bare YAML key such as `y` or `no` is still read as a boolean**, so the tag is named `true` or `false`. The checks look at values. Phase 5 documents it in the README.
- **An empty string as identifier or name passes these checks.** Phase 4 moves the identifier pattern and the empty-name check to the merged map, which covers file controls.
- **A directory with one stray YAML file and the real controls elsewhere** passes the directory check. The file checks will usually reject the stray file. Past that, the plan review is the safeguard.

## What to know for phase 4

- The four checks on `var.controls` move to preconditions on the `controls` output. The phase 1 runs then change `expect_failures` from `var.controls` to `output.controls`.
- `local.loadable_files` is identifier to file name for the files that passed. `require_filename_prefix` can read it, but it lists only clean files. To check the prefix on every file, read `local.file_facts`.
- `expect_failures` cannot tell one precondition from another. Keep one bad case per fixture.
- A Terraform 1.10.5 binary was used locally for this phase, downloaded to a scratch directory outside the repo with its checksum verified. CI remains the proof for 1.10.
