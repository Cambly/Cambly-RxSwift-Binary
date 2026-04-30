# Builds RxSwift products from upstream source as xcframeworks suitable for
# distribution via SwiftPM binaryTarget. Used by .github/workflows/build-and-release.yml
# but can also be invoked locally as a fallback.

VERSION ?=
# Default to SSH so local devs behind HTTPS proxies can clone. CI runners override
# to HTTPS via `make all UPSTREAM_REPO=https://github.com/ReactiveX/RxSwift.git`.
UPSTREAM_REPO ?= git@github.com:ReactiveX/RxSwift.git
PRODUCTS := RxSwift
BUILD_DIR := build
# Lazy `=` so `make clean` doesn't require VERSION at parse time.
WORK_DIR = $(BUILD_DIR)/RxSwift-$(VERSION)
ARTIFACTS_DIR := $(BUILD_DIR)/artifacts

.PHONY: all clean clone build-xcframeworks zip checksums release

all: build-xcframeworks zip checksums

clean:
	rm -rf $(BUILD_DIR)

clone:
	@test -n "$(VERSION)" || { echo "❌ VERSION is required, e.g. make all VERSION=6.9.1"; exit 1; }
	mkdir -p $(BUILD_DIR)
	test -d $(WORK_DIR) || git clone --depth 1 --branch $(VERSION) $(UPSTREAM_REPO) $(WORK_DIR)

build-xcframeworks: clone
	mkdir -p $(ARTIFACTS_DIR)
	@for product in $(PRODUCTS); do \
	  echo "🔨 Building $$product for iOS device + simulator..."; \
	  xcodebuild archive \
	    -project $(WORK_DIR)/Rx.xcodeproj \
	    -scheme $$product \
	    -destination "generic/platform=iOS" \
	    -archivePath $(BUILD_DIR)/$$product-iOS-device.xcarchive \
	    SKIP_INSTALL=NO \
	    BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
	    -quiet || exit 1; \
	  xcodebuild archive \
	    -project $(WORK_DIR)/Rx.xcodeproj \
	    -scheme $$product \
	    -destination "generic/platform=iOS Simulator" \
	    -archivePath $(BUILD_DIR)/$$product-iOS-sim.xcarchive \
	    SKIP_INSTALL=NO \
	    BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
	    -quiet || exit 1; \
	  echo "📦 Creating $$product.xcframework..."; \
	  rm -rf $(ARTIFACTS_DIR)/$$product.xcframework; \
	  xcodebuild -create-xcframework \
	    -framework $(BUILD_DIR)/$$product-iOS-device.xcarchive/Products/Library/Frameworks/$$product.framework \
	    -framework $(BUILD_DIR)/$$product-iOS-sim.xcarchive/Products/Library/Frameworks/$$product.framework \
	    -output $(ARTIFACTS_DIR)/$$product.xcframework || exit 1; \
	done

zip: build-xcframeworks
	@cd $(ARTIFACTS_DIR) && for product in $(PRODUCTS); do \
	  echo "🗜  Zipping $$product.xcframework..."; \
	  rm -f $$product.xcframework.zip; \
	  zip -qry $$product.xcframework.zip $$product.xcframework; \
	done

checksums: zip
	@echo ""
	@echo "=== sha256 checksums ==="
	@cd $(ARTIFACTS_DIR) && for product in $(PRODUCTS); do \
	  sha=$$(swift package compute-checksum $$product.xcframework.zip); \
	  echo "$$product: $$sha"; \
	done

# Convenience target for manual release. CI uses build-and-release.yml directly.
release: clean all
	@echo "Now upload $(ARTIFACTS_DIR)/*.xcframework.zip to GitHub release $(VERSION)"
	@echo "and update Package.swift checksums by hand, then commit + tag."
