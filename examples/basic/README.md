# Basic example

Three controls, each in its own YAML file under `controls/`, and one module call in `main.tf`.

The example shows:

- a description of several paragraphs, written with `|-`
- links
- a numeric tag value in quotes, so that `"1.10"` stays `1.10`
- tag rules: every control needs a `lifecycle` tag with one of three values
- both optional rules switched on: each file name starts with its identifier, and each control has a description

## Run it

Set `KOSLI_API_TOKEN` and `KOSLI_ORG`, then:

```shell
terraform init
terraform plan
```

The plan creates `CTRL-001`, `CTRL-002` and `CTRL-003`.

In your own configuration, replace `source = "../.."` with the registry address and a version, as the comment in `main.tf` shows.

> [!WARNING]
> `terraform apply` creates the three controls in your Kosli org. `terraform destroy` archives them, and an archived identifier stays taken. Use a sandbox org, or identifiers you will never want.
