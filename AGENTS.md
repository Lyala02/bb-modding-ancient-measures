# Maintaining Tallies and Measures

Start with [Development](DEVELOPMENT.md) and [Architecture](ARCHITECTURE.md). Use the [modder guide](modder/README.md) for Stock API examples and the [player guide](docs/wiki/README.md) for gameplay.

- Keep the OE8 save envelope, campaign ownership key, class IDs and public API/Stock API 1 compatible. Keep balances, receipts, pending intents and finite claims together in campaign state. Unknown effects remain blocked without replay.
- Preserve exact campaign/epoch/flags ownership and one-job-per-visit admission. Prices and destinations come from saved quotes. A stale UI key cannot authorize payment or transfer.
- Edit the generator for generated item profiles. Preserve source art and hashes. Use plain story prose and put costs, rules and restrictions in terms and tooltips.
- Use the documented tests and keep their scope explicit. Keep local extracts, logs, saves and credentials outside source distributions.
