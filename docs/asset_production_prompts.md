# CraftPunk: Wastelander Almanac — Living Asset & Prompt Tracker

**Purpose:** Single living tracker for all visual assets needed across the Godot 4.6 project. Drop generated images directly into the target `assets/` path (`.jpg` or `.png`), and tell me when you've uploaded new ones so I can wire them in and check them off.

---

## 1. Visual Style & Export Rules (Quick Reference)
- **Back-most Layer:** E-ink drafting grid (shader-driven; player-customizable main colors).
- **Midground Maps & Streetviews (`16:9` or wide `3600×900` panoramas):** Wrinkled, folded archival maps with hand-inked annotations OR printed/defaced real-world PNW street panoramas (B&W xerox for Ironford, sepia/cyanotype postcard for Miremont, glossy architectural digest for Bastion Sol—sourced from your own PNW phone panoramas or public-domain Seattle Municipal Archives, never Google Street View screenshots) with glued-on `CivicPhotoPatch` rebuild cutouts locked to the facade.
- **Foreground Paper-Doll Cutouts (`1:1` or `4:3`):** Clipped vintage 1950s–1990s photo-collage cutouts with a **crisp white scissor-cut paper border**, matte/gloss contrast, centered on a **clean flat solid light-grey (`#d8d8d8`) background**.
- **Photorealistic Bronsonite Crystals (`1:1`):** Macro studio photography with dramatic internal refraction, isolated on a **pure solid black (`#000000`) background** (Godot renders these with `BLEND_MODE_ADD` so black becomes transparent and crystals glow off the paper!).
- **UI & Almanac (`16:9` / `3:4` / `1:1`):** Weathered cream newsprint, monochrome woodblock engraving, riveted patina-brass instruments, translucent masking tape, **no gibberish text**.

---

## 2. Already Generated & Wired (`assets/`)
- [x] `assets/maps/pnw_region_map.jpg` — Wrinkled annotated Puget Sound map
- [x] `assets/maps/ironford_streetview_bg.jpg` — Ironford shipyard collage streetview
- [x] `assets/cutouts/wagon_foldout.jpg` — Fold-out postal storefront wagon
- [x] `assets/cutouts/robotic_horse_clydesdale.jpg` — Patina-brass robotic Clydesdale
- [x] `assets/cutouts/mechanical_owl.jpg` — Talking battered brass Owl
- [x] `assets/cutouts/npc_hector_morales.jpg` — Hector Morales paper-doll cutout
- [x] `assets/cutouts/scout_crow_harness.jpg` — Harnessed Magpie-Crow Scout
- [x] `assets/crystals/crystal_green.jpg` — Photorealistic Green Bronsonite
- [x] `assets/crystals/crystal_blue.jpg` — Photorealistic Blue Bronsonite
- [x] `assets/crystals/crystal_purple.jpg` — Photorealistic Purple Bronsonite
- [x] `assets/crystals/crystal_red.jpg` — Photorealistic Red Bronsonite
- [x] `assets/ui/almanac_cover_woodcut.jpg` — Woodcut Almanac cover emblem
- [x] `assets/ui/hud_banner_strip.jpg` — Vintage newsprint & riveted brass HUD strip

---

## 3. Priority Batch A — UI & Menu Raster Upgrades *(SVG Placeholders Active)*

### 1. Almanac Two-Page Spread (`assets/ui/almanac_page_bg.jpg` | `16:9`)
- Status: `[~] SVG Placeholder Active` (`almanac_spread_border.svg`)
> **Prompt:** Flat-lay top-down photograph of an open two-page vintage Farmer's Almanac book spread on weathered cream newsprint paper, subtle center binding fold shadow, delicate monochrome woodcut vine-and-gear corner flourishes around the outer border, and a wide, clean, uncluttered paper interior suitable as a game menu background. High-resolution archival paper grain, no text.

### 2. Workbench Cutting Mat (`assets/ui/workbench_mat_bg.jpg` | `16:9`)
- Status: `[~] SVG Placeholder Active` (`workbench_mat.svg`)
> **Prompt:** Overhead top-down photograph of a cozy post-apocalyptic crafter's drafting desk featuring a worn mossy-green self-healing architect cutting mat with faint white grid lines, strips of beige masking tape at the corners, and weathered cedar wood desk edges. Clean center workspace suitable as a UI background, matte tactile texture, no tools blocking the middle, no text.

### 3. Crystal-Radio Brass Faceplate (`assets/ui/radio_dial_plate.jpg` | `16:9`)
- Status: `[~] SVG Placeholder Active` (`radio_dial_plate.svg`)
> **Prompt:** Front-on macro studio shot of a vintage 1950s etched patina-brass and dark bakelite crystal-radio tuner faceplate, with a horizontal warm amber glass frequency dial window showing crisp tick marks, tiny brass corner rivets, and subtle halftone wear. Clean center window for a dynamic needle, no readable text or brand logos.

