# Working rules for Claude Code

This repo is a public Terraform module, published on the Terraform Registry as
`kosli-dev/controls/kosli`. It manages Kosli controls with the `kosli-dev/kosli`
provider. The plan and the spec are `docs/implementation-plan.md` and
`docs/spec.md`. Both are gitignored on purpose and exist only locally. So are
the phase reports in `docs/phase-reports/`.

## Never

- Never run `terraform apply`, `destroy`, `import` or any `terraform state`
  command. `fmt`, `validate`, `test` and `plan` are fine.
- Never push to `main`, never force-push, never merge a pull request, never
  push a tag, never publish to the registry. Pushing a phase or feature branch
  to `origin` and opening a pull request is allowed. Dan reviews and merges.
- Never print or commit `KOSLI_API_TOKEN` or any other token.
- Never name a customer in this repo. It is public. This covers code,
  fixtures, commit messages and pull requests. Fixtures use
  invented identifiers such as `CTRL-001` and `example.com` links.
- Never commit `docs/spec.md`, `docs/implementation-plan.md` or anything in
  `docs/phase-reports/`.

## Always

- Run `make check` before every commit. It runs fmt, validate, tflint, the
  terraform-docs drift check and the tests, and needs no token. Run `make init`
  once first.
- Write the test first. Add the `run` block and its fixture, run
  `terraform test`, see it fail, then write the code. The phase report records
  the failing output and the passing output.
- Keep tests plan-only against `mock_provider "kosli" {}`. CI has no Kosli
  token and must not need one.
- Give every variable and output a description, then run `make docs`. The
  registry and terraform-docs build the README tables from them.
- Work in phases from the plan. One branch and one pull request per phase.
  Stop at the end of each phase. Do not start the next one.
- End each phase with `docs/phase-reports/phase-N.md`. It stays local. Put
  what a reviewer needs in the pull request description: the failing and the
  passing test output, what was not checked, and where the plan was wrong.
- Give pull requests a Conventional Commits title with a lowercase subject,
  for example `feat: load controls from yaml files`. CI checks it.
- Pin GitHub Actions by commit SHA, with the version in a trailing comment.
- Where the plan or the spec looks wrong, follow it where possible and write
  the problem into the phase report.

## Layout

Module files sit at the repo root: `main.tf`, `variables.tf`, `outputs.tf`,
`versions.tf`. There is no `modules/` directory. Tests are in `tests/`, with
fixtures in `tests/fixtures/`. The module supports Terraform 1.10 and later,
and CI tests on 1.10 and on the latest release, so do not use a language
feature newer than 1.10.
