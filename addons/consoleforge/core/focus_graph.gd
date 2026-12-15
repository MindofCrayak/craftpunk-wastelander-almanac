class_name CFFocusGraph
extends RefCounted
## ConsoleForge v8.0 — Declarative Spatial Gamepad Focus Graph Builder for Godot Control nodes.
## Auto-wires focus_neighbor_left/right/top/bottom from canvas widget rects.

const INTERACTIVE_TYPES: Array[String] = [
	"button", "toggle_switch", "guarded_toggle", "estop", "canopy_keylock", "keypad",
	"radial_dial", "thumbwheel", "slider", "nav_pad", "stepper_rocker", "radio_bank", "xy_pad",
	"book_spread", "scroll_letter", "ledger_table", "clue_card", "keycard_prop", "inventory_grid",
	"webhook_feed", "desk_drawer", "desk_cubby", "port_socket", "container_slot", "media_drive",
]

static func wire_controls(widget_defs: Array, controls_by_id: Dictionary) -> Array[String]:
	var nodes: Array[Dictionary] = []
	for w in widget_defs:
		if not (w is Dictionary):
			continue
		var wid: String = str(w.get("id", ""))
		if not controls_by_id.has(wid):
			continue
		if not (str(w.get("type", "")) in INTERACTIVE_TYPES):
			continue
		var r: Dictionary = w.get("rect", {})
		var rx: float = float(r.get("x", 0))
		var ry: float = float(r.get("y", 0))
		var rw: float = float(r.get("w", 40))
		var rh: float = float(r.get("h", 40))
		nodes.append({
			"id": wid,
			"x0": rx, "y0": ry, "x1": rx + rw, "y1": ry + rh,
			"cx": rx + rw * 0.5,
			"cy": ry + rh * 0.5,
			"explicit": w.get("focusNeighbors", {}),
		})
	nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var band_a: int = int(floor(float(a["cy"]) / 48.0))
		var band_b: int = int(floor(float(b["cy"]) / 48.0))
		return float(a["cx"]) < float(b["cx"]) if band_a == band_b else band_a < band_b
	)
	var order: Array[String] = []
	for n in nodes:
		var wid: String = str(n["id"])
		order.append(wid)
		var ctrl: Control = controls_by_id[wid]
		ctrl.focus_mode = Control.FOCUS_ALL
		var exp: Dictionary = n["explicit"] if n["explicit"] is Dictionary else {}
		for dir in ["left", "right", "up", "down"]:
			var target_id: String = str(exp.get(dir, ""))
			if target_id.is_empty() or not controls_by_id.has(target_id):
				target_id = _best_neighbor(n, nodes, dir)
			if not target_id.is_empty() and controls_by_id.has(target_id):
				var target_ctrl: Control = controls_by_id[target_id]
				var np: NodePath = ctrl.get_path_to(target_ctrl)
				if dir == "left":
					ctrl.focus_neighbor_left = np
				elif dir == "right":
					ctrl.focus_neighbor_right = np
				elif dir == "up":
					ctrl.focus_neighbor_top = np
				elif dir == "down":
					ctrl.focus_neighbor_bottom = np
	return order

static func _axis_gap(a0: float, a1: float, b0: float, b1: float) -> float:
	if a1 < b0:
		return b0 - a1
	if b1 < a0:
		return a0 - b1
	return 0.0

static func _best_neighbor(src: Dictionary, candidates: Array[Dictionary], dir: String) -> String:
	var best_id: String = ""
	var best_score: float = INF
	for c in candidates:
		if c["id"] == src["id"]:
			continue
		var dx: float = float(c["cx"]) - float(src["cx"])
		var dy: float = float(c["cy"]) - float(src["cy"])
		var primary: float = 0.0
		var perp_gap: float = 0.0
		var tie: float = 0.0
		if dir == "right":
			if dx <= 4.0: continue
			primary = dx
			perp_gap = _axis_gap(float(src["y0"]), float(src["y1"]), float(c["y0"]), float(c["y1"]))
			tie = absf(dy) * 0.15
		elif dir == "left":
			if dx >= -4.0: continue
			primary = -dx
			perp_gap = _axis_gap(float(src["y0"]), float(src["y1"]), float(c["y0"]), float(c["y1"]))
			tie = absf(dy) * 0.15
		elif dir == "down":
			if dy <= 4.0: continue
			primary = dy
			perp_gap = _axis_gap(float(src["x0"]), float(src["x1"]), float(c["x0"]), float(c["x1"]))
			tie = absf(dx) * 0.15
		elif dir == "up":
			if dy >= -4.0: continue
			primary = -dy
			perp_gap = _axis_gap(float(src["x0"]), float(src["x1"]), float(c["x0"]), float(c["x1"]))
			tie = absf(dx) * 0.15
		var score: float = primary + perp_gap * 2.5 + tie
		if score < best_score:
			best_score = score
			best_id = str(c["id"])
	return best_id
