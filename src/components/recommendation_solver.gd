class_name RecommendationSolver
extends RefCounted
## Fuzzy tag & Red-Free ethics evaluator for Storefront Live Recommendations.

enum Outcome { REJECTED, CLEAN_MATCH, HYBRID_BREAKTHROUGH }


static func evaluate_pitch(
	recipe: Resource,
	blueprint: Blueprint,
	request: Dictionary
) -> Dictionary:
	var trace: Array[String] = []
	var uses_red: bool = bool(recipe.get("contains_red_crystal")) if recipe != null else blueprint.uses_red_crystal
	if request.get("red_free_strict", false) and uses_red:
		return {
			"outcome": Outcome.REJECTED,
			"score": -100,
			"reason": "Buyer strictly refuses Red Bronsonite goods."
		}

	var score: int = 0
	if int(blueprint.genre) == int(request.get("wanted_genre", -1)):
		score += 35
		trace.append("+35 Genre match")

	var combined_tags := PackedStringArray()
	if blueprint != null and not blueprint.trait_tags.is_empty():
		combined_tags.append_array(blueprint.trait_tags)
	if recipe != null and "active_tags" in recipe:
		combined_tags.append_array(recipe.active_tags)

	for req_tag: String in request.get("required_tags", []):
		if combined_tags.has(req_tag):
			score += 30
			trace.append("+30 Required tag [%s]" % req_tag)
		else:
			score -= 25
			trace.append("-25 Missing required [%s]" % req_tag)

	var bonus_hits: int = 0
	for b_tag: String in request.get("bonus_tags", []):
		if combined_tags.has(b_tag):
			score += 20
			bonus_hits += 1
			trace.append("+20 Bonus tag [%s]" % b_tag)

	score += (blueprint.tier - 1) * 10

	var final_outcome := Outcome.REJECTED
	if score >= 80 and bonus_hits >= 1:
		final_outcome = Outcome.HYBRID_BREAKTHROUGH
	elif score >= 35:
		final_outcome = Outcome.CLEAN_MATCH

	return {
		"outcome": final_outcome,
		"score": score,
		"reason": ", ".join(trace)
	}