### 4. Scout Compass Bezel (`assets/ui/scout_compass_bezel.jpg` | `1:1`)
- Status: `[~] SVG Placeholder Active` (`scout_compass_bezel.svg`)
> **Prompt:** Top-down macro shot of an antique patina-brass Scout telemetry compass dial bezel with etched degree tick marks around the brass rim, aged parchment inner ring, and subtle glass reflections, centered on a clean solid dark charcoal background. No pointer needle in the center so the game engine can draw the rotating needle on top.

### 5. Postal Cancellation Stamp Seal (`assets/ui/stamp_seal_emblem.jpg` | `1:1`)
- Status: `[~] SVG Placeholder Active` (`stamp_seal_emblem.svg`)
> **Prompt:** Vintage monochrome charcoal-ink postal cancellation stamp emblem on weathered cream newsprint paper, depicting a symmetrical woodcut crescent moon, a brass gear, and two Pacific Northwest cedar sprigs inside a perforated postage-stamp border. Crisp archival print texture, no text.

---

## 4. Priority Batch B — Remaining Scouts & Ironford Cast (`assets/cutouts/`)

### 6. Scout: Wasteland Opossum (`assets/cutouts/scout_opossum_harness.jpg` | `1:1`)
- Status: `[ ] Needed`
> **Prompt:** Clipped vintage 1970s magazine photo-collage paper-doll cutout of a scrappy Pacific Northwest opossum wearing a miniature brass-and-leather telemetry harness with a tiny stitched scrap-pouch and brass compass buckle. Crisp white scissor-cut paper border around the silhouette, slight matte newsprint grain, centered on a clean flat solid light-grey background.

### 7. Scout: Banded Ferret (`assets/cutouts/scout_ferret_harness.jpg` | `1:1`)
- Status: `[ ] Needed`
> **Prompt:** Clipped vintage magazine photo-collage paper-doll cutout of a sleek, energetic banded ferret wearing a miniature brass-and-leather telemetry harness with tiny brass goggles pushed up on its forehead. Crisp white scissor-cut paper border around the silhouette, centered on a clean flat solid light-grey background.

### 8. Scout: Giant Jumping Spider (`assets/cutouts/scout_spider_harness.jpg` | `1:1`)
- Status: `[ ] Needed`
> **Prompt:** Clipped vintage natural-history magazine photo-collage paper-doll cutout of a cute, fuzzy Pacific Northwest jumping spider with big glossy eyes wearing a tiny brass telemetry collar and miniature copper antenna. Crisp white scissor-cut paper border around the silhouette, centered on a clean flat solid light-grey background.

### 9. Scout: Moss-Shell Hermit Beetle — Arachnophobia Swap (`assets/cutouts/scout_beetle_harness.jpg` | `1:1`)
- Status: `[ ] Needed`
> **Prompt:** Clipped vintage botanical-magazine photo-collage paper-doll cutout of a charming mossy-green rhinoceros/hermit beetle wearing a miniature brass telemetry band and tiny leather saddlebag. Crisp white scissor-cut paper border around the silhouette, centered on a clean flat solid light-grey background.

### 10. NPC: Nadia Okafor (`assets/cutouts/npc_nadia_okafor.jpg` | `1:1`)
- Status: `[ ] Needed`
> **Prompt:** Full-body clipped vintage 1980s photo-collage paper-doll cutout of a sharp, confident Black female industrial engineer wearing a tailored charcoal machinist jacket, brass calipers tucked into her breast pocket, and rolled blueprint tubes under one arm. Crisp white scissor-cut paper border, glossy magazine cutout finish, centered on a clean flat solid light-grey background.

### 11. NPC: Barb Lindholm (`assets/cutouts/npc_barb_lindholm.jpg` | `1:1`)
- Status: `[ ] Needed`
> **Prompt:** Full-body clipped vintage 1970s photo-collage paper-doll cutout of a relentlessly cheerful, visibly pregnant shipyard gate weigh-master wearing a hand-knit wool vest over a postal-inspector coat, holding a small brass balance scale wrapped in a knitted cozy. Crisp white scissor-cut paper border, centered on a clean flat solid light-grey background.

### 12. NPC: Old Benny (`assets/cutouts/npc_old_benny.jpg` | `1:1`)
- Status: `[ ] Needed`
> **Prompt:** Full-body clipped vintage photo-collage paper-doll cutout of a weathered, kind-eyed elderly retired foundry worker in a patched wool flannel coat, knit beanie, and brass-rimmed spectacles, holding a tin mug of tea and a rolled scrap map. Crisp white scissor-cut paper border, matte newsprint finish, centered on a clean flat solid light-grey background.

### 13. NPC: Sal Brennan (`assets/cutouts/npc_sal_brennan.jpg` | `1:1`)
- Status: `[ ] Needed`
> **Prompt:** Full-body clipped vintage 1970s photo-collage paper-doll cutout of a fiery butch-lesbian former welder turned muckraking newspaper reporter with ink-stained hands, leather work vest, press badge tucked into a cap, and a battered notepad. Crisp white scissor-cut paper border, centered on a clean flat solid light-grey background.

---

## 5. Priority Batch C — Streetview Collages & Taped Decor (`assets/maps/`, `assets/decor/`)

