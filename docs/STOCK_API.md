# Stock API 1

Available since 0.5 and retained in the current schema-8 release. Release acceptance is tracked separately; this document is an interface contract, not a native-test receipt. `OldExchange.APIVersion == 1` and its existing wallet read methods are unchanged. The additive namespace is `OldExchange.Stock.APIVersion == 1`.

Register using a normal Modern Hooks queue after `mod_old_exchange`. Dependencies and relative queue order are separate. Optional consumers check the facade and can load without the Exchange. Registration constructs no items and does not access `World`. See the runnable [companion examples](../modder/README.md).

| Method | Return |
| --- | --- |
| `registerProvider(id, {Name, Version})` | `{OK, Code, Field}` |
| `registerOffer(ownerPrefixedID, definition)` | `{OK, Code, Field}` |
| `getCapabilities()` | Detached API version, channels, schema and limits |
| `listDefinitions(provider = null)` | Detached sorted ID/provider/revision/channel/category/price/day metadata |
| `publishOrder(offerID, sourceID, payload = {})` | `{OK, Code, Field}`; publishing reserves, never delivers |
| `getOrderStatus(offerID)` | `{OK, Code, Status}` for a valid ID |
| `getAccessState()` | `{OK, Code, Unlocked, ValidMeeting, NextOpportunity}` |

Registration closes before the first stock/order preparation. Duplicate owners or definitions are refused; nothing replaces an earlier registration. Provider metadata is descriptive, not a load-order or dependency declaration. IDs use lowercase letters, digits, `_`, `-`, `.`; provider IDs are at most 48 bytes. An offer adds exactly one colon and a suffix, at most 97 bytes overall. Paths are lowercase `scripts/items/...` without traversal or an extension.

## Definitions

```squirrel
S.registerProvider("mod_example", {Name="Example Armory", Version="1.0.0"});
S.registerOffer("mod_example:field_axe", {
    Revision=1, Category="weapon", Group="melee", Price=3, MinDay=13,
    Items=[{Script="scripts/items/weapons/example_field_axe",
            ID="weapon.example_field_axe", Count=1}]
});
```

| Field | Contract/default |
| --- | --- |
| `Revision` | Positive integer; default 1. Change it when old saved descriptors no longer reconstruct correctly |
| `Channel` | `rotation` (default) or `order` |
| `Category` | `weapon`, `attachment`, `tool`, `preparation`, `special`; default `special` |
| `Group` | Weapon pool hint `melee`, `ranged`, or default `general`. Other categories use `general` |
| `Price` | 1–8 Tallies, default 1; zero only for an explicitly free order |
| `MinDay` | Earliest collection day, default 13 |
| `Weight` | Rotation weight 1–100, default 5 |
| `Brokers` | Nonempty unique subset of `factor`, `wayfinder`; both by default |
| `DLC` | Required actual capabilities from `Unhold`, `Wildmen`, `Desert`, `Lindwurm`; empty by default |
| `Items` | 1–4 component tables, each exactly `Script`, expected native `ID`, `Count`; at most eight individual items |
| `Limit` | `visit` for rotation; `company_once` is required for orders |
| `Free` | Default false. Zero-price orders require true; rotation cannot be free |
| `Flags` | Optional flat scalar flags, each key prefixed with the provider ID plus `.` |
| `IsEligible(context)` | Optional pure boolean callback; detached day/visit/broker/renown/actual-DLC projection |
| `Configure(item, data)` | Optional pure configuration of the detached item, with detached frozen order payload |

`Adapter="fixed"` is the default. Its constructor and configuration must reconstruct the quoted identity. Arbitrary randomized factories are unsupported; changing values on an ordinary native weapon does not teach that weapon to serialize them. The internal `named` adapter is restricted to the Exchange's inspected native classes and their native serialized roll fields.

Eligibility/configuration callbacks receive no registry object as `this`. They must not mutate the world, consume rewards, insert inventory, load a campaign or spend currency. The busy guard blocks transaction reentry and normal native save/load/start entry points, but trusted mods are not sandboxed. Arbitrary foreign mutations cannot be rolled back by promise.

Preparation freezes component classes/IDs/counts/variants, configured data, native roll fields, public name/icon/details, price and definition revision. Browsing and reload never reconstruct unsold goods. Collection rebuilds and verifies the quoted objects off-stash, records pending intent, inserts exact instances, verifies ownership/configuration, then retires the row/order and charges together. Native F32 fields use enough significant digits to round-trip; integral fields are normalized to their native representation.

