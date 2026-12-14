# Game Design Document: CraftPunk: Wastelander Almanac

**Version:** 1.0 (Locked Design Bible)  
**Engine:** Godot 4 (Standard GDScript)  
**Genre:** Cozy-Macabre Mobile Shopkeeping, Tactile Crafting, Road-Trip Scavenging & Investigative Mystery  
**Core Comps:** *Tiny Bookshop* × *Potion Craft* × *Pacific Drive* × *Fable 2* (Town Investing) × *Frostpunk* (Moral Dilemmas)

---

## 1. High Concept & Vision

### Logline
A tactile, post-cataclysmic road-trip crafting and mobile storefront game where you inherit a fallen Field Agent's converted wagon, modular robotic horse, talking mechanical owl, and harnessed scout animal—connecting three isolated frontier towns across a dangerous Void while uncovering a three-town conspiracy through the pages of a living *Wastelander Almanac*.

### Premise
After a reality-warping meteor shower littered Earth with mutagenic crystals and shattered modern power grids, society rebuilt around **Crafters**—makers who combine raw materials, meteor crystals, and printed media to manifest functional reality. Old-world print (magazines, manuals, photographs) serves as the literal mental blueprint required by crystals to form physical objects.

### Player Role
You begin as an ordinary wasteland drifter who stumbles upon a dead **Almanac Field Agent's** wrecked camp, rescues their harnessed Scout animal, and awakens a dormant Crafter spark. Driving their fold-out storefront wagon across a three-town circuit, you must clear your name among suspicious locals, revive a murdered editorial press, invest in rival town businesses, and decide what truth gets printed in the final edition.

---

## 2. Art Direction & Diegetic UI

### A. Game World: Magazine Cutout / E-Ink Screen
* **Visual Style:** A crisp, high-contrast **e-ink screen aesthetic**—dithered monochrome ink, halftone shading, newsprint grain, and subtle e-ink refresh ghosting on scene transitions.
* **Paper-Doll & Photo Collage:** Characters, townsfolk, ruins, and wasteland fauna are constructed from **vintage historical photographs and mid-century magazine cutouts**, spliced into uncanny *Fallout*-style mashups and animated as jointed 2.5D paper dolls at **6–8 FPS** stop-motion frame rates.
* **Selective Color Pop:** Keeping the baseline world in e-ink monochrome/sepia makes **Meteor Crystals (Green, Red, Blue, Purple)** and freshly printed magazine scraps pop off the screen like glowing ink on paper.

### B. Menu & Interface Layer: *The Farmer's / Witch's Almanac*
* **Title Card:** *CraftPunk: Wastelander Almanac* set in distressed woodblock serif type framed by symmetrical woodcut borders (gears tangled with vines, crystal clusters, crescent moons, and a mechanical steed).
* **Diegetic Book UI:** All inventories, blueprints, schedules, subscriber ledgers, and horse/wagon upgrades live inside the physical, weathered Almanac—complete with page-flip animations, newsprint-cream pages, Lunar/Tidal tables, folksy marginalia, and the previous Field Agent's penciled notes.

---

## 3. Narrative Arc, Companions & The Conspiracy

### A. The Cold Open
Sheltering from a crystal squall, you find a wrecked camp: a dead **Almanac Field Agent**, a powered-down robotic horse hitched to a converted storefront wagon, and a trapped **Scout animal** wearing a brass telemetry harness.
1. You free the Scout and salvage the rig.
2. Touching a loose meteor crystal alongside the Agent's cracked Almanac awakens your dormant **Crafter spark**.
3. The surge boots up a battered **talking mechanical Owl** perched above the workbench. Built by the dead Agent, the Owl grudgingly agrees to teach you the ropes so the Agent's route, book, and unfinished work don't die in the dirt.

