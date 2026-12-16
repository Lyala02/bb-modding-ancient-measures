# Tallies and Measures architecture

The runtime retains the **Old Exchange** name in file paths, IDs and APIs. It owns the campaign wallet, broker visits, stock, jobs and refitting. Modern Hooks wires native callbacks and MSU owns settings and the screen connection.

| Production path | Responsibility |
| --- | --- |
| `mod/old_exchange/core.nut`, `codec.nut`, `store.nut` | Plain campaign rules and limits, byte encoding, guarded save writes and load recovery |
| `mod/old_exchange/catalogue.nut`, `stock_builtin.nut`, `stock.nut`, `stock_market.nut` | Native templates, curated stock, provider registration, finite orders and purchase settlement |
| `mod/old_exchange/native.nut`, `stock_native.nut`, `io_guard.nut` | Native object reads, item creation, route probes and unsafe effect boundaries |
| `mod/old_exchange/service.nut`, `refit.nut` | Detached broker views, purchase/work admission and precise transfer between two stash armors |
| `mod/old_exchange/bonded.nut`, `field_report.nut`, `events.nut`, `hooks.nut` | Sealed deliveries, reporting, event discovery and campaign callbacks |
| `mod/old_exchange/ui.nut`, `mod/ui/mods/old_exchange/` | Menu ownership, backend connection and Goods/Work/Ledger presentation |
| `tools/catalogue.py`, `catalogue/0.5.json`, `assets-source/` | Profiles and their generator, editable art and provenance |

## Save and transaction boundaries

`World.Flags["OldExchange01.State"]` contains an `OE8:` plain-data envelope capped at 48 KiB. It records balance, receipts, reports, visit and job identity, sold state, finite order quotes and pending native intent. Campaign flags own progress and money. MSU owns settings. The checkout supports a fresh campaign and same-build restore.

A purchase starts from saved price, current context and exact preflight. The account commits pending intent before the native action. When the effect is verified, payment and completion settle together. A verified rollback leaves the balance unchanged. Ambiguous effects block new transactions and stay blocked on reload. UI and API reads expose detached data and hold no authority to buy or refit.

Refitting uses exact armor and attachment references, with short-lived tokens bound to the current stash and visit. It verifies both original objects and their new bookkeeping. Rotating stock setup supplies the appointment when native attachment capability is present. The old visit predicate also serves the legacy no-Stock fixture path, so scheduling conclusions need the active producer.

## Optional integrations

Clients use the read-only `::OldExchange` facade and the [Stock API 1 contract](docs/STOCK_API.md). Providers register before world preparation, publish a bounded finite order after a valid story outcome, then react to saved purchased status outside transaction settlement. An unavailable provider leaves its saved reservation and the campaign wallet intact. The game archive has the complete standalone broker path.
