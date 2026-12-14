# CraftPunk: Wastelander Almanac — PNW Void Atlas & Bestiary

**Version:** 1.0

**Companion To:** `craftpunk_gdd.md`, `craftpunk_lore_bible.md`, & `craftpunk_world_cast.md`

## 1. PNW Geography: The Cascadia Triangle

The playable world is anchored in a post-cataclysmic **Pacific Northwest (Cascadia Triangle)**, scaled for a **1-to-4-day robotic horse wagon circuit** (roughly 50 to 175 miles per leg). Between the three settlements lies a branching, *Pacific Drive*-style **Void Web** of ruined highways, mossy logging roads, flooded inlets, and dead substations—progressively unfogged as your *Almanac* subscriber base grows.

| Settlement | PNW Inspiration | Travel Window & Access | 
| ----- | ----- | ----- | 
| **Town 1: Ironford** *(Scrap-Foundry)* | **Bremerton / Tacoma Industrial Port** — Navy drydocks, shipyard cranes, rusted steel hulls, and company-town grit. | Open by land; gated by Foundry tollbooths and Stamp tariffs. | 
| **Town 2: Miremont** *(Tidal Island)* | **Port Townsend / Hood Canal Spit** — Extreme Sound tidal swings, misty Victorian ruins, and sunken bridge pilings. | **Low Tide Only.** Staying past the turn of the tide locks your wagon on the island until waters recede. | 
| **Town 3: Bastion Sol** *(Walled Monument)* | **Portland / Columbia Gorge** — Sealed high-fashion bridge towers, art-deco plazas, and a sprawling Wall-Shadow camp. | Front gate heavily taxed; hidden **Lunar Door** opens along the outer viaduct during specific Lunar phases. | 

## 2. The Void Web: PNW Scavenging Nodes

Each Void stop is a distinct 2D parchment ruin map explored via your **Harnessed Scout**. Daytime runs favor **Parts & Materials**; Nighttime and Lunar/Tidal alignments spike **Crystal yields** and danger.

* **The Beached Ferry Slip *(Wet / Blue Crystal Node)*:** A tilted, vine-choked green-and-white car ferry jammed sideways into a mudflat. *Day:* Aluminum plating, Hinges, and soggy tourist brochures. *Night (Low Tide):* Glowing **Blue Crystal** beds across the flooded car deck.

* **The Mossy Submarine Drydock *(Heavy Scrap / Industrial Node)*:** A cavernous, rain-echoing concrete basin outside Ironford holding a half-dismantled steel hull. *Day:* High-grade Gears, Springs, Zinc, and naval repair manuals. *Night:* Echoing acoustic hazards and Addled patrols.

* **The Sunken Pontoon Bridge *(Tidal / Crossing Node)*:** Buckled concrete spans dipping into dark Sound water. Exposed debris fields at Low Tide yield **Blue Crystals**, Wire, and lost commuter luggage.

* **The Flooded Drive-In Theater *(Print & Curio Node)*:** A towering, peeling screen rising out of knee-deep cattails surrounded by rusted speaker poles. Prime hunting ground for **vintage movie posters, Craftbook cutouts, and Model Horse Figurines** tucked in rusted gloveboxes.

* **The Sunken Hydro-Dam & Substation *(Energy / Purple Crystal Node)*:** Moss-draped turbines and buzzing dead transformers tucked in a wet ravine. *Day:* Copper Wire, Filament, Gears. *Night (Full Moon):* Crackling **Purple Crystal** clusters—highest arc-storm hazard on the map.

* **The Clear-Cut Logging Mill *(Mechanical / Timber Node)*:** Collapsed sawmills, rusted skidders, and corrugated sheds. Steady supply of heavy Springs, Carbon, Zinc, and 70s/80s DIY hardware catalogs.

* **The Overgrown 90s Mall *(Collectible & Stamp Node)*:** Shattered skylights over a fern-filled shopping concourse. Rich in **Magazine Cutouts**, **Model Horse Figurines** (the collapsed toy store), and **Mint Stamps** (the old post office annex).

* **The Fog-Choked Highway Tunnel *(High-Risk / Red Crystal Node)*:** A half-collapsed mountain tunnel packed with rusted commuter cars and storm shelters from the week the sky fell. Terrifying at night, holding dense **Red Crystal** pockets and pre-fall relics.

* **Almanac HQ *(The Hidden Cedar Press)*:** Tucked deep in a fogged-out ridge between all three towns—an old timber lodge converted into a printworks and waterwheel Paper Mill.

## 3. The Red Crystal Death Cult: *The Crimson Choir*

Where Miremont's willing donors (*"Let me grow for you"*) are quiet and communal, the Void harbors a zealous, unwarded splinter cult—driven mad by Bronsonite radiation and apocalyptic fervor.

