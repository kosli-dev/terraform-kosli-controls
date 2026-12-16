# Phase 6 report: real-org checks

Dec 16, 2026 · branch `phase-6-real-org-checks` · [pull request 13](https://github.com/kosli-dev/terraform-kosli-controls/pull/13)

## Result

- **Check A, a fresh apply, passed.** Dan ran it against a sandbox Kosli org with the module at commit `f586d46` and Terraform 1.17.3. The only change to the module files since then is the provider floor, raised to `>= 0.15` in `a5e02fc`.
- **Check B, the no-changes switch, was not run.** No catalogue is applied from an in-repo copy of the module, so there is no existing state to compare.

## Check A in detail

| Step | Provider | Result |
| --- | --- | --- |
| Apply the three controls of `examples/basic`, then plan | 0.14.2 | Created. Plan: `No changes`. |
| Two-paragraph descriptions in the Kosli UI | 0.14.2 | Shown as two paragraphs. |
| Edit a description and a tag, apply, then plan | 0.14.2 | Updated in place, version 1 to 2. Plan: `No changes`. |
| Change only a tag, apply | 0.14.2 | Updated in place, version unchanged. |
| A description that ends in a newline and a link that ends in `/` | 0.14.2 | **Apply failed**: "Provider produced inconsistent result after apply". |
| The same values, and a name with a space at each end, apply, then plan | 0.15.0 | Applied. Plan: `No changes`. |

The failure is a provider bug: Kosli trims those values, and provider 0.14 copied the trimmed value into state. It is [issue 359](https://github.com/kosli-dev/terraform-provider-kosli/issues/359) in the provider repo, fixed in provider 0.15.0. The module now requires that version and its README describes how Kosli stores these values ([pull request 12](https://github.com/kosli-dev/terraform-kosli-controls/pull/12)).

With a local build of the fix, before its release, two more things were seen: an edit made in the Kosli UI shows as drift in the next plan, and an update that changes only trimmed characters leaves the control version unchanged.

## Not checked

- The three `examples/basic` controls were created on provider 0.14.2. A fresh create of them on 0.15.0 was not run. The create on 0.15 that was run used a local build of the fix, on a fourth and a fifth control.
- A link with capitals in the host, and `description: ""`.

## Where the plan was wrong

- **Check B assumed an existing catalogue running on an in-repo copy.** There is none, so the check and the README section on switching were dropped.
- **The plan set the provider floor at 0.14.** Check A showed that 0.14 cannot apply an ordinary YAML description written with `|`.
- **The plan says the public repo requirement is met by earlier phases.** The repo is still internal. Making it public is a step for phase 7.
