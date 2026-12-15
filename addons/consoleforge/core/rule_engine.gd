class_name CFRuleEngine
extends RefCounted
## ConsoleForge v8.3 — Declarative IFTTT Conditional Narrative Router & Timed Boot Macros.
## 1:1 parity with src/core/ruleEngine.js (zero eval, Action Numbers, Tags, ALL/ANY conditions,
## context-aware Port/Cassette routing, THEN/OTHERWISE branches, and Motion OFF instant macros).

signal rule_triggered(rule_id: String)
signal action_executed(action: Dictionary, source_id: String)
signal narrative_action_emitted(action_number: String, tags: Array, payload: Dictionary, rule_id: String)
signal menu_routed(target: String, menu_id: String)
signal download_allowed(item_id: String, label: String)

var signal_bus: CFSignalBus
var rules: Array = []
var macros: Array = []
var motion_enabled: bool = true
var active: bool = true
var active_layer: String = "L1"
var auth_count: int = 0

var connected_ports: Dictionary = {}
var active_port: String = ""
var loaded_cassettes: Array = []
var inventory: Array = []
var available_downloads: Array = []
var active_menus: Dictionary = {}
var fired_actions: Dictionary = {}
var fired_tags: Dictionary = {}

var _prev_state: Dictionary = {}
var _fired_once: Dictionary = {}
var _pending_macro_steps: Array = []
var _dispatch_depth: int = 0

const SFX_ALIASES: Dictionary = {
	"error_buzz": "deny",
	"buzzer": "deny",
	"chime": "ok",
	"confirm": "ok",
	"click": "relay_click",
	"clunk": "heavy_clunk",
	"latch": "cover_flip",
	"beep": "key_tick",
}

func _init(bus: CFSignalBus) -> void:
	signal_bus = bus

func configure(station_rules: Array, station_macros: Array = []) -> void:
	rules = station_rules.duplicate(true)
	macros = station_macros.duplicate(true)
	reset()

func reset() -> void:
	_prev_state.clear()
	_fired_once.clear()
	_pending_macro_steps.clear()
	connected_ports.clear()
	active_port = ""
	loaded_cassettes.clear()
	available_downloads.clear()
	active_menus.clear()
	fired_actions.clear()
	fired_tags.clear()
	_dispatch_depth = 0

func connect_port(source_id: String, port_value: String) -> void:
	var src: String = source_id if not source_id.is_empty() else "data_jack_1"
	var val: String = port_value if not port_value.is_empty() else src
	connected_ports[src] = val
	active_port = val
	signal_bus.publish("port.active", val, src)
	signal_bus.publish("port." + src + ".connected", true, src)
	signal_bus.publish("port." + src + ".value", val, src)
	signal_bus.publish("port." + val + ".connected", true, src)
	dispatch_event("port_connected", { "source": src, "value": val })

func disconnect_port(source_id: String) -> void:
	var src: String = source_id if not source_id.is_empty() else "data_jack_1"
	var prev: String = str(connected_ports.get(src, ""))
	connected_ports.erase(src)
	signal_bus.publish("port." + src + ".connected", false, src)
	if not prev.is_empty():
		signal_bus.publish("port." + prev + ".connected", false, src)
	if active_port == prev:
		active_port = str(connected_ports.values()[0]) if not connected_ports.is_empty() else ""
		signal_bus.publish("port.active", active_port, src)
	if not prev.is_empty():
		dispatch_event("port_disconnected", { "source": src, "value": prev })

func insert_cassette(cassette_id: String, source_id: String = "media_drive") -> void:
	var cid: String = cassette_id.strip_edges()
	if cid.is_empty():
		return
	if not loaded_cassettes.has(cid):
		loaded_cassettes.append(cid)
	signal_bus.publish("cassette.active", cid, source_id)
	signal_bus.publish("cassette." + cid + ".loaded", true, source_id)
	dispatch_event("cassette_inserted", { "source": source_id, "value": cid })

func eject_cassette(cassette_id: String, source_id: String = "media_drive") -> void:
	var cid: String = cassette_id.strip_edges()
	loaded_cassettes.erase(cid)
	signal_bus.publish("cassette." + cid + ".loaded", false, source_id)
	var next_c: String = str(loaded_cassettes[0]) if not loaded_cassettes.is_empty() else ""
	signal_bus.publish("cassette.active", next_c, source_id)

