# Tallies and Measures wiki

Version 0.12.1

Tallies and Measures adds the Old Exchange: two travelling brokers, a separate currency, small assignments, equipment and practical services. Earn Tallies through work and spend them at a broker meeting. The Exchange adds alternatives to ordinary shopping without replacing crowns, contracts or native equipment.

![Two matched wooden Tallies](assets/tallies.png)

## Contents

- [Installation and compatibility](#installation-and-compatibility)
- [Finding the Old Exchange](#finding-the-old-exchange)
- [Meetings and the interface](#meetings-and-the-interface)
- [Tallies and the account](#tallies-and-the-account)
- [Assignments](#assignments)
- [All eleven work briefs](#all-eleven-work-briefs)
- [Broker stories](#broker-stories)
- [Goods and orders](#goods-and-orders)
- [Weapons](#weapons)
- [Armor attachments](#armor-attachments)
- [Tools](#tools)
- [Preparations](#preparations)
- [Native stock and supply bundles](#native-stock-and-supply-bundles)
- [Information and armor refitting](#information-and-armor-refitting)
- [Integrations and settings](#integrations-and-settings)
- [Common questions](#common-questions)
- [Images and source reference](#images-and-source-reference)

## Installation and compatibility

Place `mod_old_exchange_0_12_1.zip` intact in the game's `data` directory. Keep a single version of the gameplay ZIP.

Required frameworks are **Modern Hooks 0.6.0 or newer** and **MSU 1.9.0 or newer**. Standalone legacy Script Hooks is not required. Start a **new campaign** with the intended mod set; saves belong to the exact build and mod set that created them. Removing this mod from a campaign with its custom items or account is unsupported.

Tallies works by itself with the two frameworks. Narrative Expansion, Character Dossier and Company Profile are optional. Native DLC-dependent stock appears only when the corresponding DLC is installed. Overhaul compatibility is not promised.

## Finding the Old Exchange

The opening event, **The Sealed Account**, becomes eligible from day 10. Travel on a road within three world-map tiles of a living, friendly settlement, with no active contract. It is an event opportunity, so reaching day 10 does not force it to appear immediately.

A wounded courier asks your company to guard his ledger. Accepting earns **3 Tallies**. Declining leaves another opportunity no earlier than seven days later. The first broker can become eligible three days after accepting the courier's request, under the same road, settlement and contract conditions.

The Factor and the Wayfinder alternate meetings, starting with the Factor. A meeting lasts **five days**; the next can become eligible **18 days after the previous meeting opened**. Event scheduling can make the actual arrival later.

| Broker | Portrait | Character |
| --- | --- | --- |
| The Factor | ![The Factor at his ledger](assets/factor.png) | Accounts, unpaid claims and settled equipment |
| The Wayfinder | ![The Wayfinder with a road report](assets/wayfinder.png) | Routes, deliveries and dated information |

## Meetings and the interface

Use **Meet broker** near the named meeting settlement. Trading requires staying within three world-map tiles of that living, friendly town and arriving before the meeting expires. Leaving the area does not erase your balance or accepted assignment.

The screen separates **Goods**, **Work** and the **Ledger**. Goods can be inspected before purchase. Work shows an in-world request followed by separately labelled **Terms** containing the objective, deadline and reward. Confirmation is the point at which you accept the job or purchase. Opening an inspection, browsing or cancelling does not spend Tallies or advance work.

The Ledger travels with you. It records your balance, lifetime earned and spent totals, recent transactions, purchased reports and the current assignment. A specific refusal explains a missing requirement, such as distance, inventory room or an unavailable target. The broker's departure ends trading at that meeting; it does not erase an accepted delivery's town contacts.

## Tallies and the account

Tallies are a company account, rather than loose inventory objects. The courier provides 3; ordinary assignments provide 1 or 2. The balance is shared across both brokers in the same campaign. There is no crown exchange, interest, passive income, repeatable conversation payment or transfer to another campaign.

Purchases spend the quoted number of Tallies after the parcel or service is successfully delivered. Failed construction or a fully recovered failed delivery is not charged. If an interrupted transaction cannot be resolved confidently, the account can require review and stop further payments to prevent duplicated items or currency.

The Ledger retains the **eight most recent financial receipts** and **four most recent purchased reports**. Lifetime totals remain even when old receipt details roll off. Work occupies one shared assignment slot: accepting one job uses that meeting's opportunity even if it is completed, abandoned or failed before the broker leaves.

## Assignments

Choose at most **one assignment per meeting**, with at most one unfinished assignment at a time. Unavailable routes and targets are omitted or explained. Accepting work is optional. Assignment rewards are Tallies, not crowns.

| Family | What completes it | Reward | Time from acceptance |
| --- | --- | --- | --- |
| Claims recovery | Defeat the exact marked escort and recover its papers | 2 Tallies | 7 days |
| Sealed dispatch | Enter the named destination town | 1 Tally | 7 days |
| Check the Camp | See the specified camp occupied, then enter the original return town | 2 Tallies | 7 days |
| Collection, send onward | Enter the pickup town and let its contact dispatch the goods | 1 Tally | 10 days |
| Collection, carry back | Pick up the exact Sealed Case, then enter the original town carrying it | 2 Tallies | 10 days |

**Finish before the displayed deadline day.** The deadline day itself is already late. A seven-day job accepted on day 20 must finish before day 27. A ten-day collection accepted that day must finish before day 30.

### Claims recovery

Finish any active native contract before accepting a recovery. The Exchange creates a marked brigand escort for the accepted job. Defeat that exact group before the deadline; unrelated brigands and ordinary loot do not count. The stolen papers are recovered automatically, without an inventory item or a return trip. Payment follows the successful resolved battle. Losing the fight, letting any target troops escape, abandonment or expiry does not pay.

The escort strengthens with campaign age: **four Bandit Thugs before day 40; three Thugs and two Bandit Raiders on days 40–99; two Thugs and four Raiders from day 100**. Its reachable spawn tile is four to seven world-map tiles from the company, outside the immediate settlement area. This is not an unlimited source of work: the one-assignment rule still applies.

### Sealed dispatch

Enter the named living, friendly settlement before the deadline. The selected destination is four to eighteen world-map tiles from the meeting town and must have an admitted route. The message and payment are handled automatically when its town screen opens; merely standing beside it is insufficient. There is no physical message item and no required stash slot. A destroyed or hostile destination invalidates the job. No return trip to the broker is required.

### Check the Camp

This is a scouting assignment, not an extermination contract. It uses an existing, already mapped ordinary bandit camp that is occupied but not currently in sight when the quote is prepared. Suitable camps are six to fourteen world-map tiles from the meeting town and must have an admitted route. The assignment does not create a camp, reveal a hidden one or improve its loot.

Finish any active native contract before accepting this assignment. After accepting, approach close enough for the company to see that **the exact camp is occupied**. The Ledger records the observation date. Then enter the original return town before the deadline for automatic payment. Scouting alone pays nothing, and standing beside the town does not submit the report. The return contact remains after the five-day broker meeting ends. A changed or invalid target can prevent completion; clearing unrelated camps cannot replace the required observation.

### Collection and the Sealed Case

The Factor calls this **Collect the Shipment**; the Wayfinder calls it **A Shipment Left Behind**. Both offer the same two plans. Choose the plan when accepting; it is not a second assignment.

**Send it onward:** enter the pickup town. Its contact sends the shipment to the Exchange and pays **1 Tally** automatically. You carry no item and need no free inventory slot.

**Bring it back yourself:** enter the pickup town with **one free inventory slot**. The contact gives you the Sealed Case automatically. Bring that same case back and open the original town's screen before the deadline. It is removed and you receive **2 Tallies**. Pickup alone pays nothing. With a full stash, make room and enter the pickup town again while there is still time.

![The wooden Sealed Case with cord and red wax](assets/sealed-case.png)

The Sealed Case is a quest container tied to that company's accepted assignment. It has no combat stats, cannot be equipped, sold or used, and does not drop as loot. Discarding or losing it fails the carry plan; another case cannot substitute for it. Failure, expiry and abandonment close the assignment without payment and remove the matching case when cleanup can be verified. Duplicate or uncertain cases can require review rather than another reward.

Collection contacts remain after the broker leaves. Both towns must remain valid; the selected pickup is four to eighteen world-map tiles away, with a reachable route. Use the named towns in your Ledger rather than assuming the next broker is the return contact.

### Failure and review

Work that fails, expires or is abandoned is unpaid. Its recorded outcome remains visible. A closed job does not restore the assignment opportunity already used at that meeting.

An **interrupted** or **review required** state means the mod cannot safely tell whether an inventory or world operation completed. Further payment is stopped rather than replayed. Preserve the save and the game's log for a bug report. Starting a new campaign does not inherit the old company's account.

## All eleven work briefs

These are narrative variants of the four assignment families, not eleven separate job systems. Each broker alternates its recovery and dispatch briefs across its own meetings.

| Brief | Broker | Family | Story and result |
| --- | --- | --- | --- |
| Stolen Pay Records | Factor | Recovery | Recover the stolen book needed to check workers' wages. Success returns the payment records. |
| The Missing Wage Book | Factor | Recovery | Recover winter wage records while the unpaid laborers wait. Success lets the crew collect its winter pay. |
| Stolen Cargo Papers | Wayfinder | Recovery | Recover ownership papers before waiting carters settle competing claims themselves. Success releases the held cargo. |
| Proof of Delivery | Wayfinder | Recovery | Recover signed papers stolen from returning carters. Success proves the cargo was delivered. |
| A Duplicate Receipt | Factor | Dispatch | Warn a clerk about two bills for one delivery. Success gets the second receipt checked. |
| A Double Charge | Factor | Dispatch | Deliver a correction for a load charged twice. Success removes the extra charge. |
| A Closed Crossing | Wayfinder | Dispatch | Warn a contact that the ford is washed out. Success lets carters choose another road. |
| A New Address | Wayfinder | Dispatch | Correct a clerk who keeps sending letters to an empty house. Success directs future letters to the family. |
| Check the Camp | Either meeting | Verification | Bring back a dated report of a mapped brigand camp's occupation. Success gives the carters current information. |
| Collect the Shipment | Factor | Collection | Retrieve paid-for iron fittings from a storehouse, using either onward dispatch or personal return. |
| A Shipment Left Behind | Wayfinder | Collection | Get a carter's abandoned shipment moving again, using the same two plans. |

## Broker stories

Each broker has one three-meeting conversation under **Work**. **Listen**, **Go on** and the final choice advance it only when explicitly acknowledged, at most once per meeting. Reopening the screen does not skip a scene. Conversations neither use the assignment opportunity nor grant Tallies, equipment or stat bonuses.

The middle scene can refer to your completed or failed work. Your final choice is remembered. The following descriptions reveal the outcomes.

### Unpaid Wages

A laborer and his crew unloaded wagons, but their foreman disappeared with the payment unresolved. The Factor finds witnesses to the work but no record of who took the money. At the final meeting, **Back their claim** puts your name beside a request that the merchant pay the crew directly despite the missing signature. **Leave it open** keeps the investigation pending. The recommendation is not a promise that the men are paid immediately.

### The Old Ford

A carter relied on an old road report, lost time at a flooded ford, and challenges the Wayfinder over its date. She accepts that she should have made the age clear. At the final meeting, **Send a correction** circulates a dated warning through her contacts. **Have her go** sends her to the named drivers herself. Neither recovers the carter's lost journey, but both change how the warning is carried.

## Goods and orders

Each meeting has up to **six rotating Goods rows**. Information and armor refitting appear in **Work** when the broker can offer those services.

The rotating selection aims to include melee equipment, ranged equipment, an attachment, a preparation, a tool and another attachment or special item. Actual rows depend on day, DLC and eligible definitions; unavailable categories can be filled from the remaining pool. Definitions are selected without duplicates in that meeting. The primary melee row avoids repeating the previous primary offer when alternatives exist. A new meeting refreshes stock; reopening the screen or reloading the same meeting does not reroll it.

One purchase retires that row for the meeting. Every item below is one unit per purchase except the four Exchange preparations, which come in pairs. Prices are in Tallies. **Earliest day is eligibility, not a guarantee that an item appears that day.**

Reserved parcels from companion mods appear first in **Goods**, ahead of the broker's rotating stock. A parcel can wait for you before you meet the Exchange and remains reserved across meetings. Collection requires an eligible meeting, inventory room and any quoted price. The account supports up to eight pending reservations and 64 combined pending and collected reservations. Each reserved parcel can be collected once per campaign. Reservations from missing companion mods become unavailable.

## Weapons

These twelve weapons are fixed specialist alternatives. They do not randomly roll named stats. The listed penetration is the item's standard attack value; native special attacks can differ. Crossbow Mastery raises the native crossbow attack to 70% penetration. Equipment Fatigue reduces maximum Fatigue while carried in an equipped slot; attack Fatigue is a separate cost. Native skill costs, mastery, cover, ammunition and combat rules otherwise apply.

The weapon **Range** below is its item range. Bows derive Quick Shot at one tile less and Aimed Shot at that range, with native Bow Mastery and elevation adjustments. It is not a promise that every attack can target that distance.

### Factor's Narrowblade

![Factor's Narrowblade inventory icon](assets/narrowblade.png)

**3 Tallies; day 13 onward; one weapon.** Damage 35–40; armor damage 80%; penetration 25%; equipment Fatigue -5; range 1; durability 56.

Slash has 25% armor penetration, five percentage points above the native arming sword. Lower damage and a lighter equipment penalty are the tradeoff.

### Cartman's Hanger

![Cartman's Hanger inventory icon](assets/cartmans_hanger.png)

**2 Tallies; day 13 onward; one weapon.** Damage 35–40; armor damage 90%; penetration 15%; equipment Fatigue -6; range 1; durability 48.

Slash has 15% penetration and the weapon deals 90% armor damage. It trades penetration and maximum damage for a stronger bite against armor than a native falchion.

### Longpoint Spear

![Longpoint Spear inventory icon](assets/longpoint_spear.png)

**3 Tallies; day 31 onward; one weapon.** Damage 30–35; armor damage 100%; penetration 25%; equipment Fatigue -10; range 1; durability 72.

Thrust gains +5 hit-chance points and costs +2 base Fatigue: 12 before mastery. The standard spear hit bonus remains, for +25 points before other modifiers.

### Watchman's Hook

![Watchman's Hook inventory icon](assets/watch_hook.png)

**4 Tallies; day 31 onward; one weapon.** Damage 55–75; armor damage 140%; penetration 30%; equipment Fatigue -12; range 2; durability 72; head-hit modifier +5 percentage points.

+3 melee defense while equipped. It uses native billhook attacks, with lower maximum damage and a lighter burden. The defense does not apply from the stash or a bag.

### Narrowbit Axe

![Narrowbit Axe inventory icon](assets/narrowbit_axe.png)

**4 Tallies; day 31 onward; one weapon.** Damage 35–50; armor damage 115%; penetration 35%; equipment Fatigue -12; range 1; durability 80.

Chop has 35% penetration. It gives up damage and armor effectiveness compared with a fighting axe for that improved penetration.

### Rivet Hammer

![Rivet Hammer inventory icon](assets/rivet_hammer.png)

**4 Tallies; day 31 onward; one weapon.** Damage 25–35; armor damage 300%; penetration 40%; equipment Fatigue -8; range 1; durability 100.

Batter has 40% penetration and retains the native minimum ten health-damage behavior. Its 300% armor damage gives the lower 25–35 damage body a clear armor-breaking role. Native Destroy Armor remains a different attack.

### Counterweight Mace

![Counterweight Mace inventory icon](assets/counterweight_mace.png)

**4 Tallies; day 31 onward; one weapon.** Damage 35–50; armor damage 110%; penetration 40%; equipment Fatigue -8; range 1; durability 80.

Knock Out costs two fewer base Fatigue: 23 before mastery. The weapon is lighter than a native winged mace, with lower maximum damage.

### Split-Link Flail

![Split-Link Flail inventory icon](assets/split_link_flail.png)

**3 Tallies; day 13 onward; one weapon.** Damage 30–45; armor damage 100%; penetration 30%; equipment Fatigue -8; range 1; durability 72; head-hit modifier +15 percentage points.

Adds +15 percentage points to the wielder's chance to hit the head, before the actor's native base chance and other effects. Its equipment penalty is −8 maximum Fatigue. Native flail attacks retain their own shield and head-hit rules.

### Seamknife

![Seamknife inventory icon](assets/seamknife.png)

**2 Tallies; day 13 onward; one weapon.** Damage 15–35; armor damage 70%; penetration 20%; equipment Fatigue 0; range 1; durability 50.

Puncture costs two fewer base Fatigue: 18 before mastery. It retains the native armor-bypassing Puncture behavior, using this knife's lower 15–35 damage.

### Traveller's Crossbow

![Traveller's Crossbow inventory icon](assets/travellers_crossbow.png)

**3 Tallies; day 13 onward; one weapon.** Damage 35–55; armor damage 70%; penetration 50%; equipment Fatigue -5; range 6; durability 48.

Uses normal native crossbow shooting and reloading. Its 35–55 damage and −5 equipment Fatigue suit a lighter load. Crossbow Mastery retains its native 70% attack penetration.

### Blackwood Bow

![Blackwood Bow inventory icon](assets/blackwood_bow.png)

**3 Tallies; day 13 onward; one weapon.** Damage 35–55; armor damage 55%; penetration 35%; equipment Fatigue -6; range 7; durability 80.

Aimed Shot gains +5 hit-chance points but costs +2 base Fatigue: 22 before mastery. Repeated property updates do not accumulate the accuracy bonus. Quick Shot is unchanged.

### Broadhead Javelins

![Broadhead Javelins inventory icon](assets/broadhead_javelins.png)

**3 Tallies; day 31 onward; one weapon.** Damage 30–40; armor damage 90%; penetration 35%; equipment Fatigue -6; range 4; ammunition 4.

Four javelins, rather than the native five. Throw Javelin has 35% penetration and the weapon deals 90% armor damage. Native throwing mastery and distance modifiers still apply.

## Armor attachments

All six cost **2 Tallies** for one attachment. They use the native body-armor attachment slot, replacing the opportunity to use a different attachment. The equipment Fatigue costs below reduce the armor wearer's maximum Fatigue. These are not temporary battle preparations.

Attachment stock and refitting require at least one of **Beasts and Exploration**, **Warriors of the North** or **Blazing Deserts**, matching the native attachment capability.

| Attachment | Image | Earliest day | Exact effect |
| --- | --- | --- | --- |
| Mail Gussets | ![Mail Gussets](assets/mail_gussets.png) | 13 | +20 armor; −3 maximum Fatigue. Body hits need 5% more damage to inflict an injury; no head-injury benefit. |
| Waxed Quilting | ![Waxed Quilting](assets/waxed_quilting.png) | 31 | +10 armor; −2 maximum Fatigue. Damage from ranged body hits is multiplied by 0.95; no melee or head-hit benefit. |
| Balanced Strapping | ![Balanced Strapping](assets/balanced_strapping.png) | 13 | No added armor. Recovers up to two points of the armor's equipment Fatigue penalty, clamped at zero; cannot make armor grant maximum Fatigue. |
| Cross-Stitched Lining | ![Cross-Stitched Lining](assets/cross_stitched_lining.png) | 13 | No added armor; −1 maximum Fatigue; +5 Resolve while the armor is equipped. |
| Runner's Padding | ![Runner's Padding](assets/runners_padding.png) | 13 | +10 armor; −1 maximum Fatigue; +5 Initiative while equipped. |
| Butted Plates | ![Butted Plates](assets/butted_plates.png) | 31 | +25 armor; −2 maximum Fatigue; no extra hidden effect. |

## Tools

Both cost **1 Tally** for one consumable and trade one tile of throwing range for a lower Fatigue cost. Their native effects and AP costs remain.

| Tool | Image | Earliest day | Range | Use cost | Effect and DLC |
| --- | --- | --- | --- | --- | --- |
| Close-Cast Net | ![Close-Cast Net](assets/close_cast_net.png) | 13 | 2 | 4 AP, 20 base Fatigue | Native reinforced-net entanglement; Beasts and Exploration |
| Quick Smoke Pot | ![Quick Smoke Pot](assets/quick_smoke_pot.png) | 31 | 2 | 5 AP, 15 base Fatigue | Native smoke cloud; Blazing Deserts |

## Preparations

Each offer costs **1 Tally for two bottles**. Right-click a bottle or drag it onto a living brother to drink. A brother can have only **one Exchange draught** at a time; a refused dose is not consumed. Other native drugs retain their own rules, including the normal overindulgence sickness check.

An Exchange draught lasts for **the next battle that brother actually enters**. Opening a screen or remaining in reserve does not consume it. If used while already deployed in tactical combat, it applies to that battle. It survives normal same-build save/load while prepared and is removed after its counted battle.

| Preparation | Image | Earliest day | Effect |
| --- | --- | --- | --- |
| Stillhand Draught | ![Stillhand Draught](assets/stillhand_draught.png) | 13 | +5 ranged skill; −5 melee skill |
| Bitter Courage | ![Bitter Courage](assets/bitter_courage.png) | 13 | +10 Resolve; −5 Initiative |
| Long Breath | ![Long Breath](assets/long_breath.png) | 31 | +10 maximum Fatigue; −5 Initiative. Does not remove accumulated Fatigue. |
| Guard's Cordial | ![Guard's Cordial](assets/guards_cordial.png) | 31 | +3 melee defense; −10 Initiative |

## Native stock and supply bundles

These are existing Battle Brothers items offered through the Exchange, rather than additional custom equipment families. Native item effects, use rules and prices on ordinary markets remain unchanged.

### Supply bundles

| Bundle | Price | Delivered items | Requirements |
| --- | --- | --- | --- |
| Courier's Supplies | 1 Tally | Two throwing nets and one bandage | Three free stash slots |
| Reinforced Supplies | 1 Tally | One reinforced net and one bandage | Beasts and Exploration; two free slots |
| Smoke and Antidote | 2 Tallies | One smoke bomb and one antidote | Blazing Deserts; two free slots |

The rotating bundles become eligible from day 13. Components are delivered separately, so room is needed for every listed item, not just one bundle.

### Native preparations

From day 13, Beasts and Exploration enables five native preparations at **1 Tally for one bottle**:

| Native preparation | Main effect |
| --- | --- |
| Cat Potion | +20 Initiative |
| Lionheart Potion | +20 Resolve |
| Second Wind Potion | +4 Fatigue recovery per turn |
| Night Owl Elixir | Ignores night penalties |
| Iron Will Potion | Ignores the effects of nonpermanent injuries |

Their native durations, restrictions and adverse effects apply. They do not use the custom Exchange-draught duration merely because the broker sells them.

### Famed stock

From **day 60**, the rotating special pool can include a **named sword (7 Tallies)**, **named spear (6)**, **named full-metal heater shield (6)** or **named heraldic mail (8)**. They use native named-item rolls. Each has lower selection weight than ordinary custom stock; no exact encounter rate or guaranteed date is promised. Inspect the actual saved roll before purchase. Reloading that meeting does not roll a better version.

## Information and armor refitting

### Sealed Survey

Costs **1 Tally**. It reveals an eligible existing outlaw camp and records its location. It does not guarantee named loot, easy defenders or safety. With no suitable camp, the survey is unavailable.

### Verified Cache Lead

Costs **3 Tallies**. On every third meeting, beginning with meeting three, a suitable existing camp can produce a lead for a **named weapon, shield, body armor or helmet**. The candidate camp is eight to twenty world-map tiles from the meeting town. The offer tells you the category, not the exact item or quality.

The camp's matching native named loot is checked when you buy the report. It is not created or reserved for the company; later world events can change the camp. This does not reveal unique legendary locations. If the camp no longer meets the conditions, the offer becomes unavailable without payment.

Buying information requires finishing an active native contract first. Successful purchases are dated in the Ledger's report history. Rereading a report does not refresh its information or freeze the world.

### Transfer Armor Attachment

Costs **1 Tally** per transfer. Each broker meeting offers one transfer when armor attachments are supported. Once you use it, wait for the next meeting to transfer another attachment.

Put both armors in the **company stash**, fully repaired. The donor must have a supported attachment and the recipient must have no attachment. Select the donor, then recipient, inspect the armor and equipment-Fatigue changes, and confirm. Both armors remain yours; the same attachment moves between them. Equipped armors, damaged armors and unsupported classes are refused rather than silently altered.

Supported native body armor families are Basic Mail Shirt, Mail Shirt, Mail Hauberk, Reinforced Mail Hauberk, Coat of Scales and Coat of Plates, plus the named Black Leather Armor, Blue Studded Mail Armor, Brown Coat of Plates Armor, Golden Scale Armor, Green Coat of Plates Armor and Heraldic Mail Armor classes. This is a finite list, not support for every modded armor.

Supported native attachments are Leather Neckguard, Mail Patch, Metal Plating, Joint Cover, Additional Padding and Bone Platings. All six custom Exchange attachments are also supported. Balanced Strapping recalculates its bounded weight recovery for the receiving armor. Refit does not duplicate an attachment or charge for an inspection/cancellation.

## Integrations and settings

The Survey Book story uses **Narrative Expansion** and **Dynamic Character Dossier**. When all three mods are installed, the story can reserve a parcel through Tallies. At a broker meeting, find the parcel in **Goods** and choose **Collect**. A free parcel leaves the Tally balance and financial history unchanged.

**Character Dossier** and **Company Profile** are not required and do not own the wallet. Tallies provides no additional character stat progression, recruit background, faction ranking bonus or crown income through those mods.

There is no production MSU balance-tuning page. Stock profiles, prices, rewards and timings have one authored configuration. Developer review packages are separate from the ordinary installation.

Mod authors can use the read-only wallet facade and **Stock API 1** to register eligible offers and publish company-once orders. There is no public API that grants, converts, refunds or spends Tallies for unrelated purposes. See the [Stock API contract](../STOCK_API.md) for registration, order states and finite limits.

## Common questions

### Why has no broker appeared yet?

The introduction must be accepted first, followed by a minimum three-day wait. Meetings still require an eligible road near a friendly settlement, no active contract and a normal event opportunity. The 18-day repeat interval is an earliest time, not an exact appointment.

### Why can I read my Ledger but not buy?

The account travels with you, but trading requires the current broker's named town, distance and five-day window. The screen explains which condition is missing. An interrupted transaction can also stop payments pending review.

### Why did the job not pay when I reached the map marker?

Dispatch and collection handovers require actually entering the named town. Check the Camp requires both a valid occupied-camp observation and entry into the original return town. Carry-back collection requires the exact case and the original return town. All must finish before the deadline day.

### Can I take another job after finishing this one immediately?

No. There is one shared assignment opportunity per meeting, regardless of how quickly the chosen work ends. Conversations and purchases remain separate.

### Can I recover Tallies by selling their goods?

Ordinary sellable equipment uses native crown-sale rules. It does not turn back into Tallies. The quest case has no sale value and cannot be sold.

### Why is a listed item absent?

The six Goods slots rotate, and eligibility depends on day and installed DLC. Named stock is a low-weight possibility from day 60. A listed minimum day does not guarantee that specific item at that meeting. Other providers' orders require their own accepted story outcomes.

## Images and source reference

The portraits, Tallies, case and all 24 custom-item icons shown here are original mod assets. This wiki does not redistribute extracted Battle Brothers art. The item icons are inventory artwork, not screenshots of a completed purchase. Native stock is named in text because its artwork belongs to the base game.

Artwork provenance is retained in [the portrait and currency art record](../../assets-source/ART.md), [the equipment art manifest](../../assets-source/0.5/production-manifest.json), and [the Sealed Case art record](../../assets-source/0.9/ART.md). These are generated illustrations created for this mod; no new artwork was generated for the wiki.

For exact current behavior, the owning sources are [meeting and assignment rules](../../mod/old_exchange/core.nut), [native town and world operations](../../mod/old_exchange/native.nut), [field reports](../../mod/old_exchange/field_report.nut), [collections and conversations](../../mod/old_exchange/bonded.nut), [fixed item definitions](../../tools/catalogue.py), [ordinary equipment and refitting lists](../../mod/old_exchange/catalogue.nut), [native rotating stock](../../mod/old_exchange/stock_builtin.nut), and [stock preparation and delivery](../../mod/old_exchange/stock_market.nut).

The adjacent [catalog](catalog.json) records the 24 current profiles and image hashes for documentation maintenance. It is reference data, not a player settings file.
