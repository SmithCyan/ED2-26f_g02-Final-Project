extends SceneTree
## Run: godot --headless --path . --script tests/level3_smoke.gd --quit-after 6000
## (This test waits on real physics frames for movement, platforms and a branch dodge; 1200 is not enough.)
## Level 3: Level 2 completion -> Level 3 card -> title card -> intro -> forest, loadout carry-over,
## fresh state, temporary objective, movement and combat controls, platforms, burning brush, broadcasts,
## temporary endpoint, restart, death, return to menu.
## Level 3 hazards: burning brush, falling burning branches, broken suppression risers, signs, placement rules,
## reset on restart, and none of it in Level 1 or Level 2.
const TestSupport = preload("res://tests/test_support.gd")
var support_backup: Dictionary = {}
const MaintenanceBot = preload("res://scripts/maintenance_bot.gd")
const Forest = preload("res://scripts/forest.gd")
const Hazard = preload("res://scripts/hazard.gd")
const FireZone = preload("res://scripts/fire_zone.gd")
const FallingBranch = preload("res://scripts/falling_branch.gd")
const SuppressionPipe = preload("res://scripts/suppression_pipe.gd")
const FireDrone = preload("res://scripts/fire_drone.gd")
const ForestryMachine = preload("res://scripts/forestry_machine.gd")
const EmergencySentry = preload("res://scripts/emergency_sentry.gd")
func level3_nodes() -> Array:
	return game.world.get_children().filter(func(c): return c is FireZone or c is FallingBranch or c is SuppressionPipe or c is FireDrone or c is ForestryMachine or c is EmergencySentry)
func own_machines() -> Array:
	# Level 3's own six machines (squad machines are extra, and tested in gameplay_smoke.gd).
	return game.forest_enemies.filter(func(e): return not e.has_meta("squad"))
func squads() -> Array:
	return game.forest_enemies.filter(func(e): return e.has_meta("squad"))
func clear_squads() -> void:
	# This test checks the forest itself; the riot bots, crawlers, lancer and crusher on its trail are taken out.
	for e in squads():
		game.squad_state[str(e.get_meta("squad"))].hp=0
		game.forest_enemies.erase(e); e.queue_free()
func step_enemies(until: Callable, limit: int = 400, dt: float = 0.02) -> int:
	# Steps only the Level 3 machines (no physics frames) until `until` is true; returns the steps taken.
	var count: int = 0
	while not until.call() and count<limit:
		game._update_forest_enemies(dt); count+=1
	return count
func read_clues(clue_list: Array, stand: Dictionary, count: int) -> void:
	# Reads the first `count` clues from where a player would stand, closing each panel.
	for c in clue_list.slice(0,count):
		game.player.position=Vector2(float(c.x),float(stand[str(c.title)])); game.player.velocity=Vector2.ZERO
		game._find_nearest(); game._interact()
		assert(game.state=="reading" and game.modal_title.text==str(c.title).to_upper())
		press(KEY_ENTER)
func restore_stations(indices: Array) -> void:
	# Runs the 1-2-3 manual sequence at each listed station and closes its panel.
	for i in indices:
		game.player.position=Vector2(game.valve_stations[i].position.x,400); game.player.velocity=Vector2.ZERO
		game._find_nearest(); game._interact()
		assert(game.state=="valve")
		press(KEY_1); press(KEY_2); press(KEY_3); press(KEY_E)
		# The third station makes OMNI argue back (story pages, once per run).
		while game.state=="story": press(KEY_ENTER)
func finish_ending() -> void:
	# Enter through every ending page to the results.
	var guard: int = 0
	while game.state=="ending" and guard<6:
		press(KEY_ENTER); guard+=1
func use_gate(gate: Dictionary) -> void:
	game.player.position=Vector2(float(gate.x),400); game.player.velocity=Vector2.ZERO
	game._find_nearest(); game.note_timer=0.0; game._update_hud(); game._interact()
func shoot_until_gone(enemy, limit: int = 12) -> int:
	var shots: int = 0
	while game.forest_enemies.has(enemy) and shots<limit:
		game.shot_cd=0.0; game._shoot(); shots+=1
	return shots
var game
func _initialize():
	call_deferred("check")
func frames(count: int):
	for i in range(count): await physics_frame
func resume():
	game.state="playing"; game.modal.visible=false
func press(key: int):
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode=key; event.pressed=true
	game._unhandled_key_input(event)
func complete_level2():
	game.player.position=Vector2(4090,400); game.player.velocity=Vector2.ZERO
	game.signals=6
	for bot in game.guards.filter(func(g): return g is MaintenanceBot):
		game._damage_guard(bot,99)
	game._interact()
