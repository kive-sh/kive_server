# Public job zips named from version() in the job manifest.
KIVE_GO ?= $(abspath $(CURDIR)/../../kive-go)

.PHONY: zip release release-dry

zip:
	KIVE_GO="$(KIVE_GO)" sh "$(CURDIR)/scripts/public-zip.sh"

release: zip
	sh "$(CURDIR)/scripts/release.sh"

release-dry: zip
	DRY_RUN=1 sh "$(CURDIR)/scripts/release.sh"