### B. Traveling Companions
* **The Mechanical Owl (Mentor & Heart):** Your workbench tutor and Almanac narrator. Teaches you crafting, calendar reading, and how to operate the Scout's harness. Starts grieving and critical; gradually becomes a loyal partner. Holds a damaged memory core containing the truth about the Agent's death.
* **The Harnessed Scout ("Lassie, What Did You Find?"):** A scrappy wasteland animal wearing the Agent's brass-and-leather telemetry harness. Serves as the diegetic justification for the *Potion Craft*-style spatial scavenging map.

### C. The Trust Deficit
Rolling into Town 1 driving a beloved Field Agent's wagon immediately arouses suspicion. Townsfolk are guarded, and several openly suspect you robbed or murdered the original Agent. Reputation is earned by honoring the Agent's unfinished Almanac schedule, fulfilling honest orders, and proving your worth.

### D. The HQ Massacre & The Journalist
Completing the last few entries on the dead Agent's checklist prompts the Owl to reveal the coordinates to **Almanac HQ** deep in the Void. You arrive to find disaster: **the editorial staff was raided and executed.** There, you meet a surviving **Journalist NPC** who followed the same trail. Together, you bury the staff, repair HQ's **Paper Mill**, and relaunch the *Wastelander Almanac*.

### E. The Three-Town Conspiracy (The Triumvirate)
Once the **3D Printer** is recovered in Act 3, you fabricate the precision component needed to unlock the Owl's memory core—revealing that the Agent and HQ staff were silenced by a coordinated **three-town conspiracy**:
* **Town 1 (The Scrap-Foundry) — The Town Head:** Controls foundry quotas, scrap blockades, and falsified accident reports.
* **Town 2 (The Crystal Terrace) — The #2 in Command:** An ambitious deputy skimming high-grade crystal harvests and rigging public tide charts while plotting to replace the aging leader.
* **Town 3 (The Walled Monument) — The Financier / Magistrate:** The civic broker who laundered the profits and ordered the hit on HQ.

**Reactive Ending:** The ending is never static. Depending on which clues you uncover, which local rivals you backed, your moral choices, and what you print in the final edition, you can topple all three, cut a grim backroom deal with one while exposing the others, or reshape frontier leadership entirely.

---

## 4. Calendar, Lunar/Tidal Tables & Day/Night Risk

Time progresses across **Days → Months → Seasons**, tracked inside the Almanac's traditional **Lunar & Tidal Tables**:

| Cycle / Marker | Gameplay Effect | Strategic Tension |
| :--- | :--- | :--- |
| **Daytime Void Runs** | Clear sightlines, dormant hazards, steady Scout stamina. **Parts** and **Materials** are abundant and easy to locate. | Safe, reliable restock runs to feed high-volume mechanical crafting. |
| **Nighttime Void Runs** | Crystals resonate and glow brightly—dramatically boosting **Crystal yields** and radial ping range. **Much higher danger:** unstable surges, denser fog, and aggressive Void hazards that can injure the Scout or damage the wagon. | High-risk raids for rare Red/Blue/Purple crystals; balances horse upgrades and greed. |
| **Lunar & Tidal Markings** | Printed monthly in the Almanac. **Low Tide** exposes shallow creekbeds for **Blue Crystals**; **Full/New Moons** spike **Purple** substation energy or trigger seasonal storms that shift town shopping demand. | Rewards planning road trips weeks in advance around upcoming shortages. |

---

## 5. Core Game Systems

### A. Resource Taxonomy (4 × 4 × 4) & Crafting Rules
* **Mechanical Parts (Motion & Size):** `Wire`, `Hinges`, `Gears`, `Springs`
* **Raw Materials (Chassis & Base):** `Filament`, `Carbon`, `Zinc`, `Aluminum`
* **Meteor Crystals (Power & Resonance):**
  * **Green:** Ubiquitous; grows everywhere. Reliable baseline catalyst.
  * **Red:** Crystallizes from organic remains/bodies. High vitality and thermal energy.
  * **Purple:** Clusters around dead energy sources/substations. Volatile electrical/arcane charge for automata and hybrids.
  * **Blue:** Forms in shallow waterbeds and flooded ruins. Cooling, purification, and steady flow.

