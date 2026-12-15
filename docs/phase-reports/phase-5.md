# Phase 5 report: example, README, release tooling

Dec 15, 2026 · branch `phase-5-release-ready` · [pull request 10](https://github.com/kosli-dev/terraform-kosli-controls/pull/10)

## Result

Two of the three exit checks pass. The third needs Dan's eyes.

- **`make init check` is green in a fresh clone.** The branch was cloned to a scratch directory and the command run there: 49 runs pass. CI is green on Terraform 1.10.5 and 1.17.3.
- **The terraform-docs drift check passes, and every variable and output has a description.**
- **"The README reads correctly on GitHub" is not checked by me.** The Markdown is plain GitHub Markdown with tables, fenced code and one alert block in the example's README. Dan should look at the rendered page on the pull request.

The repo could now be tagged. Nothing is tagged.

## Tests first

Commit `b604829` added `tests/examples.tftest.hcl` before the example existed. `terraform init` failed, and so did the run:

```text
Error: Unreadable module directory

The directory  could not be read for module "example_basic" at
tests/examples.tftest.hcl:12.

Error: Module not installed

  on tests/examples.tftest.hcl line 12, in run "example_basic":
This module is not yet installed. Run "terraform init" to install all modules
required by this configuration.
```

Commit `8baf122` added `examples/basic`. After it, on 1.10.5 and 1.17.3:

```text
tests/examples.tftest.hcl... in progress
  run "example_basic"... pass
tests/examples.tftest.hcl... pass

Success! 49 passed, 0 failed.
```

## What was added

| Item | Commit | Notes |
| --- | --- | --- |
| `examples/basic` | `8baf122` | One module call, three control files, outputs and a short README. Both optional rules are on. |
| `README.md` | `c6490f3` | The plan's sections in the plan's order, plus Inline controls and Testing your own catalogue. |
| `CHANGELOG.md` | `c6490f3` | One `0.1.0` entry, with no date. |
| `.github/workflows/release.yaml` | `9617b4c`, `cbcbe98` | Checks, then the GitHub release. |
| `workflow_call` on `ci.yaml` | `9617b4c` | So the release workflow runs the same checks as a pull request. |

## The spec's Work to publish, steps 2 to 6

| Step | Closed by |
| --- | --- |
| 2. Move the module code, its README and its module-direct tests | `edf1d8b`, pull request 4, for the code and the tests. `c6490f3` for the README, which is rewritten, not moved. |
| 3. Add the file loader, the new checks and the two optional rules | `0a14171`, pull request 6, the loader. `5021edc`, pull request 7, the file checks. `22df92b`, pull request 8, the rules on every control and the two optional rules. |
| 4. Add tests against a mocked provider | The same three pull requests. Fixtures with one `.yaml` and one `.yml` control: pull request 6. A rejected plan for a duplicate across two files, an unknown key, an unquoted numeric tag and a missing name: pull request 7. A file name without its prefix: pull request 8. |
| 5. Add `examples/basic` with three YAML controls | `8baf122` |
| 6. Add CI on pull requests | `6407528`, pull request 1, phase 0. It also runs tflint and the terraform-docs drift check, on two Terraform versions. |

Steps 1, 7 and 8 are outside this phase: the repo exists, and the tag, the registry and the docs link are phases 7 and 8.

## Claude review

| Finding | What was done |
| --- | --- |
| `v*` also matches a prerelease tag such as `v0.2.0-rc.1`, which would become the latest release on GitHub | Fixed in `cbcbe98`. A tag with a hyphen is created with `--prerelease`. |

## Where this differs from the plan

1. **The release is created with `gh release create`, not with the action the reporter module uses.** The plan says to take the shape from `terraform-aws-kosli-reporter`, which uses `softprops/action-gh-release`. The trigger and the generated notes are the same. The `gh` command is on the runner already and needs only the job's own token, so there is no third-party action holding write access.
2. **The release workflow calls `ci.yaml` instead of running `make check`.** The result is the same checks, on both Terraform versions, without a second copy of the tool setup.
3. **No `workflow_dispatch` trigger.** The reporter has one. A release without a tag has nothing to release.
4. **The README has two sections the plan does not list:** Inline controls, and Testing your own catalogue. The test snippet in the second was run against `examples/basic` on both Terraform versions.
5. **"Switching" keeps the spec's six steps** with "you" in place of the customer. No customer is named.

## Not verified

- **The release workflow has never run.** It starts only on a `v*` tag, and no tag is pushed before phase 7. Its YAML parses, the shell lines were run locally under `set -eu` with the `gh` call replaced by `echo`, and the review read it. The first real run is the `v0.1.0` tag.
- **The README's claims about Kosli itself come from the module this one was ported from**, not from a test here: that a change to tags creates no new control version, and that an archived identifier is reused by unarchiving and `terraform import`. Phase 6 runs against a real org and can confirm both.

## What to know for phases 6 and 7

- **The README shows `version = "0.1.0"`**, which does not exist until phase 7. The "under construction" note is removed. If the repo goes public before the tag, the usage example points at a version that is not there yet.
- **`CHANGELOG.md` has no date on `0.1.0`.** Add one when tagging, or leave it: the GitHub release carries the date.
- **`examples/basic` uses `source = "../.."`.** For check A in phase 6, copy the directory and change the source to the git commit, as the plan says.
- **Two server behaviours from the phase 4 report are still to check in phase 6:** the server trims whitespace from name and description, and strips a trailing `/` from link URLs. Either could show as a change on a second plan.
- **Still not done by anyone:** branch protection on `main`, and making the repo public.
