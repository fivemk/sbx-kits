# Builds and publishes every kit. The publish workflow drives this file:
#
#   docker buildx bake mixins --push   # per-architecture mixin images
#
# Adding a kit under kits/<name>/ (descriptor kits/<name>/<name>.yaml) only
# needs the name added to MIXINS

variable "REGISTRY" {
  default = "ghcr.io/fivemk/sbx"
}

# Tag for this build, normally the full commit SHA.
variable "TAG" {
  default = "dev"
}

variable "T3SHELL_VERSION" {
  default = ""
}

variable "LATEST" {
  default = false
}

variable "MIXINS_ARCH" {
  default = ""
}

variable "MIXINS" {
  default = [
    "antigravity-brain",
    "github-clone",
    "t3code-mixin",
    "t3code-userdata",
    "toolkit",
    "vite-plus",
  ]
}

group "default" {
  targets = ["t3shell", "mixins"]
}

group "mixins" {
  targets = MIXINS
}

target "_kit" {
  pull     = true
  no-cache = true
  attest   = ["type=provenance,disabled=true"]
}

target "mixin" {
  inherits   = ["_kit"]
  name       = kit
  matrix     = { kit = MIXINS }
  context    = "kits/${kit}"
  dockerfile = "${kit}.yaml"
  platforms  = MIXINS_ARCH != "" ? ["linux/${MIXINS_ARCH}"] : []
  tags       = ["${REGISTRY}/${kit}:${TAG}${MIXINS_ARCH != "" ? "-${MIXINS_ARCH}" : ""}"]
}

# Built for both platforms in one invocation so the derived package
# declarations stay consistent across architectures.
target "t3shell" {
  inherits   = ["_kit"]
  context    = "kits/t3shell"
  dockerfile = "t3shell.yaml"
  platforms  = ["linux/amd64", "linux/arm64"]
  tags = concat(
    ["${REGISTRY}/t3shell:${TAG}"],
    T3SHELL_VERSION != "" ? ["${REGISTRY}/t3shell:${T3SHELL_VERSION}"] : [],
    LATEST ? ["${REGISTRY}/t3shell:latest"] : [],
  )
}
