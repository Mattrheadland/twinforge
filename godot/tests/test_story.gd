# Headless test of the campaign story's locked toys (core/story.gd) and the toy pick.
#   godot --headless --path godot -s res://tests/test_story.gd
# A new player has the three starters; an older save keeps every toy it played; a toy
# comes home on the board and can then be picked; the grown-up switch opens them all;
# "Next, rescue..." names the next toy in story order. The real save is put back.
extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	_main.call_deferred()

func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func _main() -> void:
	var G: Node = root.get_node("Game")
	var S: Node = root.get_node("Save")
	var D: Node = root.get_node("Data")
	var Story = load("res://core/story.gd")
	await frames(2)
	var keep: Dictionary = S.data.duplicate(true)
	var playable: Array = D.playable_ids()

	# a new player: the starters only
	var d: Dictionary = S.default_save()
	var st: Dictionary = Story.open(d)
	for id in Story.STARTERS:
		ok(Story.can_play(d, id), "starter %s is open" % id)
	ok(not Story.can_play(d, "arthur"), "Young Arthur starts caught")
	ok(not Story.can_play(d, "nightwing"), "Czernobog starts caught")
	ok(d.get("story") == st and bool(st.get("started")), "the state is stored back")
	ok(Story.next_rescue(st, playable) == "roo", "first to rescue is Remy (bedroom)")
	ok(Story.next_line("roo", "Remy Roo") == "Next, rescue Remy Roo in the Bedroom!", "next line reads right")
	ok(Story.next_line("payne", "Galactic Hunter") == "Next, face the Galactic Hunter at the end of the board!", "the Hunter comes at the end")
	ok(Story.next_line("nightwing", "Czernobog") == "Next, face Czernobog at the end of the board!", "Czernobog isn't rescued")
	for id in playable:
		ok(Story.WHERE.has(id), "%s has a place to be rescued" % id)
	# every playable toy comes home somewhere on the board
	var freed := {}
	for w in ["bedroom", "castle", "fishing-pier", "bog-shack", "haunted-forest"]:
		for g in ["mid", "boss"]:
			for id in Story.rescues(w, g):
				freed[id] = true
	for id in playable:
		ok(freed.has(id) or str(Story.WHERE.get(id, "")) == "final", "%s is freed by a board gate (Czernobog and Wanda by the finale)" % id)
	# Wanda, the captured forge-keeper (Matt, Dec 1): she comes home with the final win, and the
	# next-up line still says rescue, not face
	ok(not Story.rescues("bog-shack", "boss").has("witch"), "Wanda isn't freed at the Bog")
	ok(Story.next_line("witch", "Wicked Wanda") == "Next, rescue Wicked Wanda at the end of the board!", "Wanda is rescued at the end")
	ok(Story.card("lore_wanda").get("title", "") == "Wanda's Message", "Wanda's Message card")
	ok(Story.card_for("lore_wanda", "witch").lines.size() < Story.card("lore_wanda").lines.size(), "playing Wanda skips her own lines")
	ok(not Story.card_for("lore_wanda", "witch").lines.any(func(l): return l.who == "witch"), "no second Wanda when you play her")
	# the second tester (Dec 1): Wanda is freed with the final win, so the board's finale shows it
	ok(Story.card("finale").lines.any(func(l): return l.who == "witch"), "the finale card shows Wanda freed")
	ok(not Story.card_for("finale", "witch").lines.any(func(l): return l.who == "witch"), "no second Wanda in the finale when you play her")
	for cid in ["ch6", "ch6_hiding"]:
		ok(Story.card(cid).lines.any(func(l): return str(l.text).begins_with("There's Wanda!")), cid + ": Pip spots Wanda before the last fight")
	ok(not Story.card_for("ch6", "witch").lines.any(func(l): return str(l.text).contains("Wanda")), "ch6 as Wanda: nobody calls out to her")
	for cid in ["ch6", "ch6_hiding", "finale"]:
		ok(not Story.card(cid).lines.any(func(l): return l.who in ["hunter", "nightwing"] and str(l.text).contains("the hunter")), cid + ": narration isn't tagged as a villain")

	# a rescue opens the toy; opening twice changes nothing
	Story.bring_home(st, ["roo"])
	ok(Story.can_play(d, "roo"), "Remy can be picked once home")
	Story.open(d)
	ok(not Story.can_play(d, "arthur"), "opening again doesn't free anyone")
	ok(Story.next_rescue(st, playable) == "arthur", "next is Young Arthur")
	# Wanda option 2 (the second tester, Dec 1): after the Pier, the Forest's toys come before Wanda
	var walk: Dictionary = st.duplicate(true)
	Story.bring_home(walk, ["arthur", "bass", "rockfish", "crookhook"])
	var nx: String = Story.next_rescue(walk, playable)
	ok(nx != "witch" and nx in ["tree", "jackknife", "wolfgang"], "after the Pier, next is a Forest toy, not Wanda (got %s)" % nx)
	Story.bring_home(walk, ["tree", "jackknife", "wolfgang"])
	ok(Story.next_rescue(walk, playable) == "witch", "Wanda is the last toy to rescue")
	# the starters are home from the start, so no card calls them caught (locked v3, Dec 1)
	for cid in ["ch3", "ch5"]:
		for l in Story.card(cid).lines:
			ok(not (str(l.text).contains("Rockfish was caught") or str(l.text).contains("Spooky Tree")), cid + ": no starter is called caught")
	ok(not Story.home_lines("jackknife").is_empty() and not Story.home_lines("wolfgang").is_empty(), "Jack-Knife and Wolfgang each come home with a line")
	ok(Story.home_lines("tree").is_empty(), "no home card for Spooky Tree (a starter, never caught)")
	# playing as a toy the story talks about (grown-up "all toys" runs)
	var pv := {"ch1": ["roo", "Shadow Twin, Remy"], "ch2": ["arthur", "Shadow Twin, Arthur"], "ch3": ["bass", "Shadow Twin, Bassford"],
		"epilogue": ["nightwing", "empty jar"], "finale": ["nightwing", "last giant shadow"]}
	for cid in pv:
		ok(Story.card_for(cid, pv[cid][0]).lines.any(func(l): return str(l.text).contains(pv[cid][1])), "%s as %s reads right" % [cid, pv[cid][0]])
	ok(not Story.card_for("finale", "nightwing").lines.any(func(l): return str(l.text).contains("jar")), "as Czernobog, nobody jars you")
	ok(not Story.card_for("ch5", "wolfgang").lines.any(func(l): return str(l.text).contains("Wolfgang")), "as Wolfgang, Pip doesn't wonder about you")
	ok(Story.card_for("ch3", "crookhook").lines.any(func(l): return str(l.text).contains("stole Capt'n Crookhook's treasure")), "as Crookhook, the Pier says the hunter robbed you")
	ok(not Story.home_as("crookhook").is_empty(), "as Crookhook, the spyglass clue still plays")
	ok(Story.home_as("roo").is_empty() and Story.home_as("arthur").is_empty(), "as Remy or Arthur, your home card is just skipped")
	# as the Galactic Hunter: a Shadow Hunter plays the villain, every card says so
	for cid in ["prologue", "ch2", "ch3", "ch5", "ch6", "lore_wanda"]:
		var pl: Array = Story.card_for(cid, "payne").lines
		ok(pl.any(func(l): return str(l.text).to_lower().contains("shadow") and str(l.text).to_lower().contains("hunter")), cid + " as the Hunter names the Shadow Hunter")
		ok(not pl.any(func(l): return str(l.text).contains("the hunter's") or str(l.text).begins_with("The hunter")), cid + " as the Hunter never blames you")
	ok(Story.card_for("ch6", "payne").lines.any(func(l): return str(l.text).contains("Arthur pops the Shadow Hunter")), "as the Hunter, Arthur pops the Shadow Hunter")
	ok(Story.home_lines("arthur", "payne")[0].text.contains("Shadow Hunter") and Story.home_lines("crookhook", "payne")[0].text.contains("Shadow Hunter"), "as the Hunter, Arthur and Crookhook blame the Shadow Hunter")
	ok(Story.home_lines("crookhook", "payne").size() == Story.home_lines("crookhook").size(), "Crookhook's spyglass clue still plays as the Hunter")
	ok(Story.home_lines("arthur") == Story.home_lines("arthur", "rex"), "other runs keep the usual home lines")
	# as Czernobog: the villain is a voice nobody names
	var nwl: Array = Story.card_for("lore_wanda", "nightwing").lines
	ok(not nwl.any(func(l): return str(l.text).contains("Czernobog") or l.who == "nightwing"), "as Czernobog, Wanda's Message never names or shows him")
	ok(nwl.any(func(l): return l.who == "gloom"), "as Czernobog, the hidden voice speaks")
	var hid: Array = Story.card("ch6_hiding").lines
	ok(not hid.any(func(l): return str(l.text).contains("Czernobog") or l.who == "nightwing"), "ch6_hiding never names or shows Czernobog")
	ok(hid.any(func(l): return str(l.text).begins_with("The Master is hiding!")), "ch6_hiding: the Master is hiding")
	var bg_src_v := FileAccess.get_file_as_string("res://board/board_game.gd")
	ok(Story.card_for("finale", "payne").lines.any(func(l): return l.who == "pip" and str(l.text).begins_with("And the real Hunter guards")) and not Story.card_for("finale", "payne").lines.any(func(l): return l.who == "hunter"), "as the Hunter, Pip says the real Hunter guards the bridge")
	ok(Story.home_lines("bass", "payne")[0].text.contains("Shadow Hunter's cages"), "as the Hunter, Bassford saw the Shadow Hunter's cages")
	for hv in ["payne", "nightwing"]:
		ok(not Story.home_lines(hv).any(func(l): return l.who == hv), hv + "'s home card doesn't make him talk about himself")
	ok(bg_src_v.contains("TFStory.line(\"home\") % nm, \"voice\": \"emma\""), "Emma says '<toy> is home!', never the Hunter's own voice")
	var sc_src := FileAccess.get_file_as_string("res://ui/story_card.gd")
	ok(sc_src.contains("\"gloom\": \"\"") and sc_src.contains("\"gloom\": \"czernobog\""), "the hidden voice has no name and Czernobog's voice")
	var bg_src := FileAccess.get_file_as_string("res://board/board_game.gd")
	ok(bg_src.contains("if id == hero_id:") and bg_src.contains("or id == hero_id or"), "the board never rescues the toy you're playing")

	# the grown-up switch
	d.settings["allToysOpen"] = true
	ok(Story.can_play(d, "nightwing"), "All toys unlocked opens Czernobog")
	d.settings["allToysOpen"] = false

	ok(Story.next_rescue_line(d) == "Next, rescue Young Arthur at the Castle!", "the result screen's line names Arthur")
	d.settings["allToysOpen"] = true
	ok(Story.next_rescue_line(d) == "", "no next line when everything is open")
	d.settings["allToysOpen"] = false

	# an older save keeps what it played: nothing is taken away
	var old: Dictionary = S.default_save()
	old["toys"] = {"witch": {"xp": 120, "level": 3}, "bass": {"xp": 0}}
	old["lastToy"] = "crookhook"
	Story.open(old)
	ok(Story.can_play(old, "witch"), "a toy with xp stays open")
	ok(Story.can_play(old, "crookhook"), "the last picked toy stays open")
	ok(not Story.can_play(old, "bass"), "a toy never played stays caught")

	# toy pick: caught toys are caged and can't be picked
	S.data = S.default_save()
	G.goto("toy_pick", {"mode": "arcade"})
	await frames()
	var tp = G.current
	ok(tp.locked.has("arthur") and not tp.locked.has("rex"), "toy pick knows who is caught")
	ok(not tp.locked.has(tp.picked), "it opens on a toy you have")
	(tp.cards["arthur"] as Button).pressed.emit()
	await frames(1)
	ok(tp.picked != "arthur", "a caught toy can't be picked")
	(tp.cards["rockfish"] as Button).pressed.emit()
	await frames(1)
	ok(tp.picked == "rockfish", "a starter can be picked")
	S.data.settings["allToysOpen"] = true
	G.goto("toy_pick", {"mode": "arcade"})
	await frames()
	ok(G.current.locked.is_empty(), "with all toys unlocked nothing is caged")

	S.data = keep
	S.write()
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames(4)
	print("test_story: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