func _compare_op(actual: Variant, op: String, expected: Variant) -> bool:
	var norm_op: String = op if not op.is_empty() else "=="
	if norm_op == "truthy":
		return bool(actual)
	if norm_op == "falsy":
		return not bool(actual)
	if norm_op == "contains":
		return str(actual).to_lower().contains(str(expected).to_lower())
	var a_str: String = str(actual)
	var e_str: String = str(expected)
	var both_num: bool = a_str.is_valid_float() and e_str.is_valid_float()
	if norm_op == ">":
		return float(a_str) > float(e_str) if both_num else a_str > e_str
	if norm_op == "<":
		return float(a_str) < float(e_str) if both_num else a_str < e_str
	if norm_op == ">=":
		return float(a_str) >= float(e_str) if both_num else a_str >= e_str
	if norm_op == "<=":
		return float(a_str) <= float(e_str) if both_num else a_str <= e_str
	var eq: bool = (float(a_str) == float(e_str)) if both_num else (a_str.to_lower() == e_str.to_lower())
	return (not eq) if norm_op == "!=" else eq

func _has_cassette(cassette_id: String) -> bool:
	var want: String = cassette_id.strip_edges().to_lower()
	if want.is_empty():
		return not loaded_cassettes.is_empty()
	for c in loaded_cassettes:
		if str(c).to_lower() == want:
			return true
	if str(signal_bus.topics.get("cassette.active", "")).to_lower() == want:
		return true
	if bool(signal_bus.topics.get("cassette." + cassette_id + ".loaded", false)):
		return true
	return false

func _has_item(item_ref: String) -> bool:
	var want: String = item_ref.strip_edges().to_lower()
	if want.is_empty():
		return not inventory.is_empty()
	for it in inventory:
		if it is Dictionary:
			for k in ["itemId", "id", "partClass", "label", "name"]:
				if str(it.get(k, "")).to_lower() == want:
					return true
		elif str(it).to_lower() == want:
			return true
	return false

func evaluate_condition(cond: Dictionary, ctx: Dictionary = {}) -> bool:
	var ctype: String = str(cond.get("type", ""))
	if ctype.is_empty():
		return true
	var op: String = str(cond.get("op", "=="))
	var val: Variant = cond.get("value", true)
	if ctype == "connected_port":
		var want: String = str(val).strip_edges()
		var cur_port: String = str(ctx.get("value", "")) if str(ctx.get("event", "")) == "port_connected" and ctx.has("value") else (active_port if not active_port.is_empty() else str(signal_bus.topics.get("port.active", "")))
		var connected_match: bool = (not cur_port.is_empty() and cur_port.to_lower() == want.to_lower()) or bool(signal_bus.topics.get("port." + want + ".connected", false))
		if not connected_match:
			for pv in connected_ports.values():
				if str(pv).to_lower() == want.to_lower():
					connected_match = true
					break
		if op == "!=":
			return not connected_match
		if op == "==":
			return connected_match
		return _compare_op(cur_port, op, want)
	elif ctype == "has_cassette":
		var loaded: bool = _has_cassette(str(val))
		return (not loaded) if (op == "!=" or op == "falsy") else loaded
	elif ctype == "has_item":
		var present: bool = _has_item(str(val))
		return (not present) if (op == "!=" or op == "falsy") else present
	elif ctype == "port_plugged":
		var pid: String = str(cond.get("target", cond.get("key", val))).strip_edges()
		var plugged: bool = connected_ports.has(pid) or bool(signal_bus.topics.get("port." + pid + ".connected", false))
		return (not plugged) if (op == "!=" or op == "falsy") else plugged
	elif ctype == "signal" or ctype == "topic" or ctype == "flag":
		var raw_k: String = str(cond.get("key", cond.get("target", "")))
		var k: String = ("flag." + raw_k) if (ctype == "flag" and not raw_k.begins_with("flag.")) else raw_k
		return _compare_op(signal_bus.topics.get(k, false), op, val)
	elif ctype == "channel":
		var ch: String = str(cond.get("key", cond.get("target", "")))
		return _compare_op(signal_bus.get_channel(ch, 0), op, val)
	elif ctype == "action_fired":
		var anum: String = str(val).strip_edges()
		var fired: bool = fired_actions.has(anum) or bool(signal_bus.topics.get("action." + anum, false))
		return (not fired) if (op == "!=" or op == "falsy") else fired
	elif ctype == "tag_fired":
		var tg: String = str(val).strip_edges()
		var fired_t: bool = fired_tags.has(tg) or bool(signal_bus.topics.get("tag." + tg, false))
		return (not fired_t) if (op == "!=" or op == "falsy") else fired_t
	elif ctype == "layer":
		return _compare_op(active_layer, op, val)
	elif ctype == "auth_count":
		return _compare_op(auth_count, op, int(val))
	elif ctype == "expr":
		return CFSignalBus.evaluate_expr(str(val), signal_bus.topics)
	return true

