# Phase 0 report: bootstrap the repo and CI

Dec 14, 2026 · branch `phase-0-bootstrap` · [pull request 1](https://github.com/kosli-dev/terraform-kosli-controls/pull/1)

## Result

Both exit checks pass.

- CI is green on the pull request, on Terraform 1.10.5 and 1.17.3.
- A scratch commit with a badly formatted file turned CI red. It is reverted, and CI is green again.

The repo has no module code yet: `main.tf`, `variables.tf` and `outputs.tf` are empty.

## Before this phase

[Pull request 2](https://github.com/kosli-dev/terraform-kosli-controls/pull/2) added Claude review on pull requests and on demand, and merged first. It was not in the plan. [Pull request 3](https://github.com/kosli-dev/terraform-kosli-controls/pull/3) then changed the follow-up review to write one summary comment. This branch was rebased onto `main` and force-pushed after each of the two, at Dan's request. The commit SHAs in this report are the ones after the rebase. The CI run linked under Red CI on bad formatting ran on the commit before the rebase.

## Not done, and who does it

- **Branch protection on `main` is not set.** It is an org admin step. The check names to require are `Format, validate, lint, docs`, `Test (Terraform 1.10.x)`, `Test (Terraform latest)` and `Validate PR title`.
- **The repo is internal, not public.** The plan's phase 0 ends with a public repo. It goes public before phase 7.
- **Customer Success admin rights on the repo** were not checked in this phase.

## Decision on open point 1

Decided by Dan: `docs/spec.md` and `docs/implementation-plan.md` are gitignored. They exist only locally. Fixtures will use invented identifiers and `example.com` links.

## Tool versions

| Tool | CI resolved | Local | How CI picks it |
| --- | --- | --- | --- |
| Terraform, minimum | 1.10.5 | not installed | `1.10.x` in the test matrix |
| Terraform, latest | 1.17.3 | 1.17.3 | `latest` |
| `kosli-dev/kosli` provider | 0.14.2 | 0.14.2 | newest that satisfies `>= 0.14` |
| tflint | 0.66.0 | 0.66.0 | pinned in `ci.yaml` |
| tflint `terraform` ruleset | 0.17.0, bundled | 0.17.0, bundled | comes with tflint |
| terraform-docs | 0.25.1 | 0.25.1 | pinned in `ci.yaml`, sha256 checked |

Actions, pinned by commit SHA: `actions/checkout` v7.0.1, `hashicorp/setup-terraform` v4.0.1, `terraform-linters/setup-tflint` v6.3.2, `amannn/action-semantic-pull-request` v6.1.4. The first, second and fourth use the same SHAs as `terraform-provider-kosli`.

## Tests first

The placeholder run was written before any other file, exactly as the plan words it, with `condition = true`. `terraform test` failed:

```text
Error: Invalid assert expression

  on tests/module.tftest.hcl line 12, in run "placeholder":
  12:     condition     = true

The condition expression must refer to at least one object from elsewhere in
the configuration, or else its result would not be checking anything.
```

This is a problem in the plan, not a missing file. See the first point under Where this differs from the plan. With the condition changed and `versions.tf` in place, on both Terraform versions in CI:

```text
tests/module.tftest.hcl... in progress
  run "placeholder"... pass
tests/module.tftest.hcl... tearing down
tests/module.tftest.hcl... pass

Success! 1 passed, 0 failed.
```

## Red CI on bad formatting

Commit `21e70b6` added `scratch.tf` with bad indentation. [Run 49326117417](https://github.com/kosli-dev/terraform-kosli-controls/actions/runs/49326117417) failed in the job `Format, validate, lint, docs`:

```text
terraform fmt -check -diff -recursive
scratch.tf
--- old/scratch.tf
+++ new/scratch.tf
@@ -1,3 +1,3 @@
 locals {
-    scratch   =    "badly formatted"
+  scratch = "badly formatted"
 }
make: *** [Makefile:13: fmt-check] Error 3
```

Commit `bdbae1b` reverts it. Both commits stay in the branch history. A squash merge leaves neither on `main`.

## Review fix

The Claude follow-up review on this pull request found one problem. The step that prints the Terraform and provider versions ran after the tests, so a failing test run printed no versions. Commit `cd17470` moves the step to before the tests.

## Where this differs from the plan

1. **A run cannot assert a literal `true`.** Terraform rejects a condition that refers to nothing. The placeholder asserts `path.root != ""` instead. It is always true and passes on 1.10.5 and 1.17.3. Phase 1 replaces the run.
2. **`.terraform.lock.hcl` is gitignored.** The source `.gitignore` does not ignore it, because that repo is a root configuration. A module does not pin provider versions for its callers. A side effect: CI always resolves the newest provider that satisfies `>= 0.14`, so a new provider release can change a CI result with no commit here.
3. **The title check re-runs every job.** The plan puts the pull request title check in `ci.yaml`. It needs the `edited` trigger to see a changed title, and that trigger applies to the whole workflow. Editing the title or the description therefore re-runs the tests too, which takes about 15 seconds. Skipping the other jobs on `edited` is unsafe: a skipped required check counts as passed.
4. **No path filter on the workflow.** `terraform-provider-kosli` ignores some paths. Here every job can become a required check, and a required check that never runs blocks the pull request.
5. **The plan's opening says the repo does not exist yet.** It does, with one commit. Nothing else followed from this.

## What to know for later phases

- `make init` runs `terraform init -backend=false`. `make check` runs `fmt-check`, `validate`, `lint`, `docs-check` and `test`.
- `make lint` runs tflint with `--recursive`, so `examples/basic` is linted from phase 5 without a Makefile change.
- The terraform-docs version is stated in two places: the range in `.terraform-docs.yml` and the pinned version with its sha256 in `ci.yaml`. A bump changes both.
- Nothing updates the pinned actions automatically. `terraform-provider-kosli` uses Dependabot for that. The plan does not ask for it here.
- tflint's recommended preset did not report the `kosli` provider as unused, although no resource uses it yet.
