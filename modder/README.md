# Modding Tallies and Measures

The Stock API lets a companion offer goods in the broker's rotation or reserve a one-time order. Tallies and Measures 0.12.1 exposes `OldExchange.Stock.APIVersion == 1`. Its developer source contains the full field, error and save contract in `docs/STOCK_API.md`.

## Try a one-Tally Handaxe

The [Handaxe source](examples/handaxe/scripts/!mods_preload/mod_tallies_handaxe_example.nut) registers a fixed-price order for a vanilla weapon. The add-on itself requires Modern Hooks and MSU and loads quietly if Tallies is absent. Install Tallies to use the order.

Run PowerShell from the folder containing this guide. The example uses installed game assets and its sole file in the ZIP is its preload under `scripts/!mods_preload/`.

```powershell
Compress-Archive -LiteralPath 'examples/handaxe/scripts' -DestinationPath 'mod_tallies_handaxe_example.zip'
```

In your own event, call the example's method after the delivery outcome has settled.

```squirrel
if ("TalliesHandaxeExample" in ::getroottable())
{
    local result = ::TalliesHandaxeExample.recordCompletedDelivery();
    // Handle published, already_published or purchased as an accepted outcome.
}
```

Publishing reserves the order without charging for it. In a valid broker meeting, collect it from **Goods** with one Tally and a free stash slot. The same delivery call preserves a pending order or returns its purchased status. Loading and reloading the companion do not publish an order. To advance your own story after collection, check the saved `getOrderStatus("mod_tallies_handaxe_example:handaxe")` result for `Status == "purchased"` and guard the story transition in your own save.

## Add your own goods

- The [rotating Armory](examples/armory/scripts/!mods_preload/mod_exchange_armory_example.nut) registers a fixed-class axe. Its native parent supplies skills and serialization. A production weapon should have its own artwork.
- The [Sealed Compass order](examples/orders/scripts/!mods_preload/mod_exchange_order_example.nut) binds two Tallies and a saved company-once quote to a configured item. Its private fields survive in the item's native flags and stay out of public tooltips.
- The [optional review fixture](examples/review/scripts/!mods_preload/mod_exchange_review_example.nut) is for explicitly labelled disposable review saves. Its MSU Review page starts disabled and refuses ordinary campaigns and Ironman. Supplied resources and appointments are labelled.

Register in a Modern Hooks queue after `mod_old_exchange`, and check the API and version because that relative order does not make Tallies a requirement. Keep one stable provider ID and offer ID, and publish from your own completed outcome with a stable source ID. A changed definition that cannot reconstruct existing quotes needs a new revision. A provider that's gone or at an incompatible revision leaves a saved quote unavailable. An owned custom item still needs its class installed on load. The example Handaxe uses the vanilla class.

A free claim needs `Channel="order"`, `Limit="company_once"`, `Price=0` and `Free=true`. Capacity and ownership safeguards still apply. Keep eligibility and configuration callbacks pure. Registering or configuring goods must never grant resources or change company state.

From the matching Tallies source root, use the same compatible BBBuilder tools as the normal mod to compile and encrypt an example into a separate ZIP. Replace `handaxe` with `armory`, `orders` or `review` to build those examples and choose a fresh output directory for each.

```powershell
$Tools = 'C:/local/BBBuilder/tools'
python -B tools/build_example.py --example handaxe --tools $Tools --output artifacts/examples/handaxe
```

For provider changes, verify a repeated delivery call, a full stash, a saved order after a cold reload, a completed collection and a missing provider. Verify the exact item class and saved state with the companion installed. The fixture suite exercises the Stock API and production settlement with engine stand-ins.

## Contribute to Tallies itself

The source's `DEVELOPMENT.md` lists the build, offline and browser tools. Change generated item profiles through `tools/catalogue.py` and use its `--check` mode before building. Keep editable artwork and provenance under `assets-source/` and approved runtime exports under `mod/gfx/`. In story changes, keep the situation and dialogue in the story text, and show prices, requirements and effects in the terms.