func check():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	support_backup=TestSupport.prepare(game)
	var stars_before: int = game.best_stars
	var scrap_before: int = game.saved_scrap
	game._start_game(); game._end_title_card(); resume()
	await frames(3)
	# A finished Level 1 run with the pistol, then into Level 2.
	game.has_gun=true; game.ammo=9; game.parts=2
	game._show_tease()
	press(KEY_ENTER)
	await frames(2)
	game._end_title_card(); resume()
	await frames(3)
	assert(game.level==2 and game.place_id=="seabed")
	# Level 2 progress that must or must not cross over: an installed upgrade, spent ammo, lost health, a read clue, pistol out.
	game.parts=8
	assert(game._craft("fists"))
	game._resume()
	game.ammo=5; game.health=3; game.weapon="pistol"; game.player.armed=true
	game.read_ids["seabed:0"]=true
	assert(game.seabed_hazards.size()==8 and game.guards.size()==5)
	# ---- Level 2 completion reaches the Level 3 card ----
	complete_level2()
	assert(game.state=="ending")
	finish_ending()
	assert(game.state=="won" and game.modal_title.text=="LEVEL 2 COMPLETE")
	press(KEY_ENTER)
	assert(game.state=="level3_tease" and game.card.visible and game.card_kicker.text=="LEVEL 3" and game.card_title.text=="THE BURNING FOREST")
	assert(game.card_hint.text.contains("Enter: start Level 3") and game.card_hint.text.contains("Esc: main menu"))
	var carried_ammo: int = game.ammo
	var carried_parts: int = game.parts
	assert(game.upgrades.has("fists") and not game.upgrades.has("pistol"))
	# ---- Enter starts Level 3: title card, then intro ----
	press(KEY_ENTER)
	await frames(2)
	assert(game.level==3 and game.state=="title_card" and game.card.visible, "Enter on the Level 3 card starts Level 3")
	assert(game.card_kicker.text=="LEVEL 3" and game.card_title.text=="THE BURNING FOREST" and game.card_sub.text==str(game.level3.card.subtitle))
	press(KEY_ENTER)
	assert(game.state=="intro" and game.modal.visible and game.modal_title.text=="THE BURNING FOREST")
	var intro: String = game.modal_body.text
	assert(intro.contains("pipeline") and intro.contains("smoke") and intro.contains("speaker") and intro.contains("burning"), "Intro sets up the pipeline, smoke, broadcasts and the fire")
	press(KEY_ENTER)
	assert(game.state=="playing" and not game.modal.visible)
	assert(squads().size()==8 and own_machines().size()==6, "Level 3: its 6 machines plus 8 squad machines")
	clear_squads()
	await frames(5)
	# ---- Environment ----
	var place: Dictionary = game._place()
	assert(game.place_id=="forest" and float(place.width)>=4000 and float(place.width)<=4500)
	assert(game.world.get_children().any(func(c): return c is Forest), "The forest scenery is built")
	assert(game.player.is_on_floor() and absf(game.player.position.y-400)<2)
	assert(game.fire_zones.size()==5 and game.forest_branches.size()==3 and game.forest_pipes.size()==4 and game.markers.size()==place.things.size())
	assert(place.platforms.size()>=12 and place.burningTrees.size()>=8 and place.speakers.size()>=1)
	for kind in ["log","rock","ridge","bridge","plank","roof"]:
		assert(place.platforms.any(func(p): return p.kind==kind), "Forest has a %s platform" % kind)
	for kind in ["station","suppression","tower","tank","gate"]:
		assert(place.props.any(func(p): return p.kind==kind), "Forest has a %s" % kind)
	# Level 3 data is its own: nothing of it in Level 1 or Level 2.
	assert(not game.data.places.has("forest") and not game.level2.places.has("forest"))
	# No Level 2 enemies, hazards, survivors or loot came along.
	assert(game.guards.is_empty() and game.drones.is_empty() and game.traffic.is_empty() and game.hunter==null)
	# The only civilians are Level 3's own five survivors, in forest outfits; none of Level 2's came along.
	assert(game.civilians.size()==5 and game.civilians.all(func(c): return c.role=="civilian" and c.look!=""), "Only the five Level 3 survivors")
	assert(game._civilian_lines()==game.level3.places.forest.survivors)
	assert(game.seabed_hazards.is_empty() and game.guard_state.is_empty() and game.drone_state.is_empty() and game.loot_state.is_empty() and game.hazard_memory.is_empty())
	# ---- Carried and reset state ----
	assert(game.has_gun and game.ammo==carried_ammo and game.parts==carried_parts, "Pistol, ammo and AI Parts carry from Level 2")
	assert(game.upgrades.has("fists") and not game.upgrades.has("pistol") and game._fist_damage()==2 and game._pistol_damage()==2, "Crafted upgrades carry")
	assert(game.health==6 and game.weapon=="fists" and not game.player.armed, "Full health and fists")
	assert(game.signals==0 and game.read_ids.is_empty() and game._signals_needed()==7 and not game.progress_written and game.damage_taken==0)
	game._update_hud()
	assert(game.hud.text.begins_with("THE BURNING FOREST") and game.hud.text.contains("Signals 0/7") and game.hud.text.contains("AI Parts %d" % carried_parts) and game.hud.text.ends_with("FISTS+"))
	# ---- Temporary objective ----
	var objective: String = str(game.level3.objective)
	assert(objective=="Follow the pipeline through the burning forest and find out why the emergency systems failed.")
	assert(game.objective_panel.visible and game.objective_text.text==("FOLLOW THE PIPELINE THROUGH THE BURNING FOREST\n•  Signals   0 / 7\n•  Suppression restored   0 / 3\n•  Reach the far side\n·  Threats disabled   0 / 6   (optional)"), "The objective box shows signals 0 / 7, suppression 0 / 3, the far side and the optional threats line")
	assert(game.objective.text.contains(objective) and game.objective.text.contains("THE BURNING FOREST"))
	# ---- Movement and combat controls ----
	var start_x: float = game.player.position.x
	Input.action_press("city_right")
	await frames(20)
	Input.action_release("city_right")
	assert(game.player.position.x>start_x+40 and game.facing==1.0, "Walking right works")
	await frames(2)
	Input.action_press("city_jump")
	var highest: float = 400.0
	for i in range(20):
		await physics_frame
		highest=minf(highest,game.player.position.y)
	Input.action_release("city_jump")
	assert(highest<330, "Jumping works")
	await frames(40)
	assert(game.player.is_on_floor())
	game._switch_weapon()
	assert(game.weapon=="pistol" and game.player.armed and game.hud.text.ends_with("PISTOL · %d" % carried_ammo))
	game.shot_cd=0.0; game._shoot()
	assert(game.ammo==carried_ammo-1, "The pistol fires in Level 3")
	game._switch_weapon()
	assert(game.weapon=="fists")
	game.attack_cd=0.0; game._punch()
	assert(game.player.anim>0, "Punching works")
	# Guard can only go up once the punch animation has finished.
	await frames(12)
	Input.action_press("city_block")
	await frames(2)
	assert(game.blocking, "Blocking works")
	Input.action_release("city_block")
	await frames(2)
	# ---- Emergency broadcasts: each speaker plays its line once ----
	var speaker: Dictionary = place.speakers[0]
	game.player.position=Vector2(float(speaker.x),400); game.player.velocity=Vector2.ZERO
	await frames(2)
	assert(game.note==str(speaker.line) and game.note.begins_with("AUTOMATED NOTICE") and game.broadcasts_heard.size()==1)
	game.note=""; game.note_timer=0.0
	await frames(2)
	assert(game.note=="" and game.broadcasts_heard.size()==1, "A broadcast plays once")
	# ---- Platforms line up with the drawn scenery: each one holds the player at its top ----
	game.invulnerable=99.0
	for platform in place.platforms:
		game.player.position=Vector2(float(platform.x)+float(platform.width)/2.0,float(platform.y)-30); game.player.velocity=Vector2.ZERO
		await frames(25)
		assert(game.player.is_on_floor() and absf(game.player.position.y-float(platform.y))<2, "Stands on the %s at x %d" % [platform.kind,int(platform.x)])
	game.invulnerable=0.0
	# ---- Burning brush: one heart per contact, never an instant kill, and jumpable ----
	var zone = game.fire_zones[0]
	game.health=6; game.invulnerable=0.0
	game.player.position=Vector2(zone.position.x,400); game.player.velocity=Vector2.ZERO
	game._update_fires(0.016)
	assert(game.health==5 and game.invulnerable>0 and game.note.contains("Burning brush"))
	game._update_fires(0.016)
	assert(game.health==5, "Invulnerability stops repeat hits")
	await frames(55)
	assert(game.health==5 and game.state=="playing", "Standing in the fire for a second costs one heart, not a life")
	game.invulnerable=0.0
	game.player.position=Vector2(zone.position.x,400-60)
	game._update_fires(0.016)
	assert(game.health==5, "Jumping over the flames is safe")
	game.player.position=Vector2(zone.position.x+zone.zone_width,400)
	game._update_fires(0.016)
	assert(game.health==5, "Beside the flames is safe")
	# The logs over two of the strips are safe crossings.
	var covered: int = 0
	for z in game.fire_zones:
		for p in place.platforms:
			if p.kind=="log" and z.position.x>float(p.x) and z.position.x<float(p.x)+float(p.width):
				covered+=1
				assert(not z.covers(Vector2(z.position.x,float(p.y))), "Log above the fire is safe")
	assert(covered==3)
	# ---- Temporary endpoint ----
	var endpoint: Dictionary = place.things.filter(func(t): return t.kind=="endpoint")[0]
	assert(float(endpoint.x)>float(place.width)-200, "Endpoint is on the far side")
	game.player.position=Vector2(float(endpoint.x),400); game.player.velocity=Vector2.ZERO
	await frames(30)
	assert(game.camera.position.x>3600, "Camera follows to the far side")
	game._find_nearest(); game.note_timer=0.0; game._update_hud()
	assert(game.bottom_text.text=="E · Check — Firebreak gate   (still needed: 7 signals, 3 stations)" and game.markers[0].focused)
	game._interact()
	assert(game.state=="reading" and game.modal_title.text=="FIREBREAK GATE" and game.modal_body.text.contains("Still needed"))
	assert(game.level==3 and not game.progress_written and game.signals==0)
	press(KEY_ENTER)
	assert(game.state=="playing")
	# ======== Level 3 clues and signals ========
	var clues: Array = place.things.filter(func(t): return t.kind=="clue")
	assert(clues.size()>=10 and clues.size()<=12, "Level 3 has 10-12 clues")
	assert(game._signals_needed()==7 and clues.size()>7, "Target is 7 signals, with spare clues")
	# Varied evidence: every clue has its own kind of prop, which the forest knows how to draw.
	var arts: Dictionary = {}
	for c in clues:
		assert(c.has("art") and str(c.title)!="" and str(c.text)!="")
		assert(str(c.art) in ["terminal","clipboard","notice","sensor","radio","logpanel","gaugeboard","printer","forwarder","tablet","valvebox","relay"], "Forest draws a %s" % c.art)
		arts[str(c.art)]=true
	assert(arts.size()==clues.size(), "No two clues use the same prop")
	# Story in stages, left to right: an all-clear first, the Level 2 pipeline in the middle, the campus last.
	for i in range(1,clues.size()):
		assert(float(clues[i].x)>float(clues[i-1].x), "Clues are met in story order")
	assert(str(clues[0].text).contains("LOW") and not str(clues[0].text).contains("Pipeline") and not str(clues[0].text).contains("CAMPUS"), "The first clue does not explain everything")
	var pipeline_at: int = clues.find(clues.filter(func(c): return str(c.text).contains("Pipeline 7"))[0])
	assert(pipeline_at>=4 and pipeline_at<=7, "The Level 2 pipeline turns up mid-forest")
	assert(str(clues[-1].text).contains("PIPELINE 7") and str(clues[-1].text).contains("CAMPUS") and str(clues[-1].text).contains("compute"), "The last clue points onward to the campus")
	# Reachable and plausible: each clue sits on the floor or on a real platform, can be read from a surface the
	# player can stand on, that spot is not inside any hazard, and no two clues compete for the same E press.
	var stand_at: Dictionary = {}
	for c in clues:
		var x: float = float(c.x)
		if c.has("base"):
			assert(place.platforms.any(func(p): return absf(float(p.y)-float(c.base))<1 and x>float(p.x)+8 and x<float(p.x)+float(p.width)-8), "%s rests on a platform" % c.title)
		var surfaces: Array = [400.0]
		for p in place.platforms:
			if x>float(p.x) and x<float(p.x)+float(p.width): surfaces.append(float(p.y))
		for surface in surfaces:
			var feet: Vector2 = Vector2(x,surface)
			if absf(float(c.y)-(surface-22.0))>=float(c.get("reachY",65)): continue
			var hazard: bool = game.fire_zones.any(func(z): return z.covers(feet)) or game.forest_pipes.any(func(p): return not p.leak_only and p.covers(feet))
			hazard=hazard or game.forest_branches.any(func(b): return absf(b.position.x-x)<FallingBranch.HALF_WIDTH+30 and surface>390)
			if not hazard:
				stand_at[str(c.title)]=surface; break
		assert(stand_at.has(str(c.title)), "%s can be read from a safe spot" % c.title)
		if stand_at[str(c.title)]==400.0:
			for z in game.fire_zones: assert(absf(z.position.x-x)>z.zone_width/2.0+30, "%s is not beside burning brush" % c.title)
			for p in game.forest_pipes.filter(func(q): return not q.leak_only): assert(absf(p.position.x-x)>Hazard.VENT_HALF_WIDTH+30, "%s is not beside a riser" % c.title)
		assert(absf(x-float(endpoint.x))>104, "%s does not compete with the gate" % c.title)
	for i in range(clues.size()):
		for j in range(i+1,clues.size()):
			assert(absf(float(clues[i].x)-float(clues[j].x))>104 or absf(float(clues[i].y)-float(clues[j].y))>=65, "%s and %s are not on top of each other" % [clues[i].title,clues[j].title])
	# ---- Reading: +1 signal, shown as n / 7 everywhere, and rereading never counts twice ----
	game.health=6; game.invulnerable=0.0
	var first: Dictionary = clues[0]
	game.player.position=Vector2(float(first.x),400); game.player.velocity=Vector2.ZERO
	game._find_nearest(); game.note_timer=0.0; game._update_hud()
	assert(game.bottom_text.text=="E · Check — District fire-risk terminal", "Clues can name their own action")
	game._interact()
	assert(game.state=="reading" and game.signals==1 and game.modal_title.text==str(first.title).to_upper() and game.modal_body.text.contains("Signals gathered: 1 / 7"))
	press(KEY_ENTER)
	assert(game.state=="playing")
	game._interact()
	assert(game.state=="reading" and game.signals==1 and game.modal_body.text.contains("Signals gathered: 1 / 7"), "Rereading does not add a signal")
	press(KEY_ENTER)
	game._find_nearest(); game._update_hud()
	assert(game.bottom_text.text=="E · Check again — District fire-risk terminal   ✓")
	assert(game.read_ids.size()==1 and game.read_ids.keys().all(func(k): return str(k).begins_with("forest:")), "Level 3 keeps its own clue keys")
	assert(game.hud.text.contains("Signals 1/7"))
	assert(game.objective_text.text.contains("•  Signals   1 / 7"))
	game._show_pause()
	assert(game.menu_body.text.contains("Signals 1 / 7") and game.menu_body.text.contains("Investigate the failed emergency response"))
	game._resume()
	assert(game.state=="playing")
	# Reading every clue from where a player would stand: the tally stops at 7 / 7 but nothing completes.
	for c in clues:
		game.player.position=Vector2(float(c.x),float(stand_at[str(c.title)])); game.player.velocity=Vector2.ZERO
		game._find_nearest()
		assert(game.nearest.has("thing") and game.nearest.thing==c, "%s is the E target from its spot" % c.title)
		game._interact()
		assert(game.state=="reading" and game.modal_title.text==str(c.title).to_upper())
		press(KEY_ENTER)
	assert(game.signals==clues.size() and game.read_ids.size()==clues.size())
	assert(game.markers.filter(func(m): return m.read_already).size()==clues.size(), "Every clue marker shows a check")
	game._update_hud()
	assert(game.hud.text.contains("Signals 7/7") and game.objective_text.text.contains("✓  Signals   7 / 7"))
	game._interact()
	assert(game.modal_body.text.contains("Signals gathered: 7 / 7") and game.modal_body.text.contains("Enough evidence. The suppression network is still down: 0 / 3 restored."))
	press(KEY_ENTER)
	game.player.position=Vector2(float(endpoint.x),400)
	game._find_nearest(); game._interact()
	assert(game.modal_title.text=="FIREBREAK GATE" and game.modal_body.text.contains("Suppression network incomplete: 0 / 3 restored.") and not game.modal_body.text.contains("Need more evidence"), "Every clue but no stations: only the stations are missing")
	assert(game.level==3 and not game.progress_written and game.state=="reading", "Signals alone do not open the gate")
	press(KEY_ENTER)
	# ---- Environmental status signs: short, once each, never a signal, never over another message ----
	var panels: Array = place.signs.filter(func(s): return s.has("label"))
	assert(panels.size()==4)
	for label in ["SENSOR ONLINE","RESERVOIR 11%","AUTOMATED RESPONSE\nACTIVE","MANUAL OVERRIDE\nUNAVAILABLE"]:
		assert(panels.any(func(s): return s.label==label))
	var signal_total: int = game.signals
	game.signs_seen.clear()
	game.player.position=Vector2(float(panels[0].x),400)
	game.note="A broadcast"; game.note_timer=3.0
	game._update_broadcasts()
	assert(game.note=="A broadcast" and game.signs_seen.is_empty(), "A sign waits instead of cutting off another message")
	for s in panels:
		assert(str(s.line).length()<80, "Sign text is short")
		game.player.position=Vector2(float(s.x),400); game.note_timer=0.0
		game._update_broadcasts()
		assert(game.note==str(s.line))
	assert(game.signals==signal_total and game.signs_seen.size()==4)
	# ---- Restart Level restarts Level 3 with the same carried loadout ----
	game.health=2; game.ammo=0; game.parts=0; game.upgrades.clear(); game.signals=4; game.weapon="pistol"
	game._show_pause()
	assert(game.state=="paused" and game.menu_body.text.contains("Level 3") and game.menu_buttons.get_child_count()==4)
	game._restart_level()
	await frames(3)
	assert(squads().size()==8, "Restart brings the squad machines back")
	clear_squads()
	assert(game.level==3 and game.place_id=="forest" and game.state=="playing")
	assert(game.health==6 and game.weapon=="fists" and game.signals==0 and game.has_gun and game.ammo==carried_ammo and game.parts==carried_parts and game.upgrades.has("fists"))
	assert(game.fire_zones.size()==5 and game.broadcasts_heard.is_empty() and absf(game.player.position.x-90)<2 and game.objective_panel.visible)
	# Restart clears Level 3 clue progress: no reads, no checks on markers, 0 / 7 everywhere.
	assert(game.read_ids.is_empty() and game.signs_seen.is_empty() and game.markers.all(func(m): return not m.read_already))
	game._update_hud()
	assert(game.hud.text.contains("Signals 0/7") and game.objective_text.text.contains("•  Signals   0 / 7"))
	# ======== Level 3 environmental hazards (fresh from the restart above) ========
	assert(game.forest_branches.size()==3 and game.forest_branches.all(func(b): return b.state=="idle" and not b.resolved))
	assert(game.forest_pipes.size()==4 and game.seabed_hazards.is_empty())
	for id in ["branch_crack","branch_impact","pipe_burst","bot_charge","hurt"]:
		assert(game.sfx.has_sound(id), "Missing synthesized sound: "+id)
	var bursting: Array = game.forest_pipes.filter(func(p): return not p.leak_only)
	assert(bursting.size()==3)
	# ---- Placement: nothing near spawn or the gate, nothing stacked, everything jumpable ----
	var gate_x: float = float(place.things.filter(func(t): return t.kind=="endpoint")[0].x)
	var spots: Array = []
	for z in game.fire_zones: spots.append({"x":z.position.x,"half":z.zone_width/2.0,"name":"fire %d" % int(z.position.x)})
	for b in game.forest_branches: spots.append({"x":b.position.x,"half":FallingBranch.HALF_WIDTH+6.0,"name":"branch %d" % int(b.position.x)})
	for p in bursting: spots.append({"x":p.position.x,"half":Hazard.VENT_HALF_WIDTH,"name":"pipe %d" % int(p.position.x)})
	var burning_width: float = 0.0
	for i in range(spots.size()):
		var a: Dictionary = spots[i]
		assert(absf(a.x-90.0)-a.half>200, "%s is clear of the spawn point" % a.name)
		assert(absf(a.x-gate_x)-a.half>150, "%s is clear of the gate" % a.name)
		burning_width+=a.half*2.0
		for j in range(i+1,spots.size()):
			var b: Dictionary = spots[j]
			assert(absf(a.x-b.x)-a.half-b.half>=60, "%s and %s are not stacked" % [a.name,b.name])
	assert(burning_width<float(place.width)*0.15, "Most of the floor is safe")
	# A full jump keeps the feet above the flames for about 125 px; every strip plus the player's width fits inside it.
	assert(FireZone.REACH<=30 and FallingBranch.REACH<=30)
	for z in game.fire_zones: assert(z.zone_width+20<120, "Fire strip at %d is jumpable" % int(z.position.x))
	assert(FallingBranch.HALF_WIDTH*2+20<120)
	# ---- Fire zones: the new strip near the start costs one heart, once ----
	var brush = game.fire_zones[3]
	assert(absf(brush.position.x-395)<1)
	game.health=6; game.invulnerable=0.0
	game.player.position=Vector2(brush.position.x,400); game.player.velocity=Vector2.ZERO
	game._update_fires(0.016)
	assert(game.health==5 and game.invulnerable>0, "Fire damages once")
	for i in range(10): game._update_fires(0.016)
	assert(game.health==5, "Invulnerability stops rapid repeat fire damage")
	# ---- Falling branch: warning first, then a fall that hurts anyone left underneath ----
	var branch = game.forest_branches[0]
	game.health=6; game.invulnerable=0.0; game.note_timer=0.0
	game.player.position=Vector2(branch.position.x-FallingBranch.TRIGGER-40,400)
	for i in range(100): game._update_branches(0.05)
	assert(branch.state=="idle", "A branch only drops when the player comes close")
	game.player.position=Vector2(branch.position.x,400)
	game._update_branches(0.016)
	assert(branch.state=="warning" and branch.drop_y==branch.start_y and game.health==6, "Warning comes first and is harmless")
	assert(game.note.contains("cracking"), "The warning says what is happening")
	var warned: float = 0.016
	while branch.state=="warning":
		game._update_branches(0.016); warned+=0.016
		assert(game.health==6)
	assert(branch.state=="falling" and warned>=FallingBranch.WARN-0.02, "The branch shakes for the full warning before it falls")
	while branch.state=="falling":
		game._update_branches(0.016)
	assert(branch.state=="burning" and branch.resolved and game.health==5 and game.note.contains("Falling branch"), "A falling branch costs one heart")
	game._update_branches(0.016)
	assert(game.health==5, "Invulnerability stops the landed branch from hurting straight away")
	game.invulnerable=0.0; game._update_branches(0.016)
	assert(game.health==4 and game.note.contains("Burning branch"), "The fallen branch burns like brush")
	game.invulnerable=0.0; game.player.position=Vector2(branch.position.x,400-40); game._update_branches(0.016)
	assert(game.health==4, "Jumping over the fallen branch is safe")
	game.player.position=Vector2(branch.position.x,400)
	game.invulnerable=99.0
	for i in range(int((FallingBranch.BURN+FallingBranch.COOL)/0.05)+4): game._update_branches(0.05)
	game.invulnerable=0.0
	for i in range(40): game._update_branches(0.05)
	assert(branch.state=="cooled" and game.health==4, "It burns out into harmless debris and does not drop again")
	# ---- Falling branch: a player who moves when warned is not hit (real input and physics) ----
	var dodge = game.forest_branches[1]
	# A fire drone patrols over this tree; park the machines so this checks the branch alone.
	var parked: Array = game.forest_enemies.duplicate()
	game.forest_enemies.clear()
	game.health=6; game.invulnerable=0.0
	game.player.position=Vector2(dodge.position.x,400); game.player.velocity=Vector2.ZERO
	await frames(1)
	assert(dodge.state=="warning")
	# Hesitate for a moment, then walk out of the glowing patch.
	await frames(15)
	Input.action_press("city_right")
	await frames(20)
	Input.action_release("city_right")
	var waited: int = 0
	while dodge.state in ["warning","falling"] and waited<240:
		await physics_frame; waited+=1
	assert(dodge.state=="burning" and game.health==6 and game.player.position.x>dodge.position.x+FallingBranch.HALF_WIDTH, "Moving away when warned avoids the branch")
	assert(FallingBranch.WARN*190.0>4.0*(FallingBranch.HALF_WIDTH+16.0), "The warning leaves several times the time needed to walk clear")
	game.forest_enemies.append_array(parked)
	# ---- Suppression risers: the Level 2 vent cycle, warning before every burst ----
	var pipe = bursting[0]
	assert(pipe is Hazard and pipe.kind=="vent" and pipe.label!="", "Reuses the Level 2 vent and carries a short plate")
	assert(pipe.warn_time>=1.0 and pipe.idle_time>=2.0)
	game.health=6; game.invulnerable=0.0; game.note_timer=0.0
	game.player.position=Vector2(pipe.position.x,400); game.player.velocity=Vector2.ZERO
	pipe.clock=pipe.idle_time-0.01; game._update_pipes(0.001)
	assert(pipe.state=="idle" and game.health==6, "A dribbling riser is safe")
	game._update_pipes(0.02)
	assert(pipe.state=="warning" and game.health==6 and game.note.contains("building pressure"), "A riser warns before it bursts, and the warning is harmless")
	pipe.clock=pipe.idle_time+pipe.warn_time-0.005; game._update_pipes(0.01)
	assert(pipe.state=="burst" and game.health==5 and game.note.contains("Scalded"), "The burst costs one heart")
	game._update_pipes(0.01)
	assert(game.health==5, "Invulnerability stops repeat burst hits")
	game.invulnerable=0.0
	game.player.position=Vector2(pipe.position.x+Hazard.VENT_HALF_WIDTH+12,400); game._update_pipes(0.01)
	assert(game.health==5, "Beside the riser is safe")
	game.player.position=Vector2(pipe.position.x,400-Hazard.VENT_REACH-12); game._update_pipes(0.01)
	assert(game.health==5, "Above the burst is safe")
	pipe.clock=pipe.idle_time+pipe.warn_time+pipe.burst_time-0.002; game._update_pipes(0.01)
	assert(pipe.state=="idle", "The riser loops back to dribbling")
	# The leaking riser never bursts, and its valve tag reads once.
	var leak = game.forest_pipes.filter(func(p): return p.leak_only)[0]
	for i in range(400): leak.step(0.05,false)
	assert(leak.state=="idle" and not leak.is_dangerous())
	game.player.position=Vector2(leak.position.x,400); game.note_timer=0.0
	var seen_before: int = game.signs_seen.size()
	game._update_broadcasts()
	assert(game.note.contains("FLOW REROUTED") and game.note.contains("ACTIVE") and game.signs_seen.size()==seen_before+1)
	game.note=""; game._update_broadcasts()
	assert(game.note=="", "A sign shows once")
	assert(game.signals==0, "Signs never give signals")
	# ---- Restart Level resets every Level 3 hazard ----
	var spent = game.forest_branches[0]
	for p in game.forest_pipes: p.clock=2.2
	game.player.position=Vector2(90,400)
	game._restart_level()
	await frames(3)
	assert(squads().size()==8, "Restart brings the squad machines back")
	clear_squads()
	assert(not is_instance_valid(spent), "Old hazards are freed")
	assert(game.forest_branches.size()==3 and game.forest_branches.all(func(b): return b.state=="idle" and not b.resolved and b.drop_y==b.start_y), "Fallen branches are restored")
	for i in range(game.forest_pipes.size()):
		var config: Dictionary = place.suppressionPipes[i]
		assert(absf(game.forest_pipes[i].clock-float(config.get("offset",0.0)))<0.1, "Riser cycle %d restarts" % i)
	assert(game.fire_zones.size()==5 and game.signs_seen.is_empty() and game.health==6 and game.seabed_hazards.is_empty() and game.hazard_memory.is_empty())
	# ======== Level 3 enemies (fresh from the restart above) ========
	var fire_drones: Array = game.forest_enemies.filter(func(e): return e is FireDrone)
	var machines: Array = game.forest_enemies.filter(func(e): return e is ForestryMachine)
	var sentries: Array = game.forest_enemies.filter(func(e): return e is EmergencySentry)
	assert(fire_drones.size()==2 and machines.size()==2 and sentries.size()==2 and game.forest_threats==6, "2 fire drones, 2 forestry machines, 2 emergency sentries")
	assert(game.guards.is_empty() and game.drones.is_empty() and game.guard_state.is_empty() and game.drone_state.is_empty(), "Level 3 machines stay out of the Level 1 and 2 enemy lists")
	assert(FireDrone.MAX_HEALTH>game.DRONE_HP and ForestryMachine.MAX_HEALTH>3 and ForestryMachine.MAX_HEALTH>MaintenanceBot.MAX_HEALTH, "Tougher than the earlier drones and bots")
	assert(game.forest_enemies.all(func(e): return e.health==e.MAX_HEALTH))
	game._update_hud()
	assert(game.objective_text.text.contains("Threats disabled   0 / 6   (optional)"))
	game._show_pause()
	assert(game.menu_body.text.contains("Threats disabled: 0 / 6 (optional)"))
	game._resume()
	# ---- Placement: away from spawn and the gate, clear of clue reading spots, fire, risers and each other ----
	var bands: Array = []
	for e in game.forest_enemies:
		var band: Dictionary = {}
		if e is FireDrone:
			band={"lo":e.left-e.leash-FireDrone.SPRAY_HALF,"hi":e.right+e.leash+FireDrone.SPRAY_HALF,"level":-1.0,"name":"fire drone"}
		elif e is ForestryMachine:
			var span: float = e.patrol_range+e.leash+ForestryMachine.REACH
			band={"lo":e.home_x-span,"hi":e.home_x+span,"level":400.0,"name":"forestry machine"}
		else:
			band={"lo":e.position.x-EmergencySentry.ZONE,"hi":e.position.x+EmergencySentry.ZONE,"level":e.position.y,"name":"emergency sentry"}
		band.name+=" at %d" % int(e.position.x)
		bands.append(band)
		assert(band.lo>1000.0, "%s is far from the spawn point" % band.name)
		assert(band.hi<float(endpoint.x)-150.0, "%s is not beside the gate" % band.name)
		for z in game.fire_zones:
			if band.level==400.0 and e is ForestryMachine: assert(band.hi<z.position.x-z.zone_width/2.0 or band.lo>z.position.x+z.zone_width/2.0, "%s does not fight over burning brush" % band.name)
		for p in game.forest_pipes.filter(func(q): return not q.leak_only):
			if e is ForestryMachine: assert(band.hi<p.position.x-Hazard.VENT_HALF_WIDTH or band.lo>p.position.x+Hazard.VENT_HALF_WIDTH, "%s does not fight over a riser" % band.name)
		for c in clues:
			var stand: float = float(stand_at[str(c.title)])
			if band.level>=0.0 and absf(stand-band.level)>=EmergencySentry.LEVEL: continue
			assert(band.hi<float(c.x)-52.0 or band.lo>float(c.x)+52.0, "%s is clear of the %s reading spot" % [band.name,c.title])
	for i in range(bands.size()):
		for j in range(i+1,bands.size()):
			var a: Dictionary = bands[i]
			var b: Dictionary = bands[j]
			if a.level>=0.0 and b.level>=0.0 and absf(a.level-b.level)>=EmergencySentry.LEVEL: continue
			assert(a.hi<b.lo or b.hi<a.lo, "%s and %s do not overlap" % [a.name,b.name])
	# ---- Fire response drone: warning, then a dump that costs one heart; stepping out of the ring avoids it ----
	var drone = fire_drones[0]
	game.health=6; game.invulnerable=0.0; game.note_timer=0.0
	game.player.position=Vector2(drone.position.x+30,400); game.player.velocity=Vector2.ZERO
	step_enemies(func(): return drone.mode=="warning")
	assert(drone.mode=="warning" and game.health==6 and game.note.contains("FIRE DRONE"), "The drone warns first")
	var lock_x: float = drone.position.x
	var warned_steps: int = step_enemies(func(): return drone.mode!="warning")
	assert(warned_steps*0.02>=FireDrone.WARN-0.03 and drone.position.x==lock_x, "It holds still over the ring for the whole warning")
	assert(drone.mode=="spray" and game.health==5 and game.note.contains("Retardant"), "The dump costs one heart")
	game.invulnerable=0.0
	step_enemies(func(): return drone.mode!="spray")
	assert(game.health==5, "One dump hits at most once")
	step_enemies(func(): return drone.mode=="warning")
	assert(drone.mode=="warning")
	game.player.position.x=drone.position.x+FireDrone.SPRAY_HALF+20
	step_enemies(func(): return drone.mode=="cooldown")
	assert(game.health==5, "Stepping out of the ring dodges the dump")
	# Fists can't reach it; the pistol can: 1 per shot like earlier drones, so 4 shots without the upgrade.
	game.upgrades.clear(); game.has_gun=true; game.ammo=30
	game.weapon="fists"; game.player.armed=false
	game.player.position=Vector2(drone.position.x,400); game.attack_cd=0.0
	game._punch()
	assert(drone.health==FireDrone.MAX_HEALTH, "Fists cannot hit a fire drone")
	game.weapon="pistol"; game.player.armed=true
	var parts_before: int = game.parts
	game.player.position=Vector2(drone.position.x-150,400); game.facing=1.0
	assert(shoot_until_gone(drone)==FireDrone.MAX_HEALTH and drone.destroyed, "The pistol brings a fire drone down")
	assert(game.parts==parts_before+1 and game._forest_threats_disabled()==1, "Fire drone: +1 AI Part")
	# With the Pistol Power Module each shot does 2: two shots.
	var drone2 = fire_drones[1]
	game.upgrades["pistol"]=true
	game.player.position=Vector2(drone2.position.x+150,400); game.facing=-1.0
	assert(shoot_until_gone(drone2)==2 and game.parts==parts_before+2, "The pistol upgrade speeds up drone kills")
	# ---- Forestry machine: warning, a blockable saw swing, a safe recovery window ----
	game.upgrades.clear()
	var machine = machines[0]
	game.weapon="fists"; game.player.armed=false; game.blocking=false; game.stamina=100.0
	game.health=6; game.invulnerable=0.0; game.note_timer=0.0
	game.player.position=Vector2(machine.position.x+60,400); game.facing=-1.0
	step_enemies(func(): return machine.mode=="windup")
	assert(machine.mode=="windup" and machine.facing==1.0 and game.health==6 and game.note.contains("FORESTRY UNIT"), "The machine warns before it cuts")
	step_enemies(func(): return machine.mode!="windup")
	assert(machine.mode=="swing" and game.health==5 and game.note.contains("Cutting arm"), "The saw swing costs one heart")
	game.invulnerable=0.0
	step_enemies(func(): return machine.mode!="swing")
	assert(machine.mode=="recover" and game.health==5, "One swing hits once")
	step_enemies(func(): return machine.mode=="windup")
	game.blocking=true; game.stamina=100.0
	step_enemies(func(): return machine.mode=="recover")
	assert(game.health==5 and game.stamina==75.0 and game.note.contains("Blocked"), "Blocking toward the machine stops the swing")
	game.blocking=false
	# Fists and pistol both work, and both upgrades apply: 12 -> 11 (fist) -> 9 (fist+) -> 7 (pistol) -> 4 -> 1 -> 0 (pistol+).
	assert(ForestryMachine.MAX_HEALTH==12)
	game.attack_cd=0.0; game._punch()
	assert(machine.health==11, "Fists hit the machine")
	game.upgrades["fists"]=true
	game.attack_cd=0.0; game._punch()
	assert(machine.health==9, "Reinforced Fists hit harder")
	game.upgrades.clear(); game.weapon="pistol"; game.player.armed=true
	parts_before=game.parts
	var supplies_before: int = game.supplies.size()
	game.shot_cd=0.0; game._shoot()
	assert(machine.health==7, "The pistol hits the machine")
	game.upgrades["pistol"]=true
	game.shot_cd=0.0; game._shoot()
	assert(machine.health==4, "The Pistol Power Module hits harder")
	assert(shoot_until_gone(machine)==2)
	assert(not game.forest_enemies.has(machine) and game.parts==parts_before+2, "Forestry machine: +2 AI Parts")
	assert(game.supplies.size()==supplies_before+2 and game.supplies[-1].kind=="ammo", "Ground machines drop ammo when you carry the pistol")
	assert(game.supplies[-2].kind=="parts" and game.supplies[-2].item=="scrap" and game.supplies[-2].label_text=="SCRAP +1", "...and a scrap pile for Scout to fetch")
	# ---- Emergency sentry: warning, then a slow pulse that can be jumped or blocked ----
	game.upgrades.clear()
	var sentry = sentries[0]
	assert(absf(sentry.position.y-400)<1, "The first sentry stands on the floor")
	game.weapon="fists"; game.player.armed=false; game.blocking=false; game.stamina=100.0
	game.health=6; game.invulnerable=0.0; game.note_timer=0.0
	game.player.position=Vector2(sentry.position.x-150,400); game.facing=1.0
	step_enemies(func(): return sentry.mode=="warning")
	assert(sentry.mode=="warning" and sentry.pulses.is_empty() and sentry.facing==-1.0 and game.note.contains("EMERGENCY SENTRY"), "The sentry warns before firing")
	var sentry_warned: int = step_enemies(func(): return not sentry.pulses.is_empty())
	assert(sentry.pulses.size()==1 and sentry_warned*0.02>=EmergencySentry.WARN-0.03, "It fires only after the full warning")
	assert(EmergencySentry.PULSE_SPEED<=160.0, "The pulse is slow")
	# Jumping: the pulse passes under the player's feet.
	game.player.position.y=400-50
	step_enemies(func(): return sentry.pulses.is_empty())
	assert(game.health==6, "Jumping clears the pulse")
	game.player.position.y=400
	step_enemies(func(): return not sentry.pulses.is_empty())
	step_enemies(func(): return sentry.pulses.is_empty())
	assert(game.health==5 and game.note.contains("Boundary pulse"), "Standing in its path costs one heart")
	game.invulnerable=0.0
	step_enemies(func(): return not sentry.pulses.is_empty())
	game.blocking=true; game.stamina=100.0
	step_enemies(func(): return sentry.pulses.is_empty())
	assert(game.health==5 and game.stamina==75.0, "Blocking toward the sentry absorbs the pulse")
	game.blocking=false
	# Up close it cannot aim, so fists are safe there.
	game.player.position=Vector2(sentry.position.x-30,400)
	step_enemies(func(): return false,150)
	assert(sentry.pulses.is_empty() and game.health==5, "It holds fire inside its minimum range")
	game.attack_cd=0.0; game._punch()
	assert(sentry.health==EmergencySentry.MAX_HEALTH-1 and EmergencySentry.MAX_HEALTH==7, "Fists reach the sentry up close")
	game.weapon="pistol"; game.player.armed=true
	game.player.position=Vector2(sentry.position.x-150,400)
	parts_before=game.parts
	assert(shoot_until_gone(sentry)==3 and game.parts==parts_before+1, "Emergency sentry: pistol destroys it, +1 AI Part")
	assert(game._forest_threats_disabled()==4)
	game._update_hud()
	assert(game.objective_text.text.contains("Threats disabled   4 / 6") and game.state=="playing" and game.level==3, "Threats are informational; nothing completes")
	# ---- Restart Level restores every Level 3 enemy ----
	var gone_machine = machine
	game._restart_level()
	await frames(3)
	assert(squads().size()==8, "Restart brings the squad machines back")
	clear_squads()
	assert(own_machines().size()==6 and game.forest_threats==6 and game._forest_threats_disabled()==0, "All six machines return")
	assert(own_machines().all(func(e): return e.health==e.MAX_HEALTH) and not is_instance_valid(gone_machine))
	game._update_hud()
	assert(game.objective_text.text.contains("Threats disabled   0 / 6"))
	# ======== Level 3 survivors (fresh from the restart above) ========
	await frames(15)
	var people: Array = game.civilians
	var people_data: Array = game._civilian_lines()
	assert(people.size()==5 and people_data.size()==5, "Exactly five survivors")
	# Unique people, one or two sentences each, met in story order, nothing about what lies past the gate.
	var sentence_end: RegEx = RegEx.new()
	sentence_end.compile("[.!?](\\s|$)")
	var seen_people: Dictionary = {}
	for entry in people_data:
		for field in ["title","line","aside","look"]:
			var key: String = field+":"+str(entry[field])
			assert(not seen_people.has(key), "Survivor %s is unique" % field)
			seen_people[key]=true
		var sentences: int = sentence_end.search_all(str(entry.line)).size()
		assert(sentences>=1 and sentences<=2 and str(entry.line).length()<180, "%s says one or two sentences" % entry.title)
		assert(not str(entry.line).to_lower().contains("campus") and not str(entry.line).to_lower().contains("compute"), "Survivors do not reveal Level 4")
	var themes: Array = [["ranger","model"],["forestry","plan"],["crew","pressure"],["evacuee","wait"],["technician","manual"]]
	for i in range(5):
		assert(str(people_data[i].look)==themes[i][0] and str(people_data[i].line).contains(themes[i][1]), "Survivor %d carries the %s theme" % [i,themes[i][0]])
		assert(people[i].look==str(people_data[i].look))
		if i>0: assert(float(people_data[i].x)>float(people_data[i-1].x), "Survivors are met in story order")
	# Standing where placed, on solid ground.
	for i in range(5):
		var base_y: float = float(people_data[i].get("base",400))
		assert(people[i].is_on_floor() and absf(people[i].position.y-base_y)<2 and absf(people[i].position.x-float(people_data[i].x))<1, "%s stands where placed" % people_data[i].title)
	# Safe: the area the player talks from (30 px either side) is clear of every hazard and every machine's reach.
	var live_sentries: Array = game.forest_enemies.filter(func(e): return e is EmergencySentry)
	for i in range(5):
		var x: float = people[i].position.x
		var surface: float = people[i].position.y
		var lo: float = x-30.0
		var hi: float = x+30.0
		var who: String = str(people_data[i].title)
		if surface>390.0:
			for z in game.fire_zones: assert(hi<z.position.x-z.zone_width/2.0 or lo>z.position.x+z.zone_width/2.0, "%s is not in burning brush" % who)
			for b in game.forest_branches: assert(hi<b.position.x-FallingBranch.HALF_WIDTH-6.0 or lo>b.position.x+FallingBranch.HALF_WIDTH+6.0, "%s is not under a branch" % who)
		for p in game.forest_pipes.filter(func(q): return not q.leak_only):
			if surface>p.position.y-Hazard.VENT_REACH: assert(hi<p.position.x-Hazard.VENT_HALF_WIDTH or lo>p.position.x+Hazard.VENT_HALF_WIDTH, "%s is not in a riser burst" % who)
		for band in bands:
			if band.level>=0.0 and absf(surface-band.level)>=EmergencySentry.LEVEL: continue
			assert(hi<band.lo or lo>band.hi, "%s is outside the %s's reach" % [who,band.name])
		for s in live_sentries:
			# Pulses fly on past the sentry's zone, so check their full travel at the height they hit.
			var pulse_y: float = s.position.y+EmergencySentry.PULSE_Y
			if surface<=pulse_y+2.0 or surface>=pulse_y+44.0: continue
			var reach: float = EmergencySentry.MUZZLE+EmergencySentry.PULSE_RANGE
			assert(hi<s.position.x-reach or lo>s.position.x+reach, "%s is outside the sentry's pulse path" % who)
	# And in practice: standing beside each survivor while every machine runs for a few seconds costs nothing.
	for i in range(5):
		game.health=6; game.invulnerable=0.0
		game.player.position=Vector2(people[i].position.x-10,people[i].position.y); game.player.velocity=Vector2.ZERO
		step_enemies(func(): return false,250)
		assert(game.health==6, "No machine reaches %s" % people_data[i].title)
	# Survivors can't be hurt: shots pass through (no collision layer), punches and machines only target enemies.
	assert(people.all(func(p): return p.collision_layer==0 and not game.forest_enemies.has(p) and not game.guards.has(p)))
	var ranger = people[0]
	game.has_gun=true; game.ammo=10; game.weapon="pistol"; game.player.armed=true
	game.player.position=Vector2(ranger.position.x-60,400); game.facing=1.0
	game.shot_cd=0.0; game._shoot()
	assert(game.ammo==9 and is_instance_valid(ranger) and ranger.hurt==0.0 and game.civilians.size()==5, "Shots pass through survivors")
	game.weapon="fists"; game.player.armed=false
	game.player.position=Vector2(ranger.position.x-20,400); game.attack_cd=0.0; game._punch()
	assert(is_instance_valid(ranger) and ranger.hurt==0.0 and game.civilians.size()==5, "Punches never land on survivors")
	# ---- Talking: Talk prompt and key cap, the line and aside, no signals; counted for the pause menu ----
	var signals_before: int = game.signals
	var reads_before: int = game.read_ids.size()
	for i in range(5):
		game.player.position=Vector2(people[i].position.x-10,people[i].position.y)
		game._find_nearest(); game.note_timer=0.0; game._update_hud()
		assert(game.nearest.has("civilian") and int(game.nearest.civilian)==i and people[i].focused, "%s is the E target" % people_data[i].title)
		assert(game.bottom_text.text=="E · Talk — "+str(people_data[i].title) and game.markers.all(func(m): return not m.focused))
		game._interact()
		assert(game.state=="reading" and game.modal_title.text==str(people_data[i].title).to_upper())
		assert(game.modal_body.text.contains(str(people_data[i].line)) and game.modal_body.text.contains(str(people_data[i].aside)) and not game.modal_body.text.contains("Signals gathered"))
		press(KEY_ENTER)
		assert(game.state=="playing" and game.signals==signals_before and game.read_ids.size()==reads_before, "Talking never gives a signal")
		assert(game.survivors_met.size()==i+1)
	game._interact()
	press(KEY_ENTER)
	assert(game.survivors_met.size()==5, "Talking again does not count twice")
	game._show_pause()
	assert(game.menu_body.text.contains("Survivors found: 5 / 5"))
	game._resume()
	game._update_hud()
	assert(not game.objective_text.text.contains("Survivors"), "Survivors stay out of the objective box: they are optional")
	# ---- Interaction priority where a survivor and a clue are close: the nearer one wins, and wears the key cap ----
	var pairs: int = 0
	var things3: Array = game._place().things
	for i in range(5):
		var person = people[i]
		var surface: float = person.position.y
		for t in range(things3.size()):
			var thing: Dictionary = things3[t]
			if thing.kind!="clue" or absf(float(thing.y)-(surface-22.0))>=float(thing.get("reachY",65)): continue
			if absf(float(thing.x)-person.position.x)>52.0+30.0: continue
			pairs+=1
			var toward: float = signf(float(thing.x)-person.position.x)
			var tag: String = "forest:%d" % t
			game.player.position=Vector2(person.position.x+toward*4.0,surface)
			game._find_nearest(); game.note_timer=0.0; game._update_hud()
			assert(game.nearest.has("civilian") and int(game.nearest.civilian)==i and person.focused and game.markers.all(func(m): return not m.focused), "Beside %s, E talks" % people_data[i].title)
			assert(game.bottom_text.text.begins_with("E · Talk — "))
			game.player.position=Vector2(float(thing.x)-toward*4.0,surface)
			game._find_nearest(); game._update_hud()
			assert(game.nearest.get("id","")==tag and not person.focused and game.markers.any(func(m): return m.tag==tag and m.focused), "Beside %s, E uses the clue" % thing.title)
			assert(game.bottom_text.text.begins_with("E · %s — " % str(thing.get("verb","Read"))))
			# A step nearer the clue than the survivor, with both in reach: the clue still wins.
			game.player.position=Vector2((person.position.x+float(thing.x))/2.0+toward*3.0,surface)
			game._find_nearest()
			assert(game.nearest.get("id","")==tag, "The nearer of %s and %s wins" % [people_data[i].title,thing.title])
	assert(pairs>=3, "Three survivors stand near a clue")
	# ---- Restart Level restores the survivors and clears who you met ----
	var old_ranger = ranger
	game._restart_level()
	await frames(15)
	assert(squads().size()==8, "Restart brings the squad machines back")
	clear_squads()
	assert(game.civilians.size()==5 and game.survivors_met.is_empty() and not is_instance_valid(old_ranger))
	for i in range(5):
		assert(absf(game.civilians[i].position.x-float(people_data[i].x))<1 and game.civilians[i].look==str(people_data[i].look) and not game.civilians[i].focused)
	game._show_pause()
	assert(game.menu_body.text.contains("Survivors found: 0 / 5"))
	game._resume()
	# ======== Manual suppression restoration ========
	var stations: Array = game.valve_stations
	assert(stations.size()==3 and game._place().things.filter(func(t): return t.kind=="valve").size()==3 and game._suppression_total()==3, "Exactly three manual stations")
	assert(stations.all(func(s): return not s.restored and s.flow==0.0) and game.suppression_restored.is_empty(), "Every station starts inactive")
	var station_marks: Array = game.markers.filter(func(m): return m.kind=="valve")
	assert(station_marks.size()==3 and station_marks.all(func(m): return not m.read_already), "Stations have their own marker, not yet checked")
	assert(not game.fire_zones.any(func(z): return z.doused) and not game.forest_pipes.any(func(p): return p.restored) and game.forest_scene.doused_trees.is_empty())
	for i in range(3):
		assert(str(stations[i].config.station).begins_with("VALVE %d" % (i+1)) and stations[i].config.steps.size()==3)
		if i>0: assert(stations[i].position.x>stations[i-1].position.x, "Stations are met in order")
	assert(str(stations[0].config.station).contains("INTAKE BYPASS") and str(stations[1].config.station).contains("RESERVE TANK FEED") and str(stations[2].config.station).contains("HIGHLAND MAIN"))
	game._update_hud()
	assert(game.objective_text.text.contains("•  Suppression restored   0 / 3"))
	game._show_pause()
	assert(game.menu_body.text.contains("Suppression restored 0 / 3"))
	game._resume()
	# ---- Placement: where the player stands to use each station is clear of every hazard and machine ----
	var risers_now: Array = game.forest_pipes.filter(func(p): return not p.leak_only)
	var sentries_now: Array = game.forest_enemies.filter(func(e): return e is EmergencySentry)
	for station in stations:
		var x: float = station.position.x
		var lo: float = x-20.0
		var hi: float = x+20.0
		var label: String = str(station.config.station)
		for z in game.fire_zones: assert(hi<z.position.x-z.zone_width/2.0 or lo>z.position.x+z.zone_width/2.0, "%s is not in burning brush" % label)
		for b in game.forest_branches: assert(hi<b.position.x-FallingBranch.HALF_WIDTH-6.0 or lo>b.position.x+FallingBranch.HALF_WIDTH+6.0, "%s is not under a branch" % label)
		for p in risers_now: assert(hi<p.position.x-Hazard.VENT_HALF_WIDTH or lo>p.position.x+Hazard.VENT_HALF_WIDTH, "%s is not in a riser burst" % label)
		for band in bands:
			if band.level>=0.0 and absf(400.0-band.level)>=EmergencySentry.LEVEL: continue
			assert(hi<band.lo or lo>band.hi, "%s is outside the %s's reach" % [label,band.name])
		for s in sentries_now:
			var pulse_y: float = s.position.y+EmergencySentry.PULSE_Y
			if 400.0<=pulse_y+2.0 or 400.0>=pulse_y+44.0: continue
			var reach: float = EmergencySentry.MUZZLE+EmergencySentry.PULSE_RANGE
			assert(hi<s.position.x-reach or lo>s.position.x+reach, "%s is outside the sentry's pulse path" % label)
		game.player.position=Vector2(x,400); game.player.velocity=Vector2.ZERO
		game._find_nearest(); game.note_timer=0.0; game._update_hud()
		assert(game.nearest.has("thing") and game.nearest.thing.kind=="valve" and game.bottom_text.text=="E · Use — Manual suppression panel", "%s is the E target at its spot" % label)
		assert(game.markers.any(func(m): return m.tag==station.tag and m.focused))
		game.health=6; game.invulnerable=0.0
		step_enemies(func(): return false,250)
		assert(game.health==6, "No machine reaches %s" % label)
	# Ben has nothing extra to say until a station is restored.
	var ben = game.civilians[4]
	var ben_data: Dictionary = game._civilian_lines()[4]
	assert(ben_data.has("followUp"))
	game.player.position=Vector2(ben.position.x-10,ben.position.y)
	game._find_nearest(); game._interact()
	assert(game.modal_title.text==str(ben_data.title).to_upper() and not game.modal_body.text.contains(str(ben_data.followUp)))
	press(KEY_ENTER)
	# ---- Valve 1: the panel, the frozen world, wrong orders, then the right order ----
	var v1 = stations[0]
	game.health=6; game.invulnerable=0.0
	game.player.position=Vector2(v1.position.x,400); game.player.velocity=Vector2.ZERO
	game._find_nearest(); game._interact()
	assert(game.state=="valve" and game.menu_panel.visible and game.menu_title.text=="MANUAL CONTROL" and game.menu_buttons.get_child_count()==4)
	assert(game.menu_body.text.contains("INTAKE BYPASS") and game.menu_body.text.contains("AUTOMATIC ROUTING: ACTIVE") and game.menu_body.text.contains("UNAVAILABLE") and game.menu_body.text.contains("Local pressure: 9%"))
	var pipe_clock: float = game.forest_pipes[0].clock
	var machine_x: float = game.forest_enemies[0].position.x
	await frames(30)
	assert(game.state=="valve" and game.forest_pipes[0].clock==pipe_clock and game.forest_enemies[0].position.x==machine_x and game.health==6, "The forest is frozen while the panel is open")
	assert(not game._valve_step(1))
	assert(game.valve_progress==0 and game.menu_body.text.contains("Manual sequence incomplete") and not v1.restored and game.suppression_restored.is_empty() and game.health==6, "A wrong step only says the sequence is incomplete")
	assert(not game._valve_step(0) and game.valve_progress==1 and game.menu_buttons.get_child(0).text.ends_with("✓") and not game.menu_buttons.get_child(1).text.ends_with("✓"), "A done step shows a check on its button")
	assert(not game._valve_step(2) and game.valve_progress==0 and game.menu_body.text.contains("Manual sequence incomplete"), "Skipping a step resets the sequence")
	assert(not v1.restored and not game.fire_zones[0].doused)
	assert(not game._valve_step(0) and not game._valve_step(1))
	assert(game._valve_step(2), "Steps 1, 2, 3 in order restore the station")
	assert(v1.restored and game.suppression_restored.size()==1 and game.suppression_restored.has(v1.tag) and station_marks[0].read_already)
	assert(game.menu_body.text.contains("RESTORED") and game.menu_body.text.contains("Suppression restored: 1 / 3") and game.menu_buttons.get_child_count()==1, "A restored panel only offers Close")
	assert(not game._valve_step(0) and not game._valve_step(2) and game.suppression_restored.size()==1, "Repeating steps does not count again")
	press(KEY_E)
	assert(game.state=="playing" and game.valve_open=="")
	game._find_nearest(); game.note_timer=0.0; game._update_hud()
	assert(game.bottom_text.text=="E · Use — Manual suppression panel   ✓ restored")
	game._interact()
	assert(game.state=="valve" and game.menu_body.text.contains("MANUAL FLOW: RESTORED") and game.suppression_restored.size()==1, "Using it again does not count again")
	press(KEY_ESCAPE)
	assert(game.state=="playing")
	# Its area changes: the brush fire on its line is out, and the gauge climbs.
	var doused_zone = game.fire_zones[0]
	assert(absf(doused_zone.position.x-1400)<1 and doused_zone.doused, "Valve 1 puts out the brush fire on the Zone 4 line")
	game.health=6; game.invulnerable=0.0
	game.player.position=Vector2(doused_zone.position.x,400); game._update_fires(0.016)
	assert(game.health==6, "The put-out strip no longer burns")
	assert(game.fire_zones.filter(func(z): return z.doused).size()==1 and not game.forest_pipes.any(func(p): return p.restored) and game.forest_branches.all(func(b): return b.state=="idle"), "Nothing else changed")
	await frames(100)
	assert(v1.flow==1.0 and absf(v1.pressure()-float(v1.config.pressureAfter))<0.5, "The station's gauge climbs to its restored pressure")
	# Restored state persists through ordinary play: walking away, talking to a survivor, reading a clue.
	var ranger_now = game.civilians[0]
	game.player.position=Vector2(ranger_now.position.x-10,400); game.player.velocity=Vector2.ZERO
	await frames(20)
	game._find_nearest(); game._interact()
	assert(game.state=="reading")
	press(KEY_ENTER)
	game.player.position=Vector2(1035,400)
	game._find_nearest(); game._interact()
	assert(game.state=="reading" and game.modal_title.text=="RESIDENT ADVISORY")
	press(KEY_ENTER)
	assert(v1.restored and doused_zone.doused and game.suppression_restored.size()==1 and station_marks[0].read_already, "Restored stays restored")
	# Ben now adds his one follow-up line.
	game.player.position=Vector2(ben.position.x-10,ben.position.y)
	game._find_nearest(); game._interact()
	assert(game.modal_body.text.contains(str(ben_data.followUp)) and game.modal_body.text.contains(str(ben_data.line)))
	press(KEY_ENTER)
	# ---- Valve 2, by keyboard: 1 2 3 ----
	var v2 = stations[1]
	game.player.position=Vector2(v2.position.x,400); game.player.velocity=Vector2.ZERO
	game._find_nearest(); game._interact()
	assert(game.state=="valve" and game.menu_body.text.contains("RESERVE TANK FEED") and game.menu_body.text.contains("Local pressure: 6%"))
	press(KEY_2)
	assert(game.valve_progress==0 and game.menu_body.text.contains("Manual sequence incomplete"))
	press(KEY_1); press(KEY_2); press(KEY_3)
	assert(v2.restored and game.suppression_restored.size()==2)
	press(KEY_ESCAPE)
	var log_fire = game.fire_zones[2]
	assert(absf(log_fire.position.x-3150)<1 and log_fire.doused, "Valve 2 puts out the fire under the log by the tank")
	game.health=6; game.invulnerable=0.0
	game.player.position=Vector2(log_fire.position.x,400); game._update_fires(0.016)
	assert(game.health==6)
	assert(not game.fire_zones[1].doused and game.fire_zones[1].covers(Vector2(game.fire_zones[1].position.x,400)), "Unrelated fire strips still burn")
	# ---- Valve 3: the scalding riser by the last ridge becomes a working sprinkler; the trees near the gate are knocked down ----
	var riser = game.forest_pipes.filter(func(p): return absf(p.position.x-3870)<1)[0]
	game.health=6; game.invulnerable=0.0
	game.player.position=Vector2(riser.position.x,400)
	riser.clock=riser.idle_time+riser.warn_time+0.01; game._update_pipes(0.001)
	assert(game.health==5, "Before Valve 3 the riser still scalds")
	game.health=6; game.invulnerable=0.0
	var v3 = stations[2]
	game.player.position=Vector2(v3.position.x,400); game.player.velocity=Vector2.ZERO
	game._find_nearest(); game._interact()
	assert(game.menu_body.text.contains("HIGHLAND MAIN") and game.menu_body.text.contains("CAMPUS PRIORITY") and game.menu_body.text.contains("Local pressure: 3%"))
	press(KEY_1); press(KEY_2); press(KEY_3)
	assert(v3.restored and game.suppression_restored.size()==3)
	press(KEY_ESCAPE)
	# OMNI argues back through every speaker, and Hollis answers on the radio.
	assert(game.state=="story" and game.modal_title.text=="OMNI ARGUES BACK" and game.modal_body.text.contains("97%"), "OMNI argues back after the third valve")
	press(KEY_ENTER)
	assert(game.state=="story" and game.modal_title.text=="STATION 4" and game.modal_body.text.contains("Trust your eyes"))
	press(KEY_ENTER)
	assert(game.state=="playing" and not game.modal.visible)
	assert(riser.restored and riser.state=="idle" and not riser.is_dangerous())
	game.player.position=Vector2(riser.position.x,400)
	riser.clock=riser.idle_time+riser.warn_time+0.01; game._update_pipes(0.01)
	assert(game.health==6 and riser.state=="idle", "The restored riser never bursts again")
	assert(game.forest_scene.doused_trees.size()==2 and game.forest_scene.doused_trees.has(3700.0) and game.forest_scene.doused_trees.has(4100.0), "Valve 3 knocks down the two big trees near the gate")
	var other_riser = game.forest_pipes.filter(func(p): return absf(p.position.x-2950)<1)[0]
	other_riser.clock=other_riser.idle_time+other_riser.warn_time+0.01; other_riser.step(0.001,false)
	assert(not other_riser.restored and other_riser.is_dangerous(), "Other risers still burst")
	assert(game.forest_branches.size()==3 and own_machines().size()==6, "Branches and machines are untouched")
	game._update_hud()
	assert(game.objective_text.text.contains("✓  Suppression restored   3 / 3"))
	game._show_pause()
	assert(game.menu_body.text.contains("Suppression restored 3 / 3"))
	game._resume()
	# All three stations with too few signals still leaves the gate locked.
	game.player.position=Vector2(float(endpoint.x),400)
	game._find_nearest(); game._interact()
	assert(game.modal_body.text.contains("Need more evidence: %d / 7 signals." % game.signals) and not game.modal_body.text.contains("Suppression network incomplete"), "All three stations but too few signals: only the signals are missing")
	assert(game.level==3 and not game.progress_written and game.state=="reading", "Suppression alone does not open the gate")
	press(KEY_ENTER)
	# ---- Restart Level returns every station to inactive ----
	var old_station = v1
	game._restart_level()
	await frames(3)
	assert(squads().size()==8, "Restart brings the squad machines back")
	clear_squads()
	assert(game.suppression_restored.is_empty() and game.valve_stations.size()==3 and game.valve_stations.all(func(s): return not s.restored) and not is_instance_valid(old_station))
	assert(not game.fire_zones.any(func(z): return z.doused) and not game.forest_pipes.any(func(p): return p.restored) and game.forest_scene.doused_trees.is_empty())
	assert(game.markers.filter(func(m): return m.kind=="valve").all(func(m): return not m.read_already))
	game._update_hud()
	assert(game.objective_text.text.contains("•  Suppression restored   0 / 3"))
	# Restore one again, to check that a death resets it too.
	game.player.position=Vector2(game.valve_stations[0].position.x,400)
	game._find_nearest(); game._interact()
	press(KEY_1); press(KEY_2); press(KEY_3); press(KEY_E)
	assert(game.suppression_restored.size()==1 and game.fire_zones[0].doused)
	# Falling in Level 3 offers a Level 3 restart.
	zone=game.fire_zones[1]
	game.health=1; game.invulnerable=0.0
	game.player.position=Vector2(zone.position.x,400)
	game._update_fires(0.016)
	assert(game.state=="lost" and game.modal_title.text=="YOU FELL" and game.modal_hint.text.contains("Level 3"))
	press(KEY_R)
	await frames(3)
	assert(game.level==3 and game.state=="playing" and game.health==6 and game.ammo==carried_ammo)
	assert(game.suppression_restored.is_empty() and game.valve_stations.all(func(s): return not s.restored) and not game.fire_zones[0].doused, "A Level 3 death resets the stations")
	# ======== Finishing Level 3 ========
	var level3_arrival: Dictionary = game.level3_carry.duplicate(true)
	var stars_now: int = game.best_stars
	var scrap_now: int = game.saved_scrap
	var open_note: String = str(game.level3.endpoint.openNote)
	assert(not game._level3_ready() and game.signals==0 and game.suppression_restored.is_empty() and not game.level3_open_announced)
	# Neither requirement: the gate lists both, and never anything optional.
	use_gate(endpoint)
	assert(game.bottom_text.text=="E · Check — Firebreak gate   (still needed: 7 signals, 3 stations)")
	assert(game.state=="reading" and game.modal_body.text.contains("Need more evidence: 0 / 7 signals.") and game.modal_body.text.contains("Suppression network incomplete: 0 / 3 restored."))
	for word in ["hreat","achine","urvivor","drone","sentry"]:
		assert(not game.modal_body.text.contains(word), "The locked gate never lists optional things")
	press(KEY_ENTER)
	game._update_hud()
	assert(game.objective_text.text.contains("•  Reach the far side") and not game.objective_text.text.contains("(open)"))
	# Two stations: both requirements still missing, with the right counts.
	restore_stations([0,1])
	use_gate(endpoint)
	assert(game.modal_body.text.contains("Need more evidence: 0 / 7 signals.") and game.modal_body.text.contains("Suppression network incomplete: 2 / 3 restored."))
	press(KEY_ENTER)
	restore_stations([2])
	assert(not game._level3_ready() and not game.level3_open_announced and not game.forest_scene.gate_open, "Suppression alone does not open the gate")
	# Six signals: one short, and only that is listed.
	read_clues(clues,stand_at,6)
	use_gate(endpoint)
	assert(game.bottom_text.text=="E · Check — Firebreak gate   (still needed: 1 signal)")
	assert(game.modal_body.text.contains("Need more evidence: 6 / 7 signals.") and not game.modal_body.text.contains("Suppression network incomplete"))
	press(KEY_ENTER)
	# The seventh signal opens the forest line.
	read_clues(clues.slice(6),stand_at,1)
	assert(game._level3_ready() and game.level3_open_announced and game.forest_scene.gate_open and game.note==open_note, "7 signals and 3 stations open the gate, with a clear message")
	game._update_hud()
	assert(game.objective_text.text.contains("✓  Signals   7 / 7") and game.objective_text.text.contains("✓  Suppression restored   3 / 3") and game.objective_text.text.contains("→  Reach the far side   (open)"))
	assert(game.objective.text.contains(open_note))
	# Everything optional stayed optional.
	assert(own_machines().size()==6 and game._forest_threats_disabled()==0, "No machine had to be disabled")
	assert(game.survivors_met.is_empty(), "No survivor had to be found")
	assert(game.read_ids.size()==7 and clues.size()-game.read_ids.size()==5, "Five clues are still unread")
	# The ready gate, the ending and the results.
	game.player.position=Vector2(float(endpoint.x),400)
	game._find_nearest(); game.note_timer=0.0; game._update_hud()
	assert(game.bottom_text.text=="E · Continue — Follow Pipeline 7" and game.markers[0].focused)
	game._interact()
	assert(game.state=="ending" and game.modal_title.text=="THE SOURCE UPSTREAM" and game.progress_written, "The Level 3 ending appears")
	var ending: String = game.modal_body.text
	press(KEY_ENTER)
	assert(game.state=="ending" and game.modal_title.text=="THE FIREBREAK GATE" and game.modal_body.text.contains("FRIDAY 00:00") and game.modal_hint.text.contains("E / Enter: continue"), "Then the gate, the Phase 3 sign and Hollis")
	ending+=game.modal_body.text
	for part in ["dust","NORMAL","Pipeline 7","by hand","deciding where everything should go","highlands"]:
		assert(ending.contains(part), "The ending covers: "+part)
	press(KEY_ENTER)
	assert(game.state=="won" and game.modal_title.text=="LEVEL 3 COMPLETE")
	for line in ["Signals gathered: 7 of 12   (7 required)","Suppression restored: 3 / 3","Threats disabled: 0 / 6   (optional)","Survivors found: 0 / 5   (optional)","Time: ","Hits taken: "]:
		assert(game.modal_body.text.contains(line), "Results show: "+line)
	assert(game.modal_hint.text.contains("Enter: continue") and game.modal_hint.text.contains("R: replay Level 3"))
	assert(game.best_stars==stars_now and game.saved_scrap==scrap_now, "Level 3 saves nothing")
	press(KEY_ENTER)
	assert(game.state=="level4_tease" and game.card.visible and game.card_kicker.text=="LEVEL 4" and game.card_title.text=="THE AI FACILITY" and game.card_sub.text==str(game.level3.tease.subtitle), "The Level 4 teaser card appears")
	assert(game.card_hint.text.contains("Enter: start Level 4") and game.card_hint.text.contains("Esc: main menu") and game.card_hint.text.contains("R: replay Level 3"))
	# R on the Level 4 card replays Level 3 from its arrival loadout.
	press(KEY_R)
	await frames(3)
	assert(game.level==3 and game.place_id=="forest" and game.state=="playing" and absf(game.player.position.x-90)<2, "R replays Level 3")
	assert(game.signals==0 and game.read_ids.is_empty() and game.suppression_restored.is_empty() and not game.level3_open_announced and not game.forest_scene.gate_open and not game.progress_written)
	assert(own_machines().size()==6 and own_machines().all(func(e): return e.health==e.MAX_HEALTH) and game.survivors_met.is_empty() and game.health==6)
	assert(game.has_gun and game.ammo==carried_ammo and game.parts==carried_parts and game.upgrades.has("fists"), "The replay keeps the Level 3 arrival loadout")
	# R on the results screen replays Level 3 too; this run also disables a machine and meets a survivor (both optional, both reported).
	game._damage_forest_enemy(game.forest_enemies[0],99)
	game.player.position=Vector2(game.civilians[0].position.x-10,400)
	game._find_nearest(); game._interact(); press(KEY_ENTER)
	restore_stations([0,1,2]); read_clues(clues,stand_at,7)
	use_gate(endpoint)
	assert(game.state=="ending")
	finish_ending()
	assert(game.modal_body.text.contains("Threats disabled: 1 / 6   (optional)") and game.modal_body.text.contains("Survivors found: 1 / 5   (optional)"))
	press(KEY_R)
	await frames(3)
	assert(squads().size()==8); clear_squads()
	assert(game.level==3 and game.state=="playing" and game.signals==0 and own_machines().size()==6 and game.survivors_met.is_empty() and game.parts==carried_parts, "R on the results screen replays Level 3")
	# Enter on the Level 4 card starts Level 4 with the Level 3 loadout (tests/level4_smoke.gd covers the rest).
	restore_stations([0,1,2]); read_clues(clues,stand_at,7)
	use_gate(endpoint); finish_ending(); press(KEY_ENTER)
	assert(game.state=="level4_tease")
	press(KEY_ENTER)
	await frames(3)
	assert(game.level==4 and game.state=="title_card" and game.place_id=="ridge" and game.card_title.text==str(game.level4.card.title), "Enter on the Level 4 card starts Level 4")
	assert(game.has_gun and game.ammo==carried_ammo and game.parts==carried_parts and game.level4_carry.get("parts",-1)==carried_parts, "Level 4 starts with the Level 3 loadout")
	# Esc on the Level 4 card does the same. (Back into Level 3 with the same arrival loadout to get there.)
	game.level3_carry=level3_arrival.duplicate(true)
	game._start_level3()
	await frames(2)
	game._end_title_card(); resume()
	await frames(2)
	assert(game.level==3 and game.ammo==carried_ammo)
	restore_stations([0,1,2]); read_clues(clues,stand_at,7)
	use_gate(endpoint); finish_ending(); press(KEY_ENTER)
	press(KEY_ESCAPE)
	await frames(3)
	assert(game.level==1 and game.state=="menu" and game.menu_panel.visible, "Esc on the Level 4 card returns to the main menu")
	# Back into Level 3 for the checks that follow; Restart Level mid-progress still resets all of it.
	game.level3_carry=level3_arrival.duplicate(true)
	game._start_level3()
	await frames(2)
	game._end_title_card(); resume()
	await frames(3)
	restore_stations([0]); read_clues(clues,stand_at,2)
	game._damage_forest_enemy(game.forest_enemies[0],99)
	game.player.position=Vector2(game.civilians[0].position.x-10,400)
	game._find_nearest(); game._interact(); press(KEY_ENTER)
	game.health=3
	game._restart_level()
	await frames(3)
	assert(squads().size()==8, "Restart brings the squad machines back")
	clear_squads()
	assert(game.level==3 and game.state=="playing" and game.health==6 and game.signals==0 and game.read_ids.is_empty() and game.suppression_restored.is_empty(), "Restart Level resets signals and stations")
	assert(own_machines().size()==6 and game.survivors_met.is_empty() and not game.fire_zones[0].doused and game.forest_branches.all(func(b): return b.state=="idle"), "Restart Level resets machines, hazards and survivors found")
	assert(game.has_gun and game.ammo==carried_ammo and game.parts==carried_parts and game.upgrades.has("fists"), "Restart keeps the arrival loadout")
	# ---- Return to Main Menu still works ----
	game._show_pause()
	game._return_to_menu()
	await frames(3)
	assert(game.level==1 and game.state=="menu" and game.place_id=="street" and game.menu_panel.visible)
	assert(not game.has_gun and game.parts==0 and game.upgrades.is_empty() and game.fire_zones.is_empty() and game.level3_carry.is_empty())
	assert(game._street_left()==4)
	# Level 1's own signals are untouched: 0 / 14, its own clue keys, no forest data.
	game._update_hud()
	assert(game.signals==0 and game.read_ids.is_empty() and game._signals_needed()==14 and game.hud.text.contains("Signals 0/14"))
	assert(not game.data.places.has("forest") and not game._place().things.any(func(t): return t.get("art","") in ["terminal","relay","forwarder"]))
	# Level 1 gets none of the Level 3 hazards.
	assert(game.forest_branches.is_empty() and game.forest_pipes.is_empty() and level3_nodes().is_empty(), "No Level 3 hazards in Level 1")
	assert(own_machines().is_empty() and game.forest_threats==0 and game.guards.size()==4, "Level 1 has its own 4 security bots and no Level 3 machines")
	assert(squads().size()==7 and game.squad_state.keys().all(func(k): return k.begins_with("sq_1_")), "Level 1 has its own 7 squad machines on the street")
	assert(game.civilians.size()==8 and game.civilians.all(func(c): return c.look=="") and game._civilian_lines()==game.story.civilians and game.survivors_met.is_empty(), "Level 1 residents are unchanged")
	assert(game.valve_stations.is_empty() and game.suppression_restored.is_empty() and game.forest_scene==null and not game.markers.any(func(m): return m.kind=="valve"), "No suppression stations in Level 1")
	# ---- Esc on the Level 3 card goes to the main menu ----
	game._on_level2_pressed()
	await frames(2)
	game._end_title_card(); resume()
	# Level 2 gets none of the Level 3 hazards, and its own vents keep their original timing.
	await frames(2)
	assert(game.level==2 and game.seabed_hazards.size()==8)
	# Level 2's signals are untouched: 0 / 6 with its own 10 seabed clues.
	game._update_hud()
	assert(game.signals==0 and game.read_ids.is_empty() and game._signals_needed()==6 and game.hud.text.contains("Signals 0/6"))
	assert(game.level2.places.seabed.things.filter(func(t): return t.kind=="clue").size()==10)
	assert(game.forest_branches.is_empty() and game.forest_pipes.is_empty() and game.fire_zones.is_empty() and level3_nodes().is_empty(), "No Level 3 hazards in Level 2")
	assert(own_machines().is_empty() and game.forest_threats==0 and game.guards.size()==5 and game.drones.size()==2, "Level 2 keeps its own 5 bots and 2 drones and no Level 3 machines")
	assert(squads().size()==10 and game.squad_state.keys().all(func(k): return k.begins_with("sq_2_")), "Level 2 has its own 10 squad machines on the seabed")
	clear_squads()
	assert(game.civilians.size()==5 and game.civilians.all(func(c): return c.look=="") and game._civilian_lines()==game.level2.places.seabed.survivors, "Level 2 survivors are unchanged")
	assert(game.valve_stations.is_empty() and game.suppression_restored.is_empty() and game.forest_scene==null and not game.markers.any(func(m): return m.kind=="valve"), "No suppression stations in Level 2")
	game.player.position=game.civilians[0].position+Vector2(-8,0)
	game._find_nearest(); game.note_timer=0.0; game._update_hud()
	assert(game.bottom_text.text=="E · Talk — "+str(game.level2.places.seabed.survivors[0].title))
	game._interact()
	assert(game.survivors_met.is_empty(), "Level 2 talks are not counted as Level 3 survivors")
	press(KEY_ENTER)
	assert(not game.seabed_hazards.any(func(h): return h is SuppressionPipe))
	for vent in game.seabed_hazards.filter(func(h): return h.kind=="vent"):
		assert(vent.idle_time==Hazard.VENT_IDLE and vent.warn_time==Hazard.VENT_WARN and vent.burst_time==Hazard.VENT_BURST)
	game._show_level3_tease()
	press(KEY_ESCAPE)
	await frames(3)
	assert(game.level==1 and game.state=="menu")
	# ---- A run without the pistol or upgrades carries neither ----
	game._on_level2_pressed()
	await frames(2)
	game._end_title_card(); resume()
	assert(game.level==2 and not game.has_gun)
	game._show_level3_tease()
	press(KEY_ENTER)
	await frames(2)
	assert(game.level==3 and not game.has_gun and game.ammo==0 and game.upgrades.is_empty() and game._fist_damage()==1)
	game._end_title_card(); resume()
	game._switch_weapon()
	assert(game.weapon=="fists" and game.note.contains("without the pistol"))
	assert(game.best_stars==stars_before and game.saved_scrap==scrap_before, "Level 3 never touches saved stars or scrap")
	print("PASS: level 2 completion to level 3 card, Enter starts level 3, title card, intro, forest environment and props, separate level 3 data, no level 2 enemies/hazards/loot, pistol/ammo/AI Parts/upgrade carry-over, health/fists/signals reset, objective box, walking, jumping, weapon switching, shooting, punching, blocking, emergency broadcasts, every platform holds the player, burning brush (one heart, no instant kill, jumpable, logs safe), far-side gate, 12 clues with distinct props in story order, target 7, clues reachable from safe spots, +1 per read and no double count, n / 7 on HUD/objective/pause, level 3-only clue keys, signals alone stay locked, status signs (once, no signals, never over a broadcast), restart clears clue progress, level 1 and 2 signals untouched, 6 level 3 machines placed clear of spawn/gate/clues/hazards, fire drone warning/dump/dodge/pistol-only/upgrade, forestry machine warning/swing/block/fist and pistol damage/upgrades, emergency sentry warning/pulse jump/hit/block/close-range punch, AI Parts 1/2/1 and ammo drops, optional threats line, restart restores machines, 5 survivors (unique, 1-2 sentences, story order, outfits, no signals, can't be shot or punched, clear of hazards and machine reach, nearer-wins E priority beside clues, pause count, restart restores them), 3 manual suppression stations (inactive at start, safe placement, panel freezes the forest, wrong order and skipped steps reset, in-order restore counted once, fire strips doused, riser restored, trees knocked down, unrelated hazards kept, persistence, Ben follow-up, n / 3 on objective and pause, suppression alone stays locked, restart and death reset), level 3 completion (neither/signals-only/suppression-only locked, 7 + 3 opens, optional threats/survivors/clues, locked gate lists only missing, ready prompt, ending, results, level 4 card, R from results and card replays level 3, Enter starts level 4, Esc to menu, restart resets), restart keeps carried loadout, hazard placement (spawn/gate clear, not stacked, jumpable), fire damages once with invulnerability, branch warning before fall, falling branch damage, burning fallen branch, branch dodge with real input, suppression riser warning/burst/safe spots/loop, leak-only riser and sign, hazards reset on restart, fall restarts level 3, no level 3 hazards in level 1 or level 2, return to main menu, Esc on level 3 card, no-pistol carry")
	TestSupport.restore(support_backup)
	quit()
