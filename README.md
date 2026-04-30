# Cambly-RxSwift-Binary

Prebuilt `.xcframework` distribution of [RxSwift](https://github.com/ReactiveX/RxSwift) for Cambly's iOS apps. The wrapper exists because upstream RxSwift does not ship official xcframeworks; we build them once per version and host as GitHub release assets so consuming apps avoid recompiling RxSwift on every clean build.

Versions track upstream tags exactly (e.g. this repo's tag `6.9.1` corresponds to `ReactiveX/RxSwift@6.9.1`).

## How it works

`Package.swift` declares a `binaryTarget` for the `RxSwift` product, pointing at this repo's GitHub release assets, with a sha256 checksum. SwiftPM consumers add this repo as a dependency and use `RxSwift` as if it were upstream.

Only the `RxSwift` product is published — Cambly's iOS apps do not currently use `RxCocoa`, `RxRelay`, `RxBlocking`, or `RxTest`. If a future need arises, add them by following the "Edge cases" section below.

## Upgrading to a new RxSwift version

The full upgrade involves **two repos**:

### Step 1: cut a new release here

Trigger the **Build and Release xcframeworks** workflow under the Actions tab (or via CLI), passing the new upstream version:

```bash
gh workflow run build-and-release.yml -f version=6.9.2 \
  --repo Cambly/Cambly-RxSwift-Binary
gh run watch --repo Cambly/Cambly-RxSwift-Binary
```

The workflow (~10-15 min):
- Clones `ReactiveX/RxSwift` at the given tag
- Builds `RxSwift` for iOS device + iOS simulator with `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`
- Bundles into `RxSwift.xcframework`, zips it
- Uploads the zip as a new GitHub release
- Patches `Package.swift` with new url + sha256, commits, pushes

### Step 2: bump the version pin in consuming app repo

In `Cambly/Cambly-Swift`, edit `project_files/swift_packages.yml`:

```diff
 RxSwift:
   url: git@github.com:Cambly/Cambly-RxSwift-Binary
-  version: 6.9.1
+  version: 6.9.2
```

Then regenerate + resolve + build to verify:

```bash
./update.sh --skip-resolve-packages
xcodebuild -resolvePackageDependencies -workspace Cambly.xcworkspace -scheme "Cambly Production"
xcodebuild -disableAutomaticPackageResolution -workspace Cambly.xcworkspace \
  -scheme "Cambly Production" -destination 'generic/platform=iOS Simulator' build
```

Open a normal PR — the only changes should be the one yml line + auto-updated `Package.resolved` files.

### Edge cases

| Situation | What to do |
|---|---|
| Need to add a new product (e.g. `RxCocoa`) | Add a new `.binaryTarget` and `.library` in `Package.swift`; add the product name to Makefile `PRODUCTS`; add `<NAME>_SHA` env var in the workflow + `SHAS` dict in `patch_package_swift.py`; re-run the workflow |
| Upstream removes a product | Remove from `Package.swift`, Makefile `PRODUCTS`, workflow env vars, and `patch_package_swift.py` `SHAS`; remove any consumer references in Cambly-Swift |
| Major version (e.g. 7.x) with API/ABI changes | Application code in Cambly-Swift may need updates — same as a source-based upgrade |
| Upstream renames a scheme (rare) | Workflow will fail at `xcodebuild archive`; run `make all VERSION=X.Y.Z` locally and use `xcodebuild -list` to find the real scheme name; fix Makefile `PRODUCTS` |
| `BUILD_LIBRARY_FOR_DISTRIBUTION=YES` fails to compile | Rare. Falls back to per-Xcode-version slicing (similar to MOB-185 Realm); requires restructuring this repo |

## Manual release fallback

If GitHub Actions is unavailable:

```bash
make all VERSION=6.9.2
# Outputs build/artifacts/RxSwift.xcframework.zip
# Manually:
gh release create 6.9.2 build/artifacts/RxSwift.xcframework.zip
# Read sha256 from `make checksums VERSION=6.9.2` output, edit Package.swift by hand,
# git commit, git push, git tag 6.9.2, git push --tags
```

<img width="1000" height="1000" alt="cambly-rxswift-binary-flow-en" src="https://github.com/user-attachments/assets/82a289bf-0cda-464f-bf9e-371cf2bfb82a" />
