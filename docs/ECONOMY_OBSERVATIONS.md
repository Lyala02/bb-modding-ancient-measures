# Read-only natural visit observations

The recorder binds the supplied normal-build manifest and ZIP to the current **OE8 / API 1** source. This developer tool gathers data for natural visit reviews.

`tests/agent_bridge/economy_observer.nut` reads the saved account and current day. Its export excludes names, paths and private order contents. Start with a baseline before the first broker visit, then record arrivals, purchases, passed stock, failed work and recovery through ordinary play. Record any supplied prerequisites so analysis can distinguish fixtures from natural campaign activity.

Use Python with `-B`. Replace these generic build paths with the existing manifest and matching normal ZIP for the current source. Supply the global `--manifest` option before the subcommand on every invocation:

```powershell
$manifest = 'artifacts/build/current-normal/manifest.json'
$package = 'artifacts/build/current-normal/mod_old_exchange_0_12_1.zip'
python -B tools/economy_observations.py --manifest $manifest init --campaign anonymous-run --package $package --journal artifacts/economy/run.json
python -B tools/economy_observations.py --manifest $manifest record --journal artifacts/economy/run.json --input artifacts/economy/observation.json
python -B tools/economy_observations.py --manifest $manifest analyze --journal artifacts/economy/run.json --output artifacts/economy/summary.json
# Set BB_SQ to an existing compatible Squirrel executable for the focused suite.
python -B tests/economy_observations_test.py
```

Each observation has exact fields `schema=1`, anonymous `id`, `parent` (previous observation ID; null only for the baseline), matching `campaign`, `checkpoint_sha256`, `evidence_sha256`, `event`, `provenance`, the exported `snapshot`, `decisions`, `activities` and `travel_days`. See the validator's bounded enums rather than adding free-form notes. `event` is `snapshot`, `visit_opened` or `missed_meeting`. Provenance records `origin` (`native_export`/`fixture`/`unknown`), `calendar` (`native`/`accelerated`/`unknown`), `visit_selection` (`none`/`native_scheduler`/`supplied`/`unknown`) and explicit `setup` labels. Empty decision/activity lists and zero travel days are valid. Keep private prose/logs separately, referenced only by their SHA256.

The journal verifies every normal ZIP payload and current runtime hashes at creation. Its manifest binding normalizes CRLF to LF. Each command requires the current manifest. Subsequent imports require identical runtime/manifest/observer/recorder bindings. Imports are bounded to 64 KiB; journals to 512 rows and 1 MiB. Exact duplicate IDs are ignored; conflicts, gaps, reused visit proofs, damaged wallets and unknown fields are refused. For rollback, set `parent` to the retained observation corresponding to the loaded checkpoint; `analyze --head <id>` follows one lineage and never pools branches. Fixture/unknown provenance remains tainted along that lineage. Repeated annotations of one saved offer do not add purchases.

The summary exposes hashes and numeric trajectories. `three_visit_observation_floor_met` only identifies enough untainted, operator-labelled observations; `natural_balance_accepted` always remains false. Review provenance and ordinary earning/spending through zero, saving toward 4/5-Tally designs, useful/pass stock, failure/recovery, travel/missed meetings and vanilla/NE scheduling before proposing changes.