### 14. Patchwork Bazaar Streetview (`assets/maps/bazaar_streetview_bg.jpg` | `16:9`)
- Status: `[ ] Needed`
> **Prompt:** Bold layered magazine photo-collage and paper-cutout mosaic of a cozy post-apocalyptic Pacific Northwest open-air scrap bazaar—draped woven rugs, tarp-roofed stalls, hanging warm brass lanterns, misty evergreens in the background, and torn vintage newspaper sky accents. Matte paper and glossy photo-cutout contrast, no text watermark.

### 15. Old Brick Schoolhouse Streetview (`assets/maps/schoolhouse_streetview_bg.jpg` | `16:9`)
- Status: `[ ] Needed`
> **Prompt:** Bold layered magazine photo-collage and paper-cutout mosaic of an ivy-draped, half-collapsed 1920s brick schoolhouse in the misty Pacific Northwest—stone library steps, a mossy belltower, salvaged wooden chalkboards outdoors, and cedar trees under fuzzy-green drizzle. Matte archival paper texture, no text watermark.

### 16. Old Gas Station Ruins Streetview (`assets/maps/gas_station_streetview_bg.jpg` | `16:9`)
- Status: `[ ] Needed`
> **Prompt:** Bold layered magazine photo-collage and paper-cutout mosaic of a weathered 1960s roadside gas station ruin at the edge of a foggy Pacific Northwest forest—rusted overhanging canopy, gutted vintage fuel pumps tangled with ferns, wet asphalt puddles, and torn magazine paper edges. No text watermark.

### 17. Decor Banner: Better Homes & Wastelands (`assets/decor/decor_better_homes.jpg` | `16:9`)
- Status: `[ ] Needed`
> **Prompt:** Clipped 1960s cozy homemaking magazine collage banner featuring quilted patchwork fabric swatches, a steaming copper tea kettle, pressed wildflowers, and warm gingham trim, taped at the corners with translucent beige masking tape on a clean light-grey background. Glossy magazine paper sheen, no readable text.

### 18. Decor Banner: 90s Tech Catalog Centerfold (`assets/decor/decor_90s_tech.jpg` | `16:9`)
- Status: `[ ] Needed`
> **Prompt:** Clipped 1990s hardware and electronics mail-order catalog collage banner featuring exploded technical diagrams of rotary drills, brass gears, circuit boards, and cyan-and-ochre blueprint grid accents, taped at the corners with masking tape on a clean light-grey background. Glossy catalog sheen, no readable text.

### 19. Decor Banner: Botanical Almanac Spread (`assets/decor/decor_botanical_almanac.jpg` | `16:9`)
- Status: `[ ] Needed`
> **Prompt:** Clipped vintage botanical almanac and astrology zine collage banner featuring pressed Pacific Northwest ferns, crescent moon phase woodcuts, apothecary glass vials, and sage-green paper strips taped at the corners on a clean light-grey background. Matte archival paper finish, no readable text.

---

## 6. Priority Batch D — Crafting Taxonomy Macro Icons *(SVG Placeholders Active)*
*Optional glossy/matte tactile photo-cutout upgrades for the 8 SVGs in `assets/crafting/` (`1:1`, crisp white scissor-cut border on flat light-grey background):*

- [~] `assets/crafting/wire.jpg` — **Prompt:** Clipped vintage hardware catalog cutout of a coiled spool of frayed copper wire, glossy metallic sheen, crisp white scissor-cut border, centered on solid light-grey background.
- [~] `assets/crafting/hinges.jpg` — **Prompt:** Clipped vintage hardware catalog cutout of a pair of weathered brass cabinet hinges with patina rivets, matte-brass finish, crisp white scissor-cut border, centered on solid light-grey background.
- [~] `assets/crafting/gears.jpg` — **Prompt:** Clipped vintage watchmaker catalog cutout of three interlocking chipped brass clockwork gears, crisp metallic specular highlights, white scissor-cut border, centered on solid light-grey background.
- [~] `assets/crafting/springs.jpg` — **Prompt:** Clipped vintage hardware catalog cutout of coiled steel tension springs and a rusted mattress coil, crisp white scissor-cut border, centered on solid light-grey background.
- [~] `assets/crafting/filament.jpg` — **Prompt:** Clipped vintage electronics catalog cutout of a glowing tungsten light-bulb filament spool with glass collar, crisp white scissor-cut border, centered on solid light-grey background.
- [~] `assets/crafting/carbon.jpg` — **Prompt:** Clipped vintage industrial catalog cutout of a dense matte-black charred carbon composite plate, tactile matte texture, white scissor-cut border, centered on solid light-grey background.
- [~] `assets/crafting/zinc.jpg` — **Prompt:** Clipped vintage shipyard catalog cutout of a galvanized dull-silver zinc ingot and gutter scrap strip, crisp white scissor-cut border, centered on solid light-grey background.
- [~] `assets/crafting/aluminum.jpg` — **Prompt:** Clipped vintage catalog cutout of a riveted brushed-aluminum hull plate with a subtle glossy sheen, crisp white scissor-cut border, centered on solid light-grey background.
