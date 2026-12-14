# The terraform ruleset is bundled with tflint, so `tflint --init` is not needed.
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}