## Reliable finite orders

Orders live outside the six rotating slots. Publish from the provider's accepted story outcome. They may wait before first contact and survive later rotations; collection still requires an unlocked, valid broker meeting, capacity, static gates and current eligibility. A future `MinDay` refusal does not destroy the reservation. An identical pending source/canonical payload returns `already_published`; conflicting data returns `conflicting_order`. A purchased definition always returns `purchased` and cannot grant another item.

Statuses are `locked`, `waiting_for_contact`, `available`, `purchased`, `interrupted`, `provider_unavailable`. `available` describes a saved reservation; use `getAccessState()` for the current meeting. A callback fault, reconstruction mismatch or invalidated callback condition quarantines the unsold quote. Pending native intent is never replayed after load. Missing providers or incompatible revisions disable their saved quotes without erasing the account. Purchased custom classes still require their owning mod to load.

`getOrderStatus()` returns `Code="no_campaign"` and `Status="locked"` if the campaign or captured order state changes during its native day read. Static broker and DLC requirements are explained in the Goods row before collection. The provider eligibility callback still runs under the transaction guard when collecting.

`getAccessState()` returns `Code="no_campaign"`, `Unlocked=false`, `ValidMeeting=false` and `NextOpportunity=null` when no campaign is ready or a native getter changes its captured campaign/runtime owner during the read. A stable supported campaign returns `Code="ready"`, even when its meeting is invalid. These are access explanations, not transaction permission. An unexpected native getter failure with the same owner still propagates to the caller.

There is no `OnPurchased` callback inside settlement. Observe saved `purchased` status and advance the provider's own story idempotently. A free company-once order uses the same ownership/duplicate safeguards, records fulfillment, and creates no zero-value financial receipt. No API grants, converts, refunds or spends Tallies for another purpose.

## Bounds and privacy

- 16 providers including the Exchange, 256 definitions, six rotating rows, eight pending orders, 64 company-once definition retirements. Pending plus retired finite claims cannot exceed 64.
- Payloads/flags are flat scalar tables: at most 16 fields and 512 encoded UTF-8 bytes. IDs, not arbitrary growing UUID histories, represent the finite story stages.
- Each complete saved descriptor is at most 1,536 bytes, including display/configuration/framing. A shape within the component-count bounds can still exceed this byte cap and be refused during preparation.
- Schema 8 is one `OE8:` string under `OldExchange01.State` in campaign flags. Bounded job-story IDs, the Dated Field Report target/proof/cleanup fields and Bonded Returns account/job/plan/revision bindings retain the complete accepted context. The 48 KiB cap, eight receipts and four reports remain; the current maximum-account fixture is measured in the release audit. Wallet/order state never lives in external MSU Persistent Data. New campaigns and exact-build reload/rollback are the supported save contract; no earlier-schema migration is provided. `getCapabilities().SaveSchema` reports 8 while Stock API stays 1. Historical measurements below retain their original release scope.
- The frontend receives only a deliberate public projection. Payloads, internal story source IDs and hidden preparation outcomes are excluded. A provider's public tooltip must itself conceal anything its author intends to keep private.

Typical refusal codes include `registry_closed`, `invalid_provider`, `duplicate_provider`, `missing_provider`, `invalid_id`, `duplicate_definition`, `invalid_definition`, `provider_limit`, `definition_limit`, `no_campaign`, `busy`, `unknown_order`, `invalid_source`, `invalid_payload`, `conflicting_order`, `order_limit`, `account_unavailable`, `preparation_failed`. Check `OK`/`Code`; `Field` identifies a registration/configuration problem. Do not parse localized UI messages as an API.

Framework references are the Modern Hooks queuing guide and the MSU Persistent Data documentation. See [Dependencies](DEPENDENCIES.md) for supported versions.

0.6 measurement: the admitted simultaneous-bound quote/report/receipt fixture with all three saved job IDs and a 100-byte accepted dispatch destination uses 40,880 bytes of the unchanged 48 KiB envelope. This is a concrete bound fixture, not a global-maximum or natural-campaign claim.

0.7 measurement: all finite stock/order/receipt/report bounds plus the new job fields produce a largest measured staged account of 43,336 bytes. A separate conservative all-field upper bound is 44,830 bytes below 49,152; production validation and native tag roundtrips cover the named fixtures. API 1 and all caps are unchanged.