**Core Crafting Rule:**
* **Minimum for ANYTHING:** At least **1 Material + 1 Crystal** (produces small, static goods like charms, patches, bulbs, and vigors).
* **Scaling Up:** Adding **Mechanical Parts** and extra Materials makes objects **move, automate, or take up physical space**—creating a constant high-volume sink for scrap parts.

### B. The Tactile *Potion Craft* Spatial Map Engine
A single reusable Godot 4 physics engine drives **Scout Scavenging** (and workbench synthesis):
* **Core Loop:** 2D rigidbody tool interactions drive **parametric spline traversal**, **vector translation**, and **radial proximity checks** across a charcoal **fog-of-war spatial map**.
* **Scout Harness Commands:** Load scent samples (e.g., *Wire* or *Blue Crystal dust*) into the lure pouch to bend the Scout's spline path; pump the brass whistle/compass dial to drive vector translation; toss treats to dash past hazards; ring the recall bell to pull the Scout back safely.
* **Radial Proximity ("Lassie" Ping):** Hidden caches trigger radial ear-perk alerts and pawprint pulses; centering the Scout yields pristine parts and rare magazine cutouts.

### C. Three-Stage Tech Escalation (Void Discoveries)
1. **Stage 1 — Tabletop Printing Press (End of Act 1):** Salvaged in the outer Void. Lets you forge brass plates and press reusable **Manifestation Molds** to batch-produce goods for your storefront shelves.
2. **Stage 2 — The HQ Paper Mill (Mid Act 2):** Restored with the Journalist. Manufactures **fresh paper** and prints **brand-new photos/illustrations**, freeing you from scavenged nostalgia and unlocking custom **"Special Order" spell-crafts**.
3. **Stage 3 — The 3D Printer (Act 3):** Feeds *Filament, Carbon, Zinc, and Aluminum* directly into hyper-specific endgame parts—and fabricates the precision piece that unlocks the **Owl's memory core**.

### D. The Fold-Out Storefront (*Tiny Bookshop* Loop)
Your wagon unfolds into a live 2.5D street stall across **3 distinct towns** (each with 2–3 parking spots, local specialties, and exclusive supplies):
* **5 Craft Genres (with Parody Names):**
  * **Domestic Help:** *Room-Baa*, *Insta-Potent*, *Dyson Sphere* (desktop vacuum)
  * **Trade Help:** *DeWaltz*, *Bosh-Bot*, *Level-Headed*
  * **Adventure Help:** *Walkie-Stalkie*, *Trail-Blazer*, *Swiss Army Spoon*
  * **Magic Help:** *Mood Ring of Mild Judgment*, *Lava Lamp (Actual Lava)*
  * **Automata & Curios (Hybrids):** *Helper Droid (Speaks Bocchi)*, *Tamagot-Key*, *Clockwork Canary*
* **Customer Tiers:**
  * **Autobuyers:** Browse shelves and buy automatically based on Genre match, parking spot, weather forecast, and wagon decor.
  * **Specific Requests:** Ring the counter bell with quirky problems; you pitch a matching item from your shelves or Almanac blueprints.
  * **Master Crafter Commissions:** Multi-part orders tied to regional Void resources.
* **Wagon Scrapbooking (Push-Pull Decor):** Cut out magazine decor (*Better Homes & Wastelands* [Cozy], *90s Tech Catalogs* [Mechanical], *Botanical Almanacs* [Mystic], *Frontier Curios* [Eclectic]) and tape it to wagon slots to shape foot traffic and faction bonuses with real trade-offs.

