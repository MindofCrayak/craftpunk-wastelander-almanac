class_name CFPartRegistry
extends RefCounted
## ConsoleForge v8.0 — Typed Sockets, Cassette Jump Drives & Pluggable Edge Attachments.
## 1:1 parity with src/core/partRegistry.js.

const PART_CLASSES: Dictionary = {
	"cell_9v": { "label": "9V Reserve Cell", "kind": "battery", "category": "POWER", "capabilities": ["aux_power"] },
	"fuse_24v": { "label": "24V Glass Vacuum Fuse", "kind": "fuse", "category": "PARTS", "capabilities": [] },
	"power_core": { "label": "Mag-Lock Power Core", "kind": "core", "category": "CORE", "capabilities": ["main_power"] },
	"aether_crystal": { "label": "Aether Focus Crystal", "kind": "crystal", "category": "CORE", "capabilities": ["carrier_sync"] },
	"data_card": { "label": "Security Access Keycard", "kind": "card", "category": "AUTH", "capabilities": ["auth_token"] },
	"holotape": { "label": "Data Tape Cassette", "kind": "holotape", "category": "DATA", "capabilities": ["data_log"] },
	"pwr_lead": { "label": "External Power Lead", "kind": "cable", "category": "CABLE", "capabilities": ["external_power"] },
	"data_patch_cable": { "label": "Data Patch Bridge Cable", "kind": "cable", "category": "CABLE", "capabilities": ["hacking_link"] },
	"scomp_slicer_dongle": { "label": "Data Slicer Dongle", "kind": "dongle", "category": "DONGLE", "capabilities": ["hacking_link", "data_jack_auth"] },
	"borescope_uv_xray_cam": { "label": "UV / X-Ray Borescope", "kind": "dongle", "category": "DONGLE", "capabilities": ["uv", "xray"] },
	# Cassette Jump Drives
	"cassette_deckbuilder": { "label": "Cryptid Deck Builder Tape", "kind": "cassette", "category": "CASSETTE", "app": "deckbuilder", "capabilities": ["app_deckbuilder"] },
	"cassette_case_log": { "label": "Clue & Case Log Tape", "kind": "cassette", "category": "CASSETTE", "app": "case_log", "capabilities": ["app_case_log"] },
	"cassette_bootleg_app": { "label": "Bootleg Cracker Tape", "kind": "cassette", "category": "CASSETTE", "app": "bootleg", "capabilities": ["app_bootleg"] },
	# Physical Edge Attachments
	"att_camera": { "label": "Field Lens Attachment", "kind": "attachment", "category": "ATTACH", "capabilities": ["camera"] },
	"att_uv_card_scanner": { "label": "UV Card-Authenticator", "kind": "attachment", "category": "ATTACH", "capabilities": ["uv_auth", "uv"] },
	"att_rift_geiger": { "label": "Rift Geiger Counter", "kind": "attachment", "category": "ATTACH", "capabilities": ["rift_geiger"] },
}

const SOCKET_COMPAT: Dictionary = {
	"battery_bay": ["cell_9v"],
	"battery": ["cell_9v"],
	"fuse_holder": ["fuse_24v"],
	"fuse": ["fuse_24v"],
	"core_bay": ["power_core"],
	"crystal_socket": ["aether_crystal"],
	"crystal": ["aether_crystal"],
	"media_slot": ["data_card", "holotape", "cassette_deckbuilder", "cassette_case_log", "cassette_bootleg_app"],
	"cassette_bay": ["cassette_deckbuilder", "cassette_case_log", "cassette_bootleg_app", "holotape"],
	"card": ["data_card"],
	"holotape": ["holotape", "cassette_deckbuilder", "cassette_case_log", "cassette_bootleg_app"],
	"usb_c": ["borescope_uv_xray_cam", "data_patch_cable", "scomp_slicer_dongle", "att_camera", "att_uv_card_scanner", "att_rift_geiger"],
	"data_jack": ["scomp_slicer_dongle", "data_patch_cable"],
	"slicer_port": ["scomp_slicer_dongle", "data_patch_cable"],
	"scomp": ["scomp_slicer_dongle", "data_patch_cable"],
	"pwr": ["pwr_lead", "cell_9v"],
	"ant": ["borescope_uv_xray_cam", "data_patch_cable", "att_rift_geiger"],
	"edge_attach": ["att_camera", "att_uv_card_scanner", "att_rift_geiger", "borescope_uv_xray_cam"],
	"expansion": ["borescope_uv_xray_cam", "data_patch_cable", "scomp_slicer_dongle", "pwr_lead", "att_camera", "att_uv_card_scanner", "att_rift_geiger"],
}

static func create_part_instance(part_class: String, overrides: Dictionary = {}) -> Dictionary:
	var spec: Dictionary = PART_CLASSES.get(part_class, { "label": part_class, "kind": part_class, "category": "PARTS", "capabilities": [] })
	var pid: String = str(overrides.get("itemId", overrides.get("id", part_class)))
	var out: Dictionary = {
		"itemId": pid,
		"id": str(overrides.get("id", pid)),
		"partClass": part_class,
		"kind": str(overrides.get("kind", spec.get("kind", part_class))),
		"category": str(overrides.get("category", spec.get("category", "PARTS"))),
		"name": str(overrides.get("name", spec.get("label", part_class))),
		"label": str(overrides.get("label", str(spec.get("label", part_class)).to_upper())),
		"charge": int(overrides.get("charge", 100)),
		"intact": bool(overrides.get("intact", true)),
		"qty": int(overrides.get("qty", 1)),
		"lore": str(overrides.get("lore", str(spec.get("label", part_class)) + " hardware module.")),
	}
	for k in overrides.keys():
		out[k] = overrides[k]
	return out

static func part_fits_socket(part: Dictionary, socket_class: String) -> bool:
	if part.is_empty():
		return false
	if socket_class.is_empty() or socket_class == "any":
		return true
	var norm: String = socket_class.to_lower().strip_edges().replace("-", "_").replace(" ", "_")
	if SOCKET_COMPAT.has(norm):
		var allowed: Array = SOCKET_COMPAT[norm]
		var pcls: String = str(part.get("partClass", ""))
		if not pcls.is_empty() and pcls in allowed:
			return true
		var pkind: String = str(part.get("kind", ""))
		if not pkind.is_empty():
			for pc in allowed:
				if str(PART_CLASSES.get(pc, {}).get("kind", "")) == pkind:
					return true
	return str(part.get("partClass", "")) == norm or str(part.get("kind", "")) == norm or str(part.get("category", "")).to_lower() == norm

static func capabilities_of_part(part: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if part.is_empty() or part.get("intact", true) == false:
		return out
	var spec: Dictionary = PART_CLASSES.get(str(part.get("partClass", "")), {})
	for c in spec.get("capabilities", []):
		var s: String = str(c)
		if not (s in out):
			out.append(s)
	for c in part.get("capabilities", []):
		var s: String = str(c)
		if not (s in out):
			out.append(s)
	return out
