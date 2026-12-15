class_name CFInventoryStore
extends RefCounted
## ConsoleForge v8.0 — Stateful Hardware Inventory, Card Binder, Cassette Jump Drives & Edge Attachments.
## 1:1 parity with src/core/inventoryStore (in signalBus.js).

signal inventory_changed()
signal attachment_changed(port_id: String, part_id: String, plugged: bool)
signal cassette_changed(cassette_id: String, app_id: String)

var items: Array = []
var selected_id: String = ""
var plugged_ports: Dictionary = {} # port_id -> part dict
var zone_map: Dictionary = {}      # item_id -> "BAG" | "BINDER" | "DECK"
var active_cassette: Dictionary = {}

func reset(initial_items: Array = []) -> void:
	items = initial_items.duplicate(true)
	selected_id = str(items[0].get("id", "")) if not items.is_empty() else ""
	plugged_ports.clear()
	zone_map.clear()
	active_cassette.clear()
	inventory_changed.emit()

func add(item: Dictionary) -> void:
	var key: String = str(item.get("itemId", item.get("id", "")))
	if key.is_empty():
		return
	for ex in items:
		var ex_key: String = str(ex.get("itemId", ex.get("id", "")))
		if ex_key == key and ex.get("intact", true) == item.get("intact", true) and int(ex.get("charge", 100)) == int(item.get("charge", 100)):
			ex["qty"] = int(ex.get("qty", 1)) + int(item.get("qty", 1))
			inventory_changed.emit()
			return
	var copy: Dictionary = item.duplicate(true)
	copy["itemId"] = key
	if not copy.has("id"):
		copy["id"] = key
	if not copy.has("qty"):
		copy["qty"] = 1
	if not copy.has("intact"):
		copy["intact"] = true
	if not copy.has("charge"):
		copy["charge"] = 100
	items.append(copy)
	inventory_changed.emit()

func take(item_id: String) -> Dictionary:
	for i in range(items.size()):
		var it: Dictionary = items[i]
		if str(it.get("id", "")) == item_id or str(it.get("itemId", "")) == item_id:
			var out: Dictionary = it.duplicate(true)
			out["qty"] = 1
			if int(it.get("qty", 1)) > 1:
				it["qty"] = int(it["qty"]) - 1
			else:
				items.remove_at(i)
			if selected_id == item_id and get_by_id(item_id).is_empty():
				selected_id = str(items[0].get("id", "")) if not items.is_empty() else ""
			inventory_changed.emit()
			return out
	return {}

func get_by_id(item_id: String) -> Dictionary:
	for it in items:
		if str(it.get("id", "")) == item_id or str(it.get("itemId", "")) == item_id:
			return it
	return {}

func plug_port(port_id: String, part: Dictionary, signal_bus: CFSignalBus = null) -> bool:
	if port_id.is_empty():
		return false
	if part.is_empty():
		if plugged_ports.has(port_id):
			var prev: Dictionary = plugged_ports[port_id]
			var prev_id: String = str(prev.get("itemId", prev.get("id", "")))
			plugged_ports.erase(port_id)
			add(prev)
			attachment_changed.emit(port_id, prev_id, false)
			_sync_capabilities(signal_bus, port_id, false)
			inventory_changed.emit()
			return true
		return false
	plugged_ports[port_id] = part.duplicate(true)
	var pid: String = str(part.get("itemId", part.get("id", "")))
	attachment_changed.emit(port_id, pid, true)
	_sync_capabilities(signal_bus, port_id, true)
	inventory_changed.emit()
	return true

func insert_cassette(cassette: Dictionary, signal_bus: CFSignalBus = null) -> bool:
	if cassette.is_empty():
		return false
	if not CFPartRegistry.part_fits_socket(cassette, "cassette_bay"):
		return false
	if not active_cassette.is_empty():
		add(active_cassette)
	active_cassette = cassette.duplicate(true)
	var cid: String = str(active_cassette.get("partClass", active_cassette.get("id", "")))
	var spec: Dictionary = CFPartRegistry.PART_CLASSES.get(cid, {})
	var app_id: String = str(active_cassette.get("app", spec.get("app", cid)))
	if signal_bus != null:
		signal_bus.publish("cassette.active", app_id, "cassette_bay")
		for cap in CFPartRegistry.capabilities_of_part(active_cassette):
			signal_bus.publish("capability." + cap, true, "cassette_bay")
	cassette_changed.emit(cid, app_id)
	inventory_changed.emit()
	return true

func active_capabilities() -> Array[String]:
	var caps: Array[String] = []
	for p in plugged_ports.values():
		for c in CFPartRegistry.capabilities_of_part(p):
			if not (c in caps):
				caps.append(c)
	if not active_cassette.is_empty():
		for c in CFPartRegistry.capabilities_of_part(active_cassette):
			if not (c in caps):
				caps.append(c)
	return caps

func has_capability(cap: String) -> bool:
	return cap in active_capabilities()

func move_to_zone(item_id: String, zone: String) -> void:
	zone_map[item_id] = zone
	inventory_changed.emit()

func items_in_zone(zone: String = "BAG") -> Array:
	var out: Array = []
	for it in items:
		var key: String = str(it.get("itemId", it.get("id", "")))
		if str(zone_map.get(key, "BAG")) == zone:
			out.append(it)
	return out

func item_ids_sorted() -> Array[String]:
	var out: Array[String] = []
	for it in items:
		out.append(str(it.get("itemId", it.get("id", ""))))
	out.sort()
	return out

func _sync_capabilities(signal_bus: CFSignalBus, port_id: String, connected: bool) -> void:
	if signal_bus == null:
		return
	signal_bus.publish("port." + port_id + ".connected", connected, port_id)
	var caps: Array[String] = active_capabilities()
	for c in ["uv", "xray", "hacking_link", "scomp_auth", "external_power", "camera", "uv_auth", "rift_geiger"]:
		signal_bus.publish("capability." + c, c in caps, "ports")
