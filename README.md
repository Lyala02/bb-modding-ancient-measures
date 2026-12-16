# Tallies and Measures 0.12.1

A hidden trade network offers work, saved goods, field reports and armor refitting. Follow **The Sealed Account** when it appears. Once introduced, **Meet broker** opens business near a broker; **Exchange ledger** keeps your account and current obligation available while travelling.

The Factor and Wayfinder have distinct voices and offers. Inspect goods or work before confirming: terms, statistics, deadlines and costs remain available. Tallies belong to this campaign's account.

Read the [complete illustrated player guide](docs/wiki/README.md) for all eleven work briefs, broker stories, 24 custom item profiles, stock, preparations, services and integrations. Normal gameplay downloads are on Releases.

## Install

Place the intact normal gameplay ZIP in Battle Brothers' `data` folder. Keep one version of this mod and remove older duplicate copies.

- **Required:** Modern Hooks >=0.6.0 and MSU >=1.9.0.
- **Optional:** The Survey Book parcel uses Narrative Expansion, Dynamic Character Dossier and Tallies. Collect it under **Goods** at a broker meeting. Tallies works without sibling mods.
- Armor attachments/refitting require a supported native DLC capability; see [Dependencies](docs/DEPENDENCIES.md).
- Agent Bridge and development/test packages are not player dependencies.

The current four-mod smoke used Battle Brothers **1.5.2.3 with all official DLC**, Modern Hooks **0.7.0** and MSU **1.9.0**. It covered a fresh campaign, broker access, a paid refit and cold reload. Other DLC and overhaul combinations need their own checks.

## Saves

Start a fresh campaign. Back up saves with their exact package set. Upgrades from an older package and mid-campaign removal are unsupported; rollback means restoring both the matching save and packages. Accounts are separate between campaigns.

## Current package

[build.py](tools/build.py) writes `mod_old_exchange_0_12_1.zip`. The save prefix is `OE8:` and the cap is 48 KiB. See [Stock API](docs/STOCK_API.md) for the `mod_old_exchange` interface.

See the [current release notes](release/0.12.1-notes.md) and [changelog](CHANGELOG.md).

Controlled scenarios do not establish natural earning, pacing, long-term balance or complete catalogue coverage. For a bug report, include game/mod/framework versions, reproduction steps and a relevant log excerpt. A screenshot helps with layout problems; a save needs its matching package set. Remove personal information before sharing.

## Contributing

Start with the [modder guide](modder/README.md) to build a Stock API companion or contribute a change. [Development](DEVELOPMENT.md) covers builds and tests from a checkout or source ZIP. See [Architecture](ARCHITECTURE.md) for the module map and [Stock API 1](docs/STOCK_API.md) for optional integrations.
