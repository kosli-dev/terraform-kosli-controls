# Every target is read-only and needs no Kosli token. Tests run plan-only
# against a mocked provider. There is no plan or apply target on purpose.

.PHONY: init fmt fmt-check validate lint docs docs-check test check

init:
	terraform init -input=false -backend=false

fmt:
	terraform fmt -recursive

fmt-check:
	terraform fmt -check -diff -recursive

validate:
	terraform validate

lint:
	tflint --recursive --config "$(CURDIR)/.tflint.hcl"

# Rewrites the inputs and outputs tables in README.md.
docs:
	terraform-docs .

# Fails when README.md differs from what `make docs` would write.
docs-check:
	terraform-docs --output-check .

test:
	terraform test

check: fmt-check validate lint docs-check test