### E. Robotic Horse Progression (Stats vs. Cosmetics Decoupled)
* **Unlock Method:** Scavenging rare vintage **Model Horse Figurines** (Breyer-style collectibles) in the Void.
* **Internal Chassis (Stats):** *Draft Frame* (heavy cargo), *Racer Frame* (speed & fuel efficiency), *Trail Frame* (rough crystal-zone traversal).
* **Manifested Shell (Pure Cosmetics):** Independently equip any unlocked Breed Silhouette (*Clydesdale, Arabian, Mustang*) and Finish (*Dapple Grey, Patina Brass, 80s Toy Paint*) with zero stat penalties.

### F. Publishing, Subscribers & Map Unfogging
* **Editorial & Ads:** Assemble monthly/seasonal editions of the *Almanac*. Choose your **Front Page Editorial** (expose scandals, warn of storms, or run puff pieces) and sell **Ad Space** to rival Crafters.
* **The Subscriber Flywheel:** Sell fresh *Almanac* issues right off your wagon alongside crafted wares. Growing your **Subscriber Base** across the three towns generates mail-in tips and rumors that **progressively unfog new Void stops** on the overworld map.

### G. Intra-Town Rivalries, Investing & "Frostpunk" Dilemmas
* **Zero-Sum Investing (*Fable 2* / *Overlord*):** Invest coin and rare shipments into local Crafter businesses to earn **passive dividends** on your Almanac cycle and unlock exclusive **Trade Secrets** (molds, harness upgrades, horse schematics). Backing one Crafter sours their town rival—raising prices or **permanently locking out** rival blueprints.
* **Morally Grey Choices (*Frostpunk*):** Pragmatism vs. humanity dilemmas with lasting mechanical and narrative weight.
  * *Signature Example — The HQ Graveyard:* During the burial of the murdered HQ staff, choose between honoring the dead (keeping the Journalist's trust) or **seeding the graves with starter shards** to cultivate a permanent, renewable **Red Crystal farm** right outside HQ.

---

## 6. Three-Act Campaign Structure

* **Act 1 — The Impostor (Town 1 + Outer Void):** Salvage the Agent's rig, wake the Owl, master the Scout's harness, craft Matter + Crystal + Part basics, overcome local suspicion by finishing the Agent's Town 1 schedule, and recover the **Printing Press**.
* **Act 2 — The Publisher (3-Town Circuit + HQ Raid):** Expand across all 3 towns, launch *Tiny Bookshop*-style storefront sales and rival Crafter investments, discover the **massacred Almanac HQ**, face the **Red Crystal graveyard dilemma**, rebuild the **Paper Mill** with the Journalist, and grow your **Subscriber Base** to unfog the Void.
* **Act 3 — The Exposé (Deep Void + 3D Printer):** Print fresh images for custom spell-crafts, brave nighttime Void runs for rare crystals, restore the **3D Printer**, unlock the **Owl's memory**, untangle the **3-Town Triumvirate conspiracy**, and print the final edition that decides the frontier's fate.

---

## 7. Solo-Dev MVP Scope (Act 1 Vertical Slice)

Focus exclusively on a tight, polishable **15–30 minute Act 1 Vertical Slice** before scaling to Acts 2 and 3:
1. **Diegetic Almanac UI:** Flip-book menu with Inventory, Blueprints, Calendar/Forecast, and Horse tabs.
2. **E-Ink / Collage Presentation:** 2.5D paper-doll characters (6–8 FPS) with e-ink shader + selective crystal color pop.
3. **Tactile Scout Scavenging Prototype:** One playable Void stop using the 2D rigidbody → parametric spline → fog-of-war map engine (Day vs. Night toggle).
4. **Fold-Out Storefront (Town 1):** 2 parking spots, 6 physical shelf slots, 3 taped decor slots, 5–6 parody items across 3 Genres, autobuyers + 2 scripted Specific Requests, and 1 Master Crafter.
5. **Cold Open & Owl Tutorial:** Brief intro introducing the Owl, Scout harness, and first Matter + Crystal + Part craft.