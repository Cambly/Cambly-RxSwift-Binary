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
<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1280 1100" font-family="-apple-system, system-ui, sans-serif" font-size="13">
  <defs>
    <marker id="arrow" markerWidth="10" markerHeight="10" refX="9" refY="3" orient="auto" markerUnits="strokeWidth">
      <path d="M0,0 L0,6 L9,3 z" fill="#555"/>
    </marker>
    <marker id="arrowGreen" markerWidth="10" markerHeight="10" refX="9" refY="3" orient="auto" markerUnits="strokeWidth">
      <path d="M0,0 L0,6 L9,3 z" fill="#2e7d32"/>
    </marker>
    <marker id="arrowBlue" markerWidth="10" markerHeight="10" refX="9" refY="3" orient="auto" markerUnits="strokeWidth">
      <path d="M0,0 L0,6 L9,3 z" fill="#1565c0"/>
    </marker>
    <style>
      .actor { fill: #fff3e0; stroke: #e65100; stroke-width: 2; }
      .repo  { fill: #e3f2fd; stroke: #1565c0; stroke-width: 2; }
      .ci    { fill: #f3e5f5; stroke: #6a1b9a; stroke-width: 2; }
      .release { fill: #e8f5e9; stroke: #2e7d32; stroke-width: 2; }
      .consumer { fill: #fffde7; stroke: #f57f17; stroke-width: 2; }
      .lbl   { font-weight: 600; }
      .small { font-size: 11px; fill: #555; }
      .mono  { font-family: 'SF Mono', Monaco, monospace; font-size: 11px; fill: #333; }
    </style>
  </defs>

  <!-- Title -->
  <text x="640" y="30" text-anchor="middle" font-size="20" font-weight="700">Cambly-RxSwift-Binary: How the xcframework is built and distributed</text>
  <text x="640" y="52" text-anchor="middle" font-size="13" fill="#666">Key idea: the xcframework is NOT in the git repo — it's built by CI and shipped as a GitHub Release asset</text>

  <!-- ============= STAGE A: Build ============= -->
  <text x="40" y="95" font-size="16" font-weight="700" fill="#6a1b9a">Stage A: Build (run once per version bump)</text>

  <!-- 0. Trigger -->
  <rect class="actor" x="40" y="115" width="220" height="70" rx="6"/>
  <text x="150" y="138" text-anchor="middle" class="lbl">① Maintainer triggers</text>
  <text x="150" y="158" text-anchor="middle" class="mono">gh workflow run</text>
  <text x="150" y="172" text-anchor="middle" class="mono">build-and-release.yml</text>
  <text x="150" y="184" text-anchor="middle" class="small">-f version=6.9.1</text>

  <!-- 1. Checkout wrapper -->
  <rect class="ci" x="320" y="115" width="240" height="70" rx="6"/>
  <text x="440" y="138" text-anchor="middle" class="lbl">② actions/checkout@v4</text>
  <text x="440" y="156" text-anchor="middle" class="small">macos-15 runner spins up</text>
  <text x="440" y="172" text-anchor="middle" class="small">checkout Cambly-RxSwift-Binary</text>
  <text x="440" y="184" text-anchor="middle" class="mono">main branch (Package.swift / Makefile)</text>

  <!-- 2. Clone upstream -->
  <rect class="ci" x="620" y="115" width="240" height="70" rx="6"/>
  <text x="740" y="138" text-anchor="middle" class="lbl">③ Clone upstream RxSwift</text>
  <text x="740" y="156" text-anchor="middle" class="mono">git clone --depth 1 \</text>
  <text x="740" y="172" text-anchor="middle" class="mono">  --branch 6.9.1 \</text>
  <text x="740" y="186" text-anchor="middle" class="mono">  ReactiveX/RxSwift</text>

  <!-- 3. Build device -->
  <rect class="ci" x="920" y="115" width="320" height="70" rx="6"/>
  <text x="1080" y="138" text-anchor="middle" class="lbl">④ xcodebuild archive ×2</text>
  <text x="1080" y="156" text-anchor="middle" class="small">device slice + simulator slice</text>
  <text x="1080" y="172" text-anchor="middle" class="mono">BUILD_LIBRARY_FOR_DISTRIBUTION=YES</text>
  <text x="1080" y="186" text-anchor="middle" class="small">→ two .xcarchive bundles (containing .framework)</text>

  <!-- arrows row 1 -->
  <line x1="260" y1="150" x2="320" y2="150" stroke="#555" stroke-width="2" marker-end="url(#arrow)"/>
  <line x1="560" y1="150" x2="620" y2="150" stroke="#555" stroke-width="2" marker-end="url(#arrow)"/>
  <line x1="860" y1="150" x2="920" y2="150" stroke="#555" stroke-width="2" marker-end="url(#arrow)"/>

  <!-- 4. Create xcframework -->
  <rect class="ci" x="40" y="220" width="280" height="80" rx="6"/>
  <text x="180" y="243" text-anchor="middle" class="lbl">⑤ xcodebuild -create-xcframework</text>
  <text x="180" y="261" text-anchor="middle" class="small">Merge the two .framework slices into</text>
  <text x="180" y="277" text-anchor="middle" class="mono">RxSwift.xcframework/</text>
  <text x="180" y="291" text-anchor="middle" class="small">contains ios-arm64 + ios-arm64_x86_64-simulator</text>

  <!-- 5. zip -->
  <rect class="ci" x="380" y="220" width="200" height="80" rx="6"/>
  <text x="480" y="243" text-anchor="middle" class="lbl">⑥ zip</text>
  <text x="480" y="265" text-anchor="middle" class="mono">RxSwift.xcframework.zip</text>
  <text x="480" y="285" text-anchor="middle" class="small">~1.5 MB</text>

  <!-- 6. compute checksum -->
  <rect class="ci" x="640" y="220" width="280" height="80" rx="6"/>
  <text x="780" y="243" text-anchor="middle" class="lbl">⑦ swift package compute-checksum</text>
  <text x="780" y="263" text-anchor="middle" class="mono">→ sha256: 12d41c0fa3...</text>
  <text x="780" y="285" text-anchor="middle" class="small">written to $GITHUB_OUTPUT for next step</text>

  <!-- 7. patch -->
  <rect class="ci" x="980" y="220" width="260" height="80" rx="6"/>
  <text x="1110" y="243" text-anchor="middle" class="lbl">⑧ patch_package_swift.py</text>
  <text x="1110" y="263" text-anchor="middle" class="small">Rewrites the binaryTarget block:</text>
  <text x="1110" y="277" text-anchor="middle" class="mono">url = ".../6.9.1/...zip"</text>
  <text x="1110" y="291" text-anchor="middle" class="mono">checksum = "12d41c0..."</text>

  <!-- vertical arrow from row 1 -->
  <line x1="1080" y1="185" x2="1080" y2="200" stroke="#555" stroke-width="2"/>
  <line x1="1080" y1="200" x2="180" y2="200" stroke="#555" stroke-width="2"/>
  <line x1="180" y1="200" x2="180" y2="220" stroke="#555" stroke-width="2" marker-end="url(#arrow)"/>

  <!-- arrows row 2 -->
  <line x1="320" y1="260" x2="380" y2="260" stroke="#555" stroke-width="2" marker-end="url(#arrow)"/>
  <line x1="580" y1="260" x2="640" y2="260" stroke="#555" stroke-width="2" marker-end="url(#arrow)"/>
  <line x1="920" y1="260" x2="980" y2="260" stroke="#555" stroke-width="2" marker-end="url(#arrow)"/>

  <!-- 8. commit + push -->
  <rect class="ci" x="40" y="335" width="380" height="80" rx="6"/>
  <text x="230" y="358" text-anchor="middle" class="lbl">⑨ git commit + push (BEFORE step ⑩)</text>
  <text x="230" y="376" text-anchor="middle" class="small">github-actions[bot] commits the patched</text>
  <text x="230" y="390" text-anchor="middle" class="small">Package.swift onto the main branch</text>
  <text x="230" y="406" text-anchor="middle" class="mono">"Update Package.swift to 6.9.1"</text>

  <!-- 9. gh release -->
  <rect class="release" x="460" y="335" width="380" height="80" rx="6"/>
  <text x="650" y="358" text-anchor="middle" class="lbl">⑩ gh release create 6.9.1</text>
  <text x="650" y="378" text-anchor="middle" class="small">Auto-creates tag <tspan class="mono">6.9.1</tspan> at current main HEAD</text>
  <text x="650" y="396" text-anchor="middle" class="small">Uploads RxSwift.xcframework.zip as an asset</text>
  <text x="650" y="412" text-anchor="middle" class="small">Tag now points at the patched commit ✓</text>

  <!-- vertical arrow row2->row3 -->
  <line x1="1110" y1="300" x2="1110" y2="320" stroke="#555" stroke-width="2"/>
  <line x1="1110" y1="320" x2="230" y2="320" stroke="#555" stroke-width="2"/>
  <line x1="230" y1="320" x2="230" y2="335" stroke="#555" stroke-width="2" marker-end="url(#arrow)"/>

  <!-- arrow 9->10 -->
  <line x1="420" y1="375" x2="460" y2="375" stroke="#555" stroke-width="2" marker-end="url(#arrow)"/>

  <!-- end state of stage A -->
  <rect class="release" x="900" y="335" width="340" height="80" rx="6" stroke-dasharray="5,3"/>
  <text x="1070" y="358" text-anchor="middle" class="lbl">✓ Release 6.9.1 ready</text>
  <text x="1070" y="378" text-anchor="middle" class="small">https://github.com/Cambly/Cambly-RxSwift-Binary</text>
  <text x="1070" y="394" text-anchor="middle" class="small">/releases/download/6.9.1/RxSwift.xcframework.zip</text>
  <text x="1070" y="410" text-anchor="middle" class="small">tag 6.9.1 = patched commit (real url + sha)</text>

  <line x1="840" y1="375" x2="900" y2="375" stroke="#2e7d32" stroke-width="2" marker-end="url(#arrowGreen)"/>

  <!-- ============= STAGE B: Consume ============= -->
  <line x1="40" y1="460" x2="1240" y2="460" stroke="#aaa" stroke-dasharray="4,4"/>
  <text x="40" y="490" font-size="16" font-weight="700" fill="#1565c0">Stage B: Consume (every Cambly-Swift build / version bump)</text>

  <!-- B1. Cambly-Swift yml -->
  <rect class="consumer" x="40" y="510" width="280" height="100" rx="6"/>
  <text x="180" y="533" text-anchor="middle" class="lbl">① Cambly-Swift swift_packages.yml</text>
  <text x="180" y="555" text-anchor="middle" class="mono">RxSwift:</text>
  <text x="180" y="571" text-anchor="middle" class="mono">  url: git@.../Cambly-RxSwift-Binary</text>
  <text x="180" y="587" text-anchor="middle" class="mono">  version: 6.9.1</text>
  <text x="180" y="603" text-anchor="middle" class="small">Consumer ymls unchanged (`product: RxSwift` stays)</text>

  <!-- B2. SPM resolve -->
  <rect class="consumer" x="380" y="510" width="280" height="100" rx="6"/>
  <text x="520" y="533" text-anchor="middle" class="lbl">② SwiftPM resolve</text>
  <text x="520" y="551" text-anchor="middle" class="small">git fetch wrapper repo tag 6.9.1 (SSH)</text>
  <text x="520" y="567" text-anchor="middle" class="small">Reads the patched Package.swift</text>
  <text x="520" y="585" text-anchor="middle" class="small">→ binaryTarget(url: "...", checksum: "...")</text>
  <text x="520" y="603" text-anchor="middle" class="small">Writes Package.resolved</text>

  <!-- B3. Download zip -->
  <rect class="consumer" x="720" y="510" width="280" height="100" rx="6"/>
  <text x="860" y="533" text-anchor="middle" class="lbl">③ HTTPS GET zip</text>
  <text x="860" y="555" text-anchor="middle" class="small">SwiftPM downloads the release asset by URL</text>
  <text x="860" y="571" text-anchor="middle" class="small">→ ~1.5 MB / ~5s</text>
  <text x="860" y="591" text-anchor="middle" class="small">Verifies sha256 == checksum locally</text>
  <text x="860" y="605" text-anchor="middle" class="small">Mismatch fails the build (supply-chain check)</text>

  <!-- B4. unzip + use -->
  <rect class="consumer" x="1020" y="510" width="220" height="100" rx="6"/>
  <text x="1130" y="533" text-anchor="middle" class="lbl">④ Unzip + xcodebuild link</text>
  <text x="1130" y="553" text-anchor="middle" class="small">Cached in Xcode SourcePackages/</text>
  <text x="1130" y="569" text-anchor="middle" class="small">Build links RxSwift.framework</text>
  <text x="1130" y="589" text-anchor="middle" class="small">→ 0 RxSwift compile commands</text>
  <text x="1130" y="603" text-anchor="middle" class="small">in the build log (verified)</text>

  <line x1="320" y1="560" x2="380" y2="560" stroke="#1565c0" stroke-width="2" marker-end="url(#arrowBlue)"/>
  <line x1="660" y1="560" x2="720" y2="560" stroke="#1565c0" stroke-width="2" marker-end="url(#arrowBlue)"/>
  <line x1="1000" y1="560" x2="1020" y2="560" stroke="#1565c0" stroke-width="2" marker-end="url(#arrowBlue)"/>

  <!-- ============= Where to find what ============= -->
  <line x1="40" y1="660" x2="1240" y2="660" stroke="#aaa" stroke-dasharray="4,4"/>
  <text x="40" y="690" font-size="16" font-weight="700" fill="#37474f">Where can you find what?</text>

  <!-- repo source -->
  <rect class="repo" x="40" y="710" width="380" height="220" rx="6"/>
  <text x="230" y="735" text-anchor="middle" class="lbl">📁 Repo source code (git)</text>
  <text x="60" y="763" class="mono">Cambly-RxSwift-Binary/</text>
  <text x="80" y="781" class="mono">├── Package.swift</text>
  <text x="100" y="797" class="small" fill="#555">→ contains binaryTarget url + checksum</text>
  <text x="80" y="815" class="mono">├── Makefile</text>
  <text x="100" y="831" class="small" fill="#555">→ describes how to build the xcframework</text>
  <text x="80" y="849" class="mono">├── .github/workflows/build-and-release.yml</text>
  <text x="80" y="865" class="mono">├── .github/scripts/patch_package_swift.py</text>
  <text x="80" y="883" class="mono">├── README.md</text>
  <text x="80" y="901" class="mono">└── .gitignore  (ignores build/)</text>
  <text x="60" y="921" class="small" fill="#c62828">⚠ no *.xcframework / *.zip in git</text>

  <!-- github releases -->
  <rect class="release" x="450" y="710" width="380" height="220" rx="6"/>
  <text x="640" y="735" text-anchor="middle" class="lbl">📦 GitHub Releases (gh release)</text>
  <text x="470" y="763" class="mono">tags/6.9.1/</text>
  <text x="490" y="781" class="mono">└── Assets:</text>
  <text x="510" y="799" class="mono">    └── RxSwift.xcframework.zip</text>
  <text x="530" y="817" class="small" fill="#555">~1.5 MB (ios-arm64 + simulator slice)</text>
  <text x="470" y="845" class="small">⬆ Uploaded by Stage A step ⑩</text>
  <text x="470" y="863" class="small">⬆ Downloaded by Stage B step ③</text>
  <text x="470" y="893" class="small" fill="#555">URL:</text>
  <text x="470" y="909" class="mono" fill="#1565c0">https://github.com/Cambly/Cambly-</text>
  <text x="470" y="923" class="mono" fill="#1565c0">RxSwift-Binary/releases/tag/6.9.1</text>

  <!-- consumer cache -->
  <rect class="consumer" x="860" y="710" width="380" height="220" rx="6"/>
  <text x="1050" y="735" text-anchor="middle" class="lbl">💾 Consumer-side local cache</text>
  <text x="880" y="765" class="mono">~/Library/Developer/Xcode/</text>
  <text x="880" y="781" class="mono">DerivedData/Cambly-*/SourcePackages/</text>
  <text x="900" y="799" class="mono">├── checkouts/</text>
  <text x="920" y="815" class="mono">│   └── Cambly-RxSwift-Binary/</text>
  <text x="940" y="831" class="small" fill="#555">→ git checkout, contains Package.swift</text>
  <text x="900" y="851" class="mono">└── artifacts/</text>
  <text x="920" y="867" class="mono">    └── cambly-rxswift-binary/</text>
  <text x="940" y="883" class="mono">        └── RxSwift.xcframework/</text>
  <text x="940" y="899" class="small" fill="#555">→ unzipped binary downloaded over HTTPS</text>
  <text x="940" y="917" class="small" fill="#2e7d32">✓ This is where you can find the .xcframework!</text>

  <!-- footer note -->
  <rect x="40" y="970" width="1200" height="100" fill="#fafafa" stroke="#ccc" rx="6"/>
  <text x="60" y="998" font-weight="700">Why not just commit the xcframework into the repo?</text>
  <text x="60" y="1020" class="small">1. <tspan font-weight="600">Git is bad at storing large binaries</tspan> — committing a 1.5MB file every version bloats the repo, slowing down clone/fetch over time</text>
  <text x="60" y="1038" class="small">2. <tspan font-weight="600">SwiftPM 5.7+ binaryTarget uses url + checksum by default</tspan> — release assets are the canonical path (FacebookSDK / Singular all use this)</text>
  <text x="60" y="1056" class="small">3. <tspan font-weight="600">Separation of concerns</tspan> — the repo holds only "how to build" (read by humans); products live in releases (consumed by machines), making future audit / rollback cleaner</text>
</svg>

