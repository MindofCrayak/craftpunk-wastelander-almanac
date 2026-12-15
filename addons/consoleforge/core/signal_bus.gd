class_name CFSignalBus
extends RefCounted
## ConsoleForge v8.0 — N-to-M Pub/Sub SignalBus + Zero-Eval Expression Evaluator.
## 1:1 deterministic parity with src/core/signalBus.js.

signal signal_published(topic: String, value: Variant)
signal channel_changed(channel: String, value: Variant)

var topics: Dictionary = {}
var meta: Dictionary = {}
var channels: Dictionary = {}

func reset() -> void:
	topics.clear()
	meta.clear()
	channels.clear()
	signal_published.emit("*", null)

func publish(topic: String, value: Variant = true, source: String = "system") -> void:
	if topic.is_empty():
		return
	if topics.has(topic) and topics[topic] == value and meta.get(topic, {}).get("source", "") == source:
		return
	topics[topic] = value
	meta[topic] = { "source": source, "t": Time.get_ticks_msec() }
	signal_published.emit(topic, value)

func publish_many(topic_list: Array, value: Variant = true, source: String = "widget") -> void:
	for t in topic_list:
		publish(str(t), value, source)

func toggle(topic: String, source: String = "manual") -> bool:
	var next_val: bool = not bool(topics.get(topic, false))
	publish(topic, next_val, source)
	return next_val

func get_topic(topic: String, fallback: Variant = false) -> Variant:
	return topics[topic] if topics.has(topic) else fallback

func set_channel(channel_name: String, value: Variant, label_text: String = "") -> void:
	if channel_name.is_empty():
		return
	var prev: Dictionary = channels.get(channel_name, {})
	var lbl: String = label_text if not label_text.is_empty() else str(prev.get("label", str(value)))
	channels[channel_name] = { "value": value, "label": lbl }
	channel_changed.emit(channel_name, value)

func get_channel(channel_name: String, fallback: Variant = 0) -> Variant:
	if channels.has(channel_name):
		return channels[channel_name].get("value", fallback)
	return fallback

func eval_widget(widget_def: Dictionary) -> bool:
	if widget_def.is_empty() or not widget_def.has("listensTo"):
		return true
	var spec: Variant = widget_def["listensTo"]
	if spec is String:
		var s: String = spec.strip_edges()
		if s.is_empty():
			return true
		return evaluate_expr(s, topics)
	if spec is Dictionary:
		var mode: String = str(spec.get("mode", "ALL"))
		var list: Array = spec.get("topics", [])
		if list.is_empty():
			return true
		if mode == "ALL":
			for t in list:
				if not bool(topics.get(str(t), false)):
					return false
			return true
		if mode == "ANY":
			for t in list:
				if bool(topics.get(str(t), false)):
					return true
			return false
		if mode == "NONE":
			for t in list:
				if bool(topics.get(str(t), false)):
					return false
			return true
	return true

func snapshot() -> Dictionary:
	return topics.duplicate(true)

static func evaluate_expr(expr: String, topic_map: Dictionary) -> bool:
	var s: String = expr.strip_edges()
	if s.is_empty():
		return true
	var toks: Array = _tokenize(s)
	var state: Dictionary = { "p": 0, "toks": toks, "topics": topic_map }
	return bool(_parse_or(state))

static func _tokenize(s: String) -> Array:
	var toks: Array = []
	var i: int = 0
	var n: int = s.length()
	while i < n:
		var c: String = s.substr(i, 1)
		if c == " " or c == "\t" or c == "\n" or c == "\r":
			i += 1
			continue
		if i + 2 <= n:
			var two: String = s.substr(i, 2)
			if two in ["&&", "||", ">=", "<=", "==", "!="]:
				toks.append(two)
				i += 2
				continue
		if c in ["!", "(", ")", ">", "<"]:
			toks.append(c)
			i += 1
			continue
		if _is_digit(c) or c == ".":
			var j: int = i
			while j < n and (_is_digit(s.substr(j, 1)) or s.substr(j, 1) == "."):
				j += 1
			toks.append({ "n": float(s.substr(i, j - i)) })
			i = j
			continue
		if _is_ident_start(c):
			var j: int = i
			while j < n and _is_ident_char(s.substr(j, 1)):
				j += 1
			toks.append({ "id": s.substr(i, j - i) })
			i = j
			continue
		i += 1
	return toks

static func _is_digit(c: String) -> bool:
	var code: int = c.unicode_at(0)
	return code >= 48 and code <= 57

static func _is_ident_start(c: String) -> bool:
	var code: int = c.unicode_at(0)
	return (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code == 95

static func _is_ident_char(c: String) -> bool:
	return _is_ident_start(c) or _is_digit(c) or c == "."

static func _peek(st: Dictionary) -> Variant:
	var p: int = st["p"]
	var toks: Array = st["toks"]
	return toks[p] if p < toks.size() else null

static func _take(st: Dictionary) -> Variant:
	var v: Variant = _peek(st)
	st["p"] = int(st["p"]) + 1
	return v

static func _parse_or(st: Dictionary) -> Variant:
	var v: Variant = _parse_and(st)
	while _peek(st) == "||":
		_take(st)
		var r: Variant = _parse_and(st)
		v = bool(v) or bool(r)
	return v

static func _parse_and(st: Dictionary) -> Variant:
	var v: Variant = _parse_cmp(st)
	while _peek(st) == "&&":
		_take(st)
		var r: Variant = _parse_cmp(st)
		v = bool(v) and bool(r)
	return v

static func _parse_cmp(st: Dictionary) -> Variant:
	var l: Variant = _parse_unary(st)
	var op: Variant = _peek(st)
	if op is String and op in [">=", "<=", "==", "!=", ">", "<"]:
		_take(st)
		var r: Variant = _parse_unary(st)
		if op == ">=":
			return float(l) >= float(r)
		if op == "<=":
			return float(l) <= float(r)
		if op == ">":
			return float(l) > float(r)
		if op == "<":
			return float(l) < float(r)
		if op == "==":
			return l == r or str(l) == str(r)
		if op == "!=":
			return not (l == r or str(l) == str(r))
	return l

static func _parse_unary(st: Dictionary) -> Variant:
	var p: Variant = _peek(st)
	if p == "!":
		_take(st)
		return not bool(_parse_unary(st))
	if p == "(":
		_take(st)
		var v: Variant = _parse_or(st)
		if _peek(st) == ")":
			_take(st)
		return v
	var t: Variant = _take(st)
	if t == null:
		return false
	if t is Dictionary:
		if t.has("n"):
			return t["n"]
		if t.has("id"):
			var ident: String = str(t["id"])
			if ident == "true":
				return true
			if ident == "false":
				return false
			var tmap: Dictionary = st["topics"]
			return tmap[ident] if tmap.has(ident) else false
	return false
