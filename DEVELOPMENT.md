# Developing Tallies and Measures 0.12.1

Extract the source ZIP or use a checkout. Run commands from its root. A source build needs no Git history. Read [Architecture](ARCHITECTURE.md) for the module map, [Dependencies](docs/DEPENDENCIES.md) for inputs and [Stock API](docs/STOCK_API.md) for provider contracts.

## Build the gameplay ZIP

Use your licensed Battle Brothers `data` folder, with Modern Hooks and MSU available as local ZIPs for framework-dependent checks. Supply BBBuilder's `sq.exe`, `bbsq.exe` and `nutcracker.exe`. The current release ZIP was reproduced using Miniforge CPython **3.13.12**, zlib **1.3.1** and the compatible BBBuilder tools.

```powershell
$Python = 'C:/local/python.exe'
$Tools = 'C:/local/BBBuilder/tools'
$GameData = 'C:/local/Battle Brothers/data'
& $Python -B tools/extract_reference.py --game-data $GameData --tools $Tools
& $Python -B tools/build.py --tools $Tools --output artifacts/build-local
```

The extraction reads local archives and writes ignored `artifacts/reference`. The build writes `mod_old_exchange_0_12_1.zip` and a runtime/source manifest. Use a fresh output directory for each run. These tools operate locally without installing mods or launching Battle Brothers.

## Test locally

```powershell
& $Python -B tools/catalogue.py --check
& $Python -B tools/static_check.py
& $Python -B tools/wiki_check.py
& $Python -B tests/build_input_fence.py --output artifacts/build-fence-local
& $Python -B tools/validate.py --tools $Tools --output artifacts/validation/offline-local
$env:BB_SQ = Join-Path $Tools 'sq.exe'
& $Python -B tests/economy_observations_test.py
```

The offline checks exercise production controllers and verified native item, stash and serializer code with explicit test fixtures. Squirrel can return zero after an error. Each runner requires its expected completion marker.

For browser checks, provide local Node, a Playwright module folder and its Chromium executable. Both examples use the same installed UI art and production frontend. The first is the current overall UI/controller suite. The second measures plate, icon and label geometry across scales.

```powershell
$Node = 'C:/local/node.exe'
$Playwright = 'C:/local/node_modules/playwright'
$Chromium = 'C:/local/chrome.exe'
& $Python -B tools/browser.py --tools $Tools --game-data $GameData --node $Node --playwright-module $Playwright --browser $Chromium --suite minimal_ui_010.js --output artifacts/validation/browser-local
& $Python -B tools/browser.py --tools $Tools --game-data $GameData --node $Node --playwright-module $Playwright --browser $Chromium --suite button_alignment.js --output artifacts/validation/buttons-local
& $Python -B tools/audit.py --redesign --offline artifacts/validation/offline-local --browser artifacts/validation/browser-local --build artifacts/build-local --tools $Tools --output artifacts/validation/package-local
```

Use the package audit only with reports from the same source. The build-input fence tests refusal if a build's source changes. The audit inspects private copies of compiled scripts and archive membership. Browser and offline results have separate scope from engine and campaign acceptance.

## Edit content and art

Use the [modder guide](modder/README.md) to build a Stock API companion. Change item profiles through `tools/catalogue.py` and regenerate. Check parity before building. Keep approved exports under `mod/gfx`. Editable inputs and provenance are under `assets-source`. For art-only geometry checks, install Pillow and run `python -B tests/art_geometry.py`. Pillow 13.0.0 does not reproduce the original Narrowblade PNG, so exact regeneration requires matching the exporter environment and comparing the recorded hashes. See [wiki packaging](docs/WIKI_RELEASE_FORMAT.md) for the illustrated guide.
