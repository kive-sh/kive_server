variable "IMAGE_REGISTRY" {
  default = "ghcr.io/kive-sh"
}

variable "PLATFORMS" {
  default = "linux/amd64"
}

variable "KIVE_SOURCE_IMAGE" {
  default = "ghcr.io/kive-sh/kive:latest"
}

variable "IMAGE_VERSION" {
  default = "1.0.0"
}

group "default" {
  targets = ["kive-server"]
}

target "kive-server" {
  context    = "."
  dockerfile = "Containerfile"
  args = {
    KIVE_SOURCE_IMAGE = KIVE_SOURCE_IMAGE
  }
  tags = [
    "${IMAGE_REGISTRY}/kive-server:${IMAGE_VERSION}",
    "${IMAGE_REGISTRY}/kive-server:latest",
  ]
  platforms = split(",", PLATFORMS)
}