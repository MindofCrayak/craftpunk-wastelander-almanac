class_name OwlDialogueParser
extends Node
## Archimedes-meets-The-Board glitch-speech parser for the Mechanical Owl.
## Resolves < primary/shadow > tokens to lucid bold text once owl_skull_repaired is true.


static func format_owl_line(raw_line: String) -> Dictionary:
	var is_repaired: bool = WorldLedger.get_flag("owl_skull_repaired", false)
	var regex := RegEx.new()
	regex.compile("<\\s*([^/>]+?)\\s*/\\s*([^>]+?)\\s*>")

	var glitch_timestamps: Array[int] = []
	var output_bbcode: String = raw_line
	var matches: Array[RegExMatch] = regex.search_all(raw_line)

	for i in range(matches.size() - 1, -1, -1):
		var m: RegExMatch = matches[i]
		var primary_word: String = m.get_string(1).strip_edges()
		var shadow_word: String = m.get_string(2).strip_edges()
		var replacement: String
		if is_repaired:
			replacement = "[b]%s[/b]" % primary_word
		else:
			glitch_timestamps.append(m.get_start())
			replacement = "[shake rate=16.0 level=5 connected=1][b][color=#632896]< %s/%s >[/color][/b][/shake]" % [
				primary_word, shadow_word
			]
		output_bbcode = output_bbcode.substr(0, m.get_start()) + replacement + output_bbcode.substr(m.get_end())

	return {
		"bbcode": output_bbcode,
		"glitch_count": glitch_timestamps.size(),
		"play_shortwave_burst": glitch_timestamps.size() > 0
	}