func evaluate_conditions(conditions: Array, match_mode: String = "ALL", ctx: Dictionary = {}) -> bool:
	if conditions.is_empty():
		return true
	var mode: String = match_mode.to_upper()
	if mode == "ANY":
		for c in conditions:
			if c is Dictionary and evaluate_condition(c, ctx):
				return true
		return false
	for c in conditions:
		if c is Dictionary and not evaluate_condition(c, ctx):
			return false
	return true

func _run_rule(rule: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var rid: String = str(rule.get("id", "rule"))
	var conds: Array = rule.get("conditions", [])
	var mm: String = str(rule.get("matchMode", "ALL"))
	var matched: bool = evaluate_conditions(conds, mm, ctx)
	if matched and bool(rule.get("once", false)):
		_fired_once[rid] = true
	if matched:
		var anum: String = str(rule.get("actionNumber", ""))
		if not anum.is_empty():
			fired_actions[anum] = true
		for tg in rule.get("tags", []):
			if not str(tg).is_empty():
				fired_tags[str(tg)] = true
	rule_triggered.emit(rid)
	var branch: Array = rule.get("then", []) if matched else rule.get("otherwise", [])
	for act in branch:
		if act is Dictionary:
			execute_action(act, "rule:" + rid, rule)
	return { "matched": matched, "ran": "then" if matched else "otherwise", "action_count": branch.size() }

func dispatch_event(event_name: String, ctx: Dictionary = {}) -> Array:
	var results: Array = []
	if not active or rules.is_empty() or _dispatch_depth >= 6:
		return results
	_dispatch_depth += 1
	var full_ctx: Dictionary = ctx.duplicate()
	full_ctx["event"] = event_name
	for rule in rules:
		if not (rule is Dictionary) or rule.get("enabled", true) == false:
			continue
		var w: Variant = rule.get("when", null)
		if not (w is Dictionary):
			continue
		var rid: String = str(rule.get("id", event_name))
		if bool(rule.get("once", false)) and _fired_once.has(rid):
			continue
		if str(w.get("event", "")) != event_name:
			continue
		var w_src: String = str(w.get("source", ""))
		if not w_src.is_empty() and w_src != "*" and str(ctx.get("source", "")) != w_src:
			continue
		if w.has("value"):
			var w_val: String = str(w.get("value", ""))
			if not w_val.is_empty() and w_val != "*" and w_val.to_lower() != str(ctx.get("value", "")).to_lower():
				continue
		_prev_state[rid] = true
		results.append(_run_rule(rule, full_ctx))
	_dispatch_depth -= 1
	return results

func evaluate() -> void:
	if not active or rules.is_empty():
		return
	for rule in rules:
		if not (rule is Dictionary) or rule.get("enabled", true) == false:
			continue
		var w: Variant = rule.get("when", "")
		if not (w is String):
			continue
		var expr: String = str(w).strip_edges()
		if expr.is_empty():
			continue
		var rid: String = str(rule.get("id", expr))
		if bool(rule.get("once", false)) and _fired_once.has(rid):
			continue
		var now_val: bool = CFSignalBus.evaluate_expr(expr, signal_bus.topics)
		var prev_val: bool = bool(_prev_state.get(rid, false))
		_prev_state[rid] = now_val
		if now_val and not prev_val:
			_run_rule(rule, { "event": "signal", "expr": expr })

func execute_action(act: Dictionary, source_id: String = "rule", rule: Dictionary = {}) -> void:
	var t: String = str(act.get("action", act.get("type", "")))
	if t == "show_menu":
		var tgt: String = str(act.get("target", act.get("targetId", "main_screen")))
		var mid: String = str(act.get("menuId", act.get("value", "main")))
		active_menus[tgt] = mid
		active_menus["__last__"] = mid
		signal_bus.publish("menu.active", mid, source_id)
		signal_bus.publish("menu." + tgt + ".active", mid, source_id)
		menu_routed.emit(tgt, mid)
	elif t == "allow_download":
		var iid: String = str(act.get("itemId", act.get("id", "file_1")))
		var lbl: String = str(act.get("label", iid))
		available_downloads.append({ "itemId": iid, "label": lbl })
		signal_bus.publish("download." + iid + ".allowed", true, source_id)
		signal_bus.publish("download.last", iid, source_id)
		download_allowed.emit(iid, lbl)
	elif t == "emit_action":
		var anum: String = str(act.get("actionNumber", rule.get("actionNumber", "")))
		var tgs: Array = act.get("tags", rule.get("tags", []))
		var payload: Dictionary = act.get("payload", {})
		if not anum.is_empty():
			fired_actions[anum] = true
			signal_bus.publish("action." + anum, true, source_id)
		for tg in tgs:
			if not str(tg).is_empty():
				fired_tags[str(tg)] = true
				signal_bus.publish("tag." + str(tg), true, source_id)
		narrative_action_emitted.emit(anum, tgs, payload, str(rule.get("id", source_id)))
		if not anum.is_empty():
			dispatch_event("action_emitted", { "source": str(rule.get("id", source_id)), "value": anum, "tags": tgs, "payload": payload })
	elif t == "grant_item":
		var gid: String = str(act.get("itemId", act.get("id", "item")))
		inventory.append({ "itemId": gid, "label": str(act.get("label", gid)), "partClass": str(act.get("partClass", "clue")) })
	elif t == "set_flag":
		var fk: String = str(act.get("flag", act.get("topic", act.get("key", ""))))
		if not fk.is_empty():
			var full_fk: String = fk if fk.begins_with("flag.") else ("flag." + fk)
			signal_bus.publish(full_fk, act.get("value", true), source_id)
	elif t == "publish":
		var topic: String = str(act.get("topic", ""))
		if not topic.is_empty():
			signal_bus.publish(topic, act.get("value", true), source_id)
	elif t == "setChannel":
		var ch: String = str(act.get("channel", ""))
		if not ch.is_empty():
			signal_bus.set_channel(ch, act.get("value", 1), str(act.get("label", act.get("value", 1))))
	elif t == "setLayer":
		var ly: String = str(act.get("layer", ""))
		if not ly.is_empty():
			active_layer = ly
	elif t == "runMacro":
		var mid_m: String = str(act.get("macroId", ""))
		if not mid_m.is_empty():
			run_macro(mid_m)
	elif t == "sfx" or t == "play_sound":
		var raw_cue: String = str(act.get("cue", "relay_click"))
		act = act.duplicate()
		act["resolvedCue"] = str(SFX_ALIASES.get(raw_cue, raw_cue))
	action_executed.emit(act, source_id)

func run_macro(macro_id: String) -> bool:
	var target: Dictionary = {}
	for m in macros:
		if m is Dictionary and str(m.get("id", "")) == macro_id:
			target = m
			break
	if target.is_empty():
		return false
	var steps: Array = target.get("steps", [])
	for step in steps:
		if not (step is Dictionary):
			continue
		var delay_ms: float = 0.0 if not motion_enabled else maxf(0.0, float(step.get("delayMs", 0.0)))
		if delay_ms <= 0.0:
			execute_action(step, "macro:" + macro_id)
		else:
			_pending_macro_steps.append({ "remaining": delay_ms / 1000.0, "step": step, "source": "macro:" + macro_id })
	return true

func tick(delta: float) -> void:
	if _pending_macro_steps.is_empty():
		return
	var i: int = _pending_macro_steps.size() - 1
	while i >= 0:
		var entry: Dictionary = _pending_macro_steps[i]
		entry["remaining"] = float(entry["remaining"]) - delta
		if float(entry["remaining"]) <= 0.0:
			_pending_macro_steps.remove_at(i)
			execute_action(entry["step"], str(entry["source"]))
		i -= 1