* **The Creed:** They revere the meteor shower (*Bronson's Blessing*) as a mercy. Wearing a **Ward-Pendant** is blasphemy—a cowardly refusal to "bloom." They believe humanity's true evolution is to shed flesh and become living Red Crystal spires.

* **Collage Aesthetic:** E-ink cutouts of eerie 19th-century revival preachers and choir robes spliced with glowing red crystal halos, smashed ward-pendants strung like trophies, and copper-wired megaphones.

* **Conspiracy Tie-In:** Most members are desperate, addled castoffs from Ironford's debt workhouses and Miremont's fake quarantines. **Magistrate Bram Orlok** quietly leaves the Choir unbothered—and occasionally steers lost drifters toward their camps—so his crews can sweep in afterward to harvest pristine **Red Crystals**.

* **Road Encounters:** At dusk, Choir scouts may flag down your wagon—softly asking you to surrender your Ward-Pendant, trade "unspoiled" Red shards, or print their tracts in your Almanac.

## 4. Void Threats & Scout Hindrance Mechanics

To preserve the game's cozy core, **your Scavenger Scout can never permanently die**. Instead, Void threats act as **tactile physics, sensory, and panic obstacles** on your *Potion Craft*-style 2D parchment ruin map—forcing you to use your rigidbody tools (Lures, Brass Whistle/Dial, Calming Treats, Recall Bell) to protect your haul.

| Threat Category | PNW Wasteland Examples | How It Hinders the Scout on the Map | Counterplay (Rigidbody Tools) | 
| ----- | ----- | ----- | ----- | 
| **1. Moving Crystal-Algae** *(Environmental Creep)* | **Glass-Kelp / Tide-Slime** oozing from wet culverts and flooded ferry decks. | Slowly **expands across the parchment map**. Touching it coats the spline in heavy drag—your brass dial resists turning and movement slows to a crawl until you yank free. | Use a **Spring** lure curve to hop over narrow tendrils, or plot tight daytime routes before night growth accelerates. | 
| **2. The Addled** *(Contaminated Humans)* | **The Hummers** — unwarded drifters muttering fragmented 90s radio ads and catalog numbers. | Patrol slow loops radiating an **Acoustic Static Ring**. Entering the ring scrambles the Scout's harness: **fog-of-war snaps back**, your spline preview jitters, and the Owl glitches into loud radio bursts. | Pause until their patrol ring passes, or blow a **Decoy Whistle** pulse to pull them off a cache. | 
| **3. Mutated PNW Fauna** *(Territorial Critters)* | **Shard-Antler Elk**, **Geode-Back Crabs**, **Spore-Raccoons**, **Glass-Winged Crows**. | Guard rich crystal clusters with an **Aggro Cone**. Triggering one blasts a scary sound/visual flash that spikes the Scout's **Spook Meter**—causing the Scout to **freeze and hide** or **bolt backward** along the spline, dropping loose scrap. | Drop a **Calming Treat** into the bowl to steady nerves, steer wide with **Spider's Silk-Sense** or **Ferret's Tunnel Dash**, or hit the **Recall Bell**. | 
| **4. Crimson Choir Zealots** *(Nighttime Cultists)* | Hooded lantern-bearers chanting around glowing Red braziers at night. | Plant **Resonance Chimes** across the ruin map. Crossing a chime's radius creates an **inverted magnetic pull**—bending your Scout's spline straight toward their shrine while pinging your wagon's hull. | Fight the pull with heavy counter-steering on the brass dial, or ring the **Recall Bell** to abort with your current loot. | 
| **5. Deep-Void Horrors** *(Anomalies)* | **Print-Ghosts** (flickering double-exposed photo mirages), **Arc-Spire Storms**, **The Static Ferryman**. | **Print-Ghosts** temporarily **erase your plotted spline preview** so you must navigate by ear and radial pings alone; **Arc-Spires** pulse shockwaves that stun the harness and knock loose cargo outside sheltered dead-zones. | Wait out pulses in clear pockets, upgrade the **Scout Harness** via town Crafters, or carry **Warded Charms** crafted on your workbench. | 

## 5. Void Treasures, Prizes & Relics

* **Vintage Model Horse Figurines:** Breyer-style collectibles tucked in toy-store ruins and gloveboxes—each unlocks a new **Horse Chassis** (*Draft, Racer, Trail*) or **Breed/Paint Shell** (*Clydesdale, Arabian, 80s Toy Paint, Patina Brass*).

* **Rare Print Folios & Magazines:** Intact 70s/80s/90s specialty mags (*Better Homes & Wastelands*, *Popular Automaton*, vintage fashion glossies) unlocking **Craftbook collage cutouts**, wagon decor buffs, and hidden **Parody Blueprints**.

* **Mint Pre-Fall Commemorative Stamps:** Sealed postal albums worth massive spending power for *Fable*-style town investments.

* **First Edition Almanac Pages:** Surviving scraps of the uncorrupted Ward-Spell and margin maps—upgrading harness resistance and proving Town 2's #2 is circulating fakes.

* **Predecessor's Dead-Drops:** Hidden tin lunchboxes left by your Uncle Iroh predecessor (and clues from his missing daughter) holding Triumvirate receipts, wax/crystal notes, and unique workbench mods.

* **Three-Stage Tech Relics:** The **Printing Press** (Act 1 climax), **Paper Mill Parts** (Act 2), and the **3D Printer** (Act 3).