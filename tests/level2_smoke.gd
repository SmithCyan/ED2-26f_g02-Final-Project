extends SceneTree
## Run: godot --headless --path . --script tests/level2_smoke.gd --quit-after 1200
## Level 2: teaser -> title card -> intro -> seabed, loadout carry-over, clues, hazards, enemies, survivors,
## containers, crafting, far-side requirements, ending, results, Level 3 teaser, restart.
const TestSupport = preload("res://tests/test_support.gd")
var support_backup: Dictionary = {}
const MaintenanceBot = preload("res://scripts/maintenance_bot.gd")
const SentryBot = preload("res://scripts/sentry_bot.gd")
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
func disable_bots():
	for bot in game.guards.filter(func(g): return g is MaintenanceBot):
		game._damage_guard(bot,99)
func reach_far_side(signals: int):
	game.player.position=Vector2(4090,400); game.player.velocity=Vector2.ZERO
	game.signals=signals
func finish_ending():
	# Enter through every ending page to the results.
	var guard: int = 0
	while game.state=="ending" and guard<6:
		press(KEY_ENTER); guard+=1
func complete_level2():
	# Meets both requirements and interacts with the far-side marker.
	reach_far_side(6); disable_bots(); game._interact()
func enter_level2_from_menu():
	game._on_level2_pressed()
	await frames(2)
	game._end_title_card(); resume()
	await frames(2)
func check():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	support_backup=TestSupport.prepare(game)
	game._start_game(); game._end_title_card(); resume()
	await frames(3)
	# ---- AI Parts in Level 1: security bot +1, drone +1, hunter robotaxi +2; restarting Level 1 resets them ----
	assert(game.parts==0 and game.hud.text.contains("AI Parts 0"))
	game._damage_guard(game.guards[0],game.GUARD_HP)
	assert(game.parts==1 and game.note.contains("+1 AI PART"))
	game._restart_level()
	await frames(2)
	assert(game.level==1 and game.state=="playing" and game.parts==0 and game._street_left()==4, "Restarting Level 1 resets AI Parts")
	game._damage_guard(game.guards[0],game.GUARD_HP)
	game._damage_drone(game.drones[0],game.DRONE_HP)
	assert(game.parts==2 and game.note.contains("Drone destroyed"))
	game._damage_hunter(game.HUNTER_HP)
	assert(game.parts==4 and game.note.contains("+2 AI PARTS"))
	game._update_hud()
	assert(game.hud.text.contains("AI Parts 4") and game.upgrades.is_empty())
	assert(game._fist_damage()==game.FIST_DAMAGE and game.FIST_DAMAGE==1 and game._pistol_damage()==game.PISTOL_DAMAGE and game.PISTOL_DAMAGE==2, "Level 1 keeps base damage")
	# Simulate a finished Level 1 run with the pistol, some ammo spent, damage taken and signals gathered.
	game.has_gun=true; game.weapon="pistol"; game.ammo=7; game.health=2; game.signals=14
	game.read_ids["street:0"]=true
	game._show_tease()
	assert(game.state=="tease" and game.card_title.text=="THE DRIED OCEAN")
	assert(game.card_hint.text.contains("Enter: start Level 2"))
	# Enter on the teaser card starts Level 2.
	var enter: InputEventKey = InputEventKey.new()
	enter.physical_keycode=KEY_ENTER; enter.pressed=true
	game._unhandled_key_input(enter)
	await frames(2)
	assert(game.level==2 and game.state=="title_card")
	assert(game.card_kicker.text=="LEVEL 2" and game.card_title.text=="THE DRIED OCEAN")
	game._end_title_card()
	assert(game.state=="intro" and game.modal.visible and game.modal_title.text=="THE DRIED OCEAN")
	resume()
	await frames(5)
	# Carried: pistol unlock and remaining ammo. Reset: full health, fists, no signals or Level 1 state.
	assert(game.place_id=="seabed" and game.player.is_on_floor())
	assert(game.has_gun and game.ammo==7)
	assert(game.parts==4 and game.upgrades.is_empty(), "AI Parts carry from Level 1 into Level 2")
	assert(game.health==6 and game.weapon=="fists" and not game.player.armed)
	assert(game.signals==0 and game.read_ids.is_empty() and game.loot_state.is_empty())
	# Level 2 has its own enemies (from level2.json) and none of Level 1's: no street bots, cars, hunter or street drones.
	# Its only civilians are the five survivors.
	assert(game.guard_state.size()==5 and game.guards.size()==5 and game.drones.size()==2)
	assert(game.guard_state.keys().all(func(k): return k.begins_with("seabed_")) and game.drone_state.keys().all(func(k): return k.begins_with("seabed_")))
	assert(game.civilians.size()==5 and game.traffic.is_empty() and game.hunter==null)
	# Level 2 machines are their own, tougher types: two 8 HP industrial sentries and three 9 HP maintenance bots.
	var sentries: Array = game.guards.filter(func(g): return g is SentryBot)
	assert(SentryBot.MAX_HEALTH==8 and MaintenanceBot.MAX_HEALTH==9)
	assert(sentries.size()==2 and sentries.all(func(s): return s.health==SentryBot.MAX_HEALTH and (s.collision_layer & 5)!=0))
	assert(game.guards.filter(func(g): return g is MaintenanceBot).all(func(b): return b.health==MaintenanceBot.MAX_HEALTH))
	assert(game.guards.all(func(g): return g is SentryBot or g is MaintenanceBot), "No Level 1 security bots on the seabed")
	assert(game.hud.text.contains("Signals 0/6") and game.hud.text.contains("AI Parts 4") and game.hud.text.ends_with("FISTS"))
	assert(game.objective_text.text.contains("Gather signals   0 / 6"))
	for id in ["bot_charge","vent_burst","crack_rumble","crack_collapse","hurt"]:
		assert(game.sfx.has_sound(id), "Missing synthesized sound: "+id)
	assert(game.seabed_hazards.size()==8, "Level 2 builds its hazards")
	assert(game.objective_panel.visible and game.objective_text.text.begins_with("EXPLORE THE DRIED SEABED"))
	assert(str(game.level2.intro.text).contains("6 signals") and str(game.level2.intro.text).contains("3 yellow maintenance bots"), "The intro states the goals")
	assert(game.objective.text.contains("then head east"), "The HUD always shows the next step")
	game._switch_weapon()
	assert(game.weapon=="pistol" and game.ammo==7)
	game._switch_weapon()
	# Platforms are standable: drop the player onto the cargo ship deck.
	game.player.position=Vector2(2200,280); game.player.velocity=Vector2.ZERO
	await frames(20)
	assert(game.player.is_on_floor() and absf(game.player.position.y-300)<2, "Ship deck is a platform")
	# Walk to the far side: camera follows, and with nothing done the endpoint only explains what is missing.
	game.player.position=Vector2(4090,400)
	await frames(30)
	assert(game.camera.position.x>3600)
	game._interact()
	assert(game.state=="reading" and game.modal_title.text=="THE FAR SIDE" and game.level==2)
	assert(game.signals==0 and not game.progress_written)
	resume()
	# ---- Level 2 clues: separate data, separate count, target of 6, no completion ----
	var things: Array = game._place().things
	var clues: Array = []
	for i in range(things.size()):
		if things[i].kind=="clue": clues.append(i)
	assert(clues.size()==10 and game._signals_needed()==6 and game.markers.size()==things.size())
	assert(game.data.places.has("street") and not game.data.places.has("seabed"), "Level 1 data holds no Level 2 clues")
	for i in clues:
		assert(str(things[i].title)!="" and str(things[i].text).length()>40 and str(things[i].text).length()<400)
	for n in range(clues.size()):
		var thing: Dictionary = things[clues[n]]
		game.player.position=Vector2(thing.x,float(thing.y)+22)
		game._interact()
		assert(game.state=="reading" and game.modal_title.text==str(thing.title).to_upper())
		assert(game.signals==n+1 and game.read_ids.has("seabed:%d" % clues[n]) and game.markers[clues[n]].read_already)
		var expected: String = "Signals gathered: %d / 6" % mini(n+1,6)
		assert(game.modal_body.text.contains(expected), "Panel shows "+expected)
		assert(game.modal_body.text.contains("not open yet")==(n+1>=6))
		resume()
		if n==2:
			# Re-reading a clue never counts twice.
			game.player.position=Vector2(things[clues[0]].x,float(things[clues[0]].y)+22)
			game._interact(); resume()
			assert(game.signals==3)
	assert(game.signals==10 and game.read_ids.size()==10)
	game._update_hud()
	assert(game.hud.text.contains("Signals 6/6") and game.objective_text.text.contains("✓  Gather signals   6 / 6"))
	assert(game.state=="playing" and game.level==2 and not game.progress_written, "Level 2 does not complete yet")
	# ---- Hazards: pipe vents ----
	var vents: Array = game.seabed_hazards.filter(func(h): return h.kind=="vent")
	var cracks: Array = game.seabed_hazards.filter(func(h): return h.kind=="crack")
	assert(vents.size()==4 and cracks.size()==4)
	var vent = vents[0]
	game.health=6; game.invulnerable=0; game.player.velocity=Vector2.ZERO
	game.player.position=Vector2(vent.position.x,400)
	vent.clock=0.5; game._update_seabed(0.001)
	assert(vent.state=="idle" and game.health==6, "Idle vent is harmless")
	vent.clock=vent.VENT_IDLE+0.05; game._update_seabed(0.001)
	assert(vent.state=="warning" and game.health==6 and game.note.contains("hissing"), "Warning comes before the burst and does no damage")
	vent.clock=vent.VENT_IDLE+vent.VENT_WARN+0.05; game._update_seabed(0.001)
	assert(vent.state=="burst" and game.health==5 and game.invulnerable>0 and game.note.contains("Pipe burst"))
	assert(game.screen_flash.modulate.a>0, "Burst uses the normal hurt flash")
	game._update_seabed(0.001)
	assert(game.health==5, "One burst hurts once")
	# Avoidable: step aside, jump over the column, or wait for the burst to end.
	game.invulnerable=0
	game.player.position=Vector2(vent.position.x+60,400); game._update_seabed(0.001)
	assert(game.health==5, "Beside the column is safe")
	game.player.position=Vector2(vent.position.x,400-vent.VENT_REACH-12); game._update_seabed(0.001)
	assert(game.health==5, "Above the column is safe")
	game.player.position=Vector2(vent.position.x,400)
	vent.clock=vent.VENT_IDLE+vent.VENT_WARN+vent.VENT_BURST-0.002; game._update_seabed(0.01)
	assert(vent.state=="idle" and game.health==5, "Burst ends and the pipe is safe again")
	# The loop runs idle -> warning -> burst -> idle with at least a second of warning.
	var order: Array = []
	var loop_vent = vents[1]
	loop_vent.clock=0.0; loop_vent.state="idle"
	for i in range(480):
		loop_vent.step(0.01,false)
		if order.is_empty() or order[order.size()-1]!=loop_vent.state: order.append(loop_vent.state)
	assert(order==["idle","warning","burst","idle"], "Vent cycle order: "+str(order))
	assert(loop_vent.VENT_WARN>=1.0 and loop_vent.VENT_IDLE>=2.0)
	# ---- Hazards: cracked floor ----
	game.health=6; game.invulnerable=0
	var crack = cracks[0]
	assert(crack.state=="stable")
	game.player.position=Vector2(crack.position.x+300,400)
	game._update_seabed(0.5)
	assert(crack.state=="stable", "Walking past a crack does nothing")
	game.player.position=Vector2(crack.position.x,400); game.player.velocity=Vector2.ZERO
	await frames(3)
	assert(crack.state=="warning" and game.player.is_on_floor(), "Standing on a crack starts the warning")
	assert(game.note.contains("cracking") and game.health==6)
	assert(game.shake>0, "The crack shakes the screen")
	# Jump away: the player is clear of the zone by the time it gives way.
	game.player.position=Vector2(crack.position.x+120,400)
	crack.clock=crack.CRACK_WARN-0.01; game._update_seabed(0.02)
	assert(crack.state=="open" and game.health==6, "Leaving in time avoids the collapse")
	game.player.position=Vector2(crack.position.x,400-80)
	game._update_seabed(0.01)
	assert(game.health==6, "Airborne over the open gap is safe")
	game.player.position=Vector2(crack.position.x,400)
	game._update_seabed(0.01)
	assert(game.health==5 and game.note.contains("seabed gave way"), "Staying on the open gap hurts")
	# It settles and can be triggered again.
	game.invulnerable=0; game.player.position=Vector2(crack.position.x+300,400)
	for i in range(int((crack.CRACK_OPEN+crack.CRACK_SETTLE)/0.05)+4): crack.step(0.05,false)
	assert(crack.state=="stable", "Crack settles back")
	crack.step(0.01,true)
	assert(crack.state=="warning", "Crack can be set off again")
	# Staying put through the whole warning gets the player hurt.
	var trap = cracks[1]
	game.health=6; game.invulnerable=0
	game.player.position=Vector2(trap.position.x,400); game.player.velocity=Vector2.ZERO
	await frames(3)
	assert(trap.state=="warning")
	trap.clock=trap.CRACK_WARN-0.01; game._update_seabed(0.02)
	assert(trap.state=="open" and game.health==5)
	# The dock crack triggers from the dock, not from the ground underneath it.
	var dock_crack = cracks[3]
	assert(dock_crack.position.y==325)
	game.player.position=Vector2(dock_crack.position.x,400)
	assert(not dock_crack.covers(game.player.position), "Ground under a dock is not the dock")
	assert(dock_crack.covers(Vector2(dock_crack.position.x,325)))
	# Reading pauses every hazard.
	var frozen: float = vent.clock
	game.state="reading"
	await frames(4)
	assert(vent.clock==frozen, "Hazards stop while reading")
	resume()
	# ---- Enemies: maintenance bots (pressure burst), security bots and drones ----
	# The hazard checks above parked the player beside the first bot, so start from freshly restarted enemies.
	game._restart_level()
	await frames(2)
	assert(game.state=="playing" and game.level==2)
	# ---- Survivors: peaceful, short, unique, spread across the level, and never a signal ----
	var survivor_data: Array = game._civilian_lines()
	assert(survivor_data.size()==5 and game.civilians.size()==5 and game.civilians.all(func(c): return c.role=="civilian"))
	assert(game.data.places.street.get("survivors",null)==null and game.story.civilians.size()==8, "Level 1 residents are separate data")
	var seen_lines: Dictionary = {}
	for entry in survivor_data:
		assert(str(entry.title)!="" and str(entry.aside)!="")
		assert(str(entry.line).length()>40 and str(entry.line).length()<200, "Short line: "+str(entry.title))
		assert(not seen_lines.has(str(entry.line)), "Every survivor has a unique line")
		seen_lines[str(entry.line)]=true
	var spots: Array = game.civilians.map(func(c): return c.home_x)
	assert(spots[0]<500 and spots[4]>4000 and spots.size()==5, "Survivors span the level from the first dock to the trench")
	assert(spots.any(func(x): return x>1050 and x<1260) and spots.any(func(x): return x>2010 and x<2440), "One on the fishing boat and one on the cargo ship")
	await frames(15)
	for i in range(5):
		var person = game.civilians[i]
		var floor_y: float = float(survivor_data[i].base) if survivor_data[i].has("base") else 400.0
		assert(person.is_on_floor() and absf(person.position.y-floor_y)<2.0, "Survivor %d stands on its platform" % i)
		if float(survivor_data[i].range)==0.0:
			assert(person.position.x==person.home_x, "A survivor with no range stays put")
	var signals_before: int = game.signals
	for i in range(5):
		var person = game.civilians[i]
		game.player.position=person.position; game.player.velocity=Vector2.ZERO; game.facing=1.0
		game._interact()
		if survivor_data[i].has("pages"):
			# Gus tells his story the first time, then hands over Dad's handwheel.
			assert(game.state=="story" and game.modal_title.text=="GUS'S BOAT" and game.modal_body.text.contains("Danny Moreno"))
			var pages_seen: int = 0
			while game.state=="story" and pages_seen<6:
				press(KEY_ENTER); pages_seen+=1
			assert(pages_seen==survivor_data[i].pages.size() and game.gus_gave_wheel, "Gus's pages play once")
			assert(game.state=="showcase" and game.showcase.title=="THE IRON HANDWHEEL", "Gus hands over the handwheel")
			game.showcase.finish()
			assert(game.state=="playing")
			game._interact()
		assert(game.state=="reading" and game.modal_title.text==str(survivor_data[i].title).to_upper(), "Survivor %d talks" % i)
		assert(game.modal_body.text.contains(str(survivor_data[i].line)) and not game.modal_body.text.contains("Signals gathered"))
		assert(game.signals==signals_before and game.read_ids.is_empty(), "Talking never awards a signal")
		resume()
		game.note_timer=0.0; game._update_hud()
		assert(game.bottom_text.text.contains("Talk") and game.bottom_text.text.contains(str(survivor_data[i].title)), "Survivor shows the talk prompt")
	# Once the water contract has been read, Gus has more to say about it.
	var gus_data: Dictionary = survivor_data.filter(func(e): return e.has("followUpAfter"))[0]
	var gus = game.civilians[survivor_data.find(gus_data)]
	game.player.position=gus.position; game._interact()
	assert(game.state=="reading" and not game.modal_body.text.contains(str(gus_data.followUp)), "No follow-up before the contract")
	resume()
	game.read_ids[str(gus_data.followUpAfter)]=true
	game._interact()
	assert(game.state=="reading" and game.modal_body.text.contains("Accept"), "Gus talks about the contract once it has been read")
	resume()
	game.read_ids.clear()
	var bots: Array = game.guards.filter(func(g): return g is MaintenanceBot)
	assert(bots.size()==3 and game._maintenance_left()==3 and game.guards.size()==5)
	assert(bots.map(func(b): return b.home_x)==[1600.0,2720.0,3930.0], "Bots start where level2.json puts them")
	assert(bots.all(func(b): return b.health==MaintenanceBot.MAX_HEALTH and b.mode=="patrol"))
	assert(bots.all(func(b): return (b.collision_layer & 5)!=0), "Pistol ray and punches can hit a maintenance bot")
	assert(game.guards.size()-bots.size()==2, "Two industrial sentries share the seabed")
	assert(game.objective_text.text.contains("Disable maintenance bots   3 left"))
	assert(game.drones.all(func(d): return d.tag.begins_with("seabed_")) and game.drones[0].left==2020 and game.drones[1].left==1700)
	# Warning: within range and on its level, the bot locks its facing and builds pressure without hurting.
	var bot = bots[0]
	game.health=6; game.invulnerable=0; game.blocking=false; game.stamina=100.0; game.facing=1.0; game.weapon="fists"
	game.player.velocity=Vector2.ZERO; game.player.position=Vector2(bot.position.x-90,400)
	game._update_guards(0.01)
	assert(bot.mode=="windup" and bot.facing==-1.0 and game.health==6 and game.note.contains("building pressure"), "Warning comes first and does no damage")
	# Burst: low, short, straight ahead; one hit, and only once.
	var steps: int = 0
	while bot.mode!="burst" and steps<200:
		game._update_guards(0.01); steps+=1
	assert(bot.mode=="burst" and steps>=95, "Pressure builds for about a second")
	assert(game.health==5 and bot.resolved and game.invulnerable>0 and game.note.contains("Pressure burst"))
	game.invulnerable=0; game._update_guards(0.01)
	assert(game.health==5, "One burst hurts once")
	for i in range(40): game._update_guards(0.01)
	assert(bot.mode=="vent")
	game.invulnerable=0; game._update_guards(0.01)
	assert(game.health==5 and bot.mode=="vent", "A venting bot is harmless")
	# Venting is the window for fists, and damage is saved to the bot's state.
	game.player.position=Vector2(bot.position.x-30,400); game.attack_cd=0.0
	game._punch()
	assert(bot.health==MaintenanceBot.MAX_HEALTH-1 and game.guard_state[bot.guard_id].hp==bot.health)
	# Block: facing the bot with guard up negates the burst for stamina instead of health.
	var blocker = bots[1]
	game.health=6; game.invulnerable=0; game.stamina=100.0; game.facing=1.0; game.blocking=true
	game.player.position=Vector2(blocker.position.x-90,400)
	steps=0
	while blocker.mode!="burst" and steps<200:
		game._update_guards(0.01); steps+=1
	assert(game.health==6 and game.stamina==75.0 and blocker.resolved and game.note.contains("Blocked"), "Blocking the burst costs guard, not health")
	game.blocking=false
	# Jumping clears the low burst, and standing behind the bot is safe.
	var jumper = bots[2]
	jumper.mode="burst"; jumper.timer=0.3; jumper.resolved=false; jumper.facing=-1.0
	game.health=6; game.invulnerable=0
	game.player.position=Vector2(jumper.position.x-90,400-70); game._update_guards(0.01)
	assert(game.health==6 and not jumper.resolved, "A jump clears the burst")
	game.player.position=Vector2(jumper.position.x+90,400); game._update_guards(0.01)
	assert(game.health==6 and not jumper.resolved, "The burst only reaches forward")
	jumper.mode="patrol"
	# Disabling bots: ammo drops, AI Parts, and the objective count follows.
	game.has_gun=true
	var parts_before_bots: int = game.parts
	game._damage_guard(bot,MaintenanceBot.MAX_HEALTH)
	assert(game._maintenance_left()==2 and game.guards.size()==4 and game.note.contains("2 left") and game.note.contains("+2 AI PARTS"))
	game._damage_guard(blocker,MaintenanceBot.MAX_HEALTH); game._damage_guard(jumper,MaintenanceBot.MAX_HEALTH)
	assert(game._maintenance_left()==0 and game.guards.size()==2 and game.supplies.size()>=3, "Ammo still drops alongside AI Parts")
	assert(game.parts==parts_before_bots+6, "Each maintenance bot gives 2 AI Parts")
	var sentry_kill = game.guards.filter(func(g): return g is SentryBot)[0]
	game._damage_guard(sentry_kill,SentryBot.MAX_HEALTH-1)
	assert(is_instance_valid(sentry_kill) and game.parts==parts_before_bots+6, "A damaged sentry gives nothing yet")
	game._damage_guard(sentry_kill,1)
	assert(game.parts==parts_before_bots+7 and game.note.contains("Industrial sentry disabled"), "A sentry gives 1 AI Part")
	game._restart_level()
	await frames(2)
	assert(game.parts==4, "Restart returns AI Parts to what was carried out of Level 1")
	bot=game.guards.filter(func(g): return g is MaintenanceBot)[0]
	blocker=game.guards.filter(func(g): return g is MaintenanceBot)[1]
	jumper=game.guards.filter(func(g): return g is MaintenanceBot)[2]
	game._damage_guard(bot,MaintenanceBot.MAX_HEALTH); game._damage_guard(blocker,MaintenanceBot.MAX_HEALTH); game._damage_guard(jumper,MaintenanceBot.MAX_HEALTH)
	assert(game._maintenance_left()==0)
	# That restart replaced the hazards; track the new ones for the restart check below.
	vent=game.seabed_hazards.filter(func(h): return h.kind=="vent")[0]
	trap=game.seabed_hazards.filter(func(h): return h.kind=="crack")[1]
	game._update_hud()
	assert(game.objective_text.text.contains("✓  Disable maintenance bots   0 left") and game.objective.text.contains("Maintenance bots: 0 left"))
	# Seabed drones take three pistol hits, like the street's, and stay down.
	var drone = game.drones[0]
	game._damage_drone(drone,1)
	assert(game.drones.size()==2 and game.drone_state[drone.tag].hp==game.DRONE_HP-1)
	game._damage_drone(drone,1)
	assert(game.drones.size()==2 and game.drone_state[drone.tag].hp==1)
	game._damage_drone(drone,1)
	assert(game.drones.size()==1 and game.drone_state[drone.tag].hp<=0)
	# Restart Level replays Level 2 with the same carried loadout, not Level 1.
	game.ammo=1; game.health=3
	var old_vent = vent
	var old_trap = trap
	game._restart_level()
	await frames(2)
	assert(game.level==2 and game.place_id=="seabed" and game.state=="playing")
	assert(game.has_gun and game.ammo==7 and game.health==6 and game.weapon=="fists")
	assert(game.parts==4 and game.upgrades.is_empty())
	# Signals, read clues and both hazard types are back to their starting state.
	assert(game.signals==0 and game.read_ids.is_empty() and game.hud.text.contains("Signals 0/6"))
	assert(game.markers.all(func(m): return not m.read_already))
	assert(not is_instance_valid(old_vent) and not is_instance_valid(old_trap), "Old hazards are discarded")
	assert(game.seabed_hazards.size()==8)
	# Every enemy is back at full health: five guards, three of them maintenance bots, and both drones.
	assert(game.guards.size()==5 and game._maintenance_left()==3 and game.drones.size()==2 and game.civilians.size()==5)
	assert(game.guards.all(func(g): return g.health==game.guard_state[g.guard_id].hp and g.health>=3))
	assert(game.drone_state.values().all(func(e): return int(e.hp)==game.DRONE_HP))
	assert(game.guards.filter(func(g): return g is MaintenanceBot).all(func(b): return b.mode=="patrol" and not b.resolved))
	for hazard in game.seabed_hazards:
		assert(not hazard.is_dangerous())
		if hazard.kind=="crack":
			assert(hazard.state=="stable")
		else:
			var start: float = float(game.level2.places.seabed.hazards[game.seabed_hazards.find(hazard)].offset)
			assert(absf(hazard.clock-start)<0.2, "Vent cycle restarts at its offset")
	# Dying on a hazard offers the same restart.
	game.invulnerable=0; game.health=1
	game._hurt(0,false,"test")
	assert(game.state=="lost" and game.modal_title.text=="YOU FELL")
	game._restart_level()
	await frames(2)
	assert(game.state=="playing" and game.health==6 and game.seabed_hazards.size()==8)
	# ---- Cargo containers: three enterable interiors that leave the seabed exactly as it was ----
	var doors: Array = game._place().things.filter(func(t): return t.kind=="door")
	# Story order along the seabed: override storage first, the workshop mid-way, the hidden records last.
	assert(doors.map(func(d): return str(d.target))==["container_override","container_workshop","container_records"])
	assert(doors.all(func(d): return str(d.get("mark",""))!=""), "Every enterable container has a stenciled door symbol")
	# Leaving the records/override doors never starts a maintenance burst on the first frame.
	for door in doors:
		for entry in game.level2.places.seabed.enemies.filter(func(e): return e.kind=="maintenance"):
			assert(absf(float(door.x)-float(entry.x))-float(entry.range)>MaintenanceBot.START_RANGE, "Door clear of bot trigger range: "+str(door.target))
	# Progress to carry through every visit: a signal, a damaged bot, a downed drone, a lost heart, spent ammo, mid-cycle hazards.
	var board: Dictionary = game._place().things[0]
	game.player.position=Vector2(board.x,float(board.y)+22); game._interact(); resume()
	assert(game.signals==1)
	var hurt_bot = game.guards.filter(func(g): return g is MaintenanceBot)[0]
	var hurt_key: String = hurt_bot.guard_id
	game._damage_guard(hurt_bot,2)
	game._damage_drone(game.drones[0],game.DRONE_HP)
	assert(game.drones.size()==1)
	game.health=4; game.ammo=5; game.parts=7
	var vent_index: int = game.seabed_hazards.find(game.seabed_hazards.filter(func(h): return h.kind=="vent")[0])
	var crack_index: int = game.seabed_hazards.find(game.seabed_hazards.filter(func(h): return h.kind=="crack")[0])
	game.seabed_hazards[vent_index].clock=1.25
	game.seabed_hazards[crack_index].state="open"; game.seabed_hazards[crack_index].clock=0.5
	var expected_signals: int = 1
	for door in doors:
		# The door works from the ground in front of it, but not from the container's roof.
		game.player.position=Vector2(door.x,float(door.base)); game.player.velocity=Vector2.ZERO
		game._find_nearest()
		assert(not (game.nearest.has("thing") and game.nearest.thing.kind=="door"), "Container roof is not a doorway")
		game.player.position=Vector2(door.x,400)
		game._find_nearest()
		assert(game.nearest.has("thing") and str(game.nearest.thing.target)==str(door.target))
		var vent_clock: float = game.seabed_hazards[vent_index].clock
		game._interact()
		assert(game.state=="loading")
		await frames(2)
		var room: Dictionary = game._place()
		assert(game.place_id==str(door.target) and game.state=="playing" and room.indoors and game.level==2, "Entered "+str(door.target))
		assert(game.guards.is_empty() and game.drones.is_empty() and game.civilians.is_empty() and game.seabed_hazards.is_empty(), "Containers are quiet")
		assert(game.markers.size()==room.things.size() and game.player.is_on_floor())
		assert(game.signals==expected_signals and game.health==4 and game.ammo==5 and game.parts==7 and game.has_gun, "Entering keeps the run's state")
		assert(game.objective.text.contains(str(room.name).to_upper()))
		# Container evidence is read like any clue and counts toward Level 2's signals.
		for thing in room.things:
			if thing.kind!="clue": continue
			game.player.position=Vector2(thing.x,400); game._interact()
			expected_signals+=1
			assert(game.state=="reading" and game.modal_title.text==str(thing.title).to_upper() and game.signals==expected_signals)
			assert(str(thing.text).length()>60 and str(thing.text).length()<400, "Short evidence: "+str(thing.title))
			resume()
		if door.target=="container_records":
			# The low ceiling stops a jump.
			game.player.position=Vector2(300,400); game.player.velocity=Vector2(0,-900)
			var highest: float = 400.0
			for i in range(20):
				await physics_frame
				highest=minf(highest,game.player.position.y)
			assert(highest>=float(room.ceiling)+40, "Ceiling holds the player in")
		var exit_thing: Dictionary = room.things.filter(func(t): return t.kind=="exit")[0]
		game.player.position=Vector2(exit_thing.x,400); game._interact()
		await frames(2)
		# Back in front of the same container, with everything where it was.
		assert(game.place_id=="seabed" and game.state=="playing" and absf(game.player.position.x-float(door.x))<4)
		assert(game.signals==expected_signals and game.health==4 and game.ammo==5 and game.parts==7)
		assert(game.guards.size()==5 and game._maintenance_left()==3 and game.drones.size()==1 and game.civilians.size()==5 and game.seabed_hazards.size()==8)
		assert(game.guards.filter(func(g): return g.guard_id==hurt_key)[0].health==MaintenanceBot.MAX_HEALTH-2, "Damage to a bot persists")
		assert(absf(game.seabed_hazards[vent_index].clock-vent_clock)<0.1, "Vent cycle resumes where it was")
		assert(game.seabed_hazards[crack_index].state=="open", "Open crack is still open")
		assert(game.read_ids.has("seabed:0") and game.markers[0].read_already)
	assert(expected_signals==8)
	# ---- Crafting station in the maintenance workshop ----
	game.player.position=Vector2(doors[1].x,400); game._interact()
	await frames(2)
	assert(game.place_id=="container_workshop")
	var bench: Dictionary = game._place().things.filter(func(t): return t.kind=="workbench")[0]
	game.player.position=Vector2(bench.x,400); game._find_nearest(); game.note_timer=0.0; game._update_hud()
	assert(game.bottom_text.text.contains("Crafting station") and game.bottom_text.text.contains("AI Parts: 7"))
	var bench_marks: Array = game.markers.filter(func(m): return m.kind=="bench")
	assert(bench_marks.size()==1 and bench_marks[0].focused, "The bench has its own marker, and it shows the E key cap")
	assert(game.markers.filter(func(m): return m.focused).size()==1, "Only one thing is marked for E")
	game.parts=2
	game._interact()
	assert(game.state=="crafting" and game.menu_panel.visible and game.menu_title.text=="CRAFTING STATION")
	# One row per weapon line (its next tier), then the SMG Conversion (locked until Level 3), EMP charges, the Shock Vest and Close.
	assert(game.menu_body.text.contains("Salvaged AI Parts: 2") and game.menu_buttons.get_child_count()==6)
	assert(game.menu_buttons.get_child(0).text.contains("Reinforced Fists") and game.menu_buttons.get_child(0).text.contains("3 AI Parts"))
	assert(game.menu_buttons.get_child(1).text.contains("Pistol Power Module") and game.menu_buttons.get_child(1).text.contains("3 AI Parts"))
	assert(game.menu_buttons.get_child(2).text.contains("SMG Conversion") and game.menu_buttons.get_child(2).text.contains("unlocks in Level 3"))
	assert(game.menu_buttons.get_child(3).text.contains("EMP Charge") and game.menu_buttons.get_child(4).text.contains("Shock Vest") and game.menu_buttons.get_child(5).text=="Close")
	# The panel describes the focused row: cost, effect and status.
	assert(game.menu_body.text.contains("Punch damage: 1 → 2") and game.menu_body.text.contains("NEED 1 MORE"), "Cost, effect and status are shown")
	game.menu_buttons.get_child(1).focus_entered.emit()
	assert(game.menu_body.text.contains("Shot damage: 2 → 3") and game.menu_body.text.contains("NEED 1 MORE") and not game.menu_body.text.contains("Punch damage"), "Details follow the focused row")
	assert(game.signals==8, "The bench is not a clue")
	var clock_at_bench: float = game.elapsed
	await frames(3)
	assert(game.elapsed==clock_at_bench and game.state=="crafting", "Crafting pauses play")
	assert(game._fist_damage()==1 and game._pistol_damage()==2)
	# Not enough parts: nothing is spent and the panel says how many are needed.
	assert(not game._craft("fists"))
	assert(game.parts==2 and game.upgrades.is_empty() and game.menu_body.text.contains("needs 3 (you have 2)"))
	# Enough: exactly 3 are spent, ammo is untouched, and the button now reads INSTALLED.
	game.parts=7
	assert(game._craft("fists"))
	assert(game.parts==4 and game.ammo==5 and game.upgrades.has("fists") and game.state=="crafting")
	# The fists row moves on to Mk III, and its details list the Mk II already fitted.
	assert(game.menu_buttons.get_child(0).text.contains("Shock Knuckles") and game.menu_buttons.get_child(0).text.contains("5 AI Parts"))
	assert(game.menu_body.text.contains("REINFORCED FISTS INSTALLED") and game.menu_body.text.contains("REINFORCED FISTS   ·   INSTALLED"))
	assert(game.showcase.visible and game.showcase.title.contains("MK II"), "The upgrade plays its forge animation over the bench")
	assert(game._fist_damage()==2 and game._pistol_damage()==2, "Fist upgrade changes only fist damage")
	# Each upgrade is built once.
	assert(not game._craft("fists"))
	assert(game.parts==4 and game.upgrades.size()==1 and game.menu_body.text.contains("already installed"))
	# The pistol module through the menu button itself (Enter on the focused button presses it).
	game.menu_buttons.get_child(1).pressed.emit()
	await frames(2)
	assert(game.parts==1 and game.upgrades.has("pistol") and game.ammo==5 and game.state=="crafting")
	assert(game._pistol_damage()==3 and game._fist_damage()==2, "Pistol module changes only pistol damage")
	assert(not game._craft("pistol") and game.parts==1)
	# E closes the station.
	press(KEY_E)
	assert(game.state=="playing" and not game.menu_panel.visible)
	# HUD and pause menu mark upgraded weapons, and Q still switches normally without using ammo.
	game.weapon="fists"; game._update_hud()
	assert(game.hud.text.ends_with("FISTS+") and game.hud.text.contains("AI Parts 1"))
	game._switch_weapon()
	assert(game.weapon=="pistol" and game.player.armed and game.ammo==5 and game.hud.text.ends_with("PISTOL+ · 5"))
	game._switch_weapon()
	assert(game.weapon=="fists" and not game.player.armed and game.hud.text.ends_with("FISTS+"))
	game._show_pause()
	assert(game.menu_body.text.contains("AI Parts: 1") and game.menu_body.text.contains("Reinforced Fists, Pistol Power Module") and game.menu_body.text.contains("FISTS+"))
	game._resume()
	# Upgrades stay fitted out on the seabed and change real hits.
	var bench_exit: Dictionary = game._place().things.filter(func(t): return t.kind=="exit")[0]
	game.player.position=Vector2(bench_exit.x,400); game._interact()
	await frames(2)
	assert(game.place_id=="seabed" and game.upgrades.size()==2 and game.parts==1)
	var sentry = game.guards.filter(func(g): return g is SentryBot)[0]
	game.player.position=Vector2(sentry.position.x-30,sentry.position.y); game.facing=1.0; game.attack_cd=0.0; game.weapon="fists"
	game._punch()
	assert(sentry.health==SentryBot.MAX_HEALTH-2, "Reinforced punch deals 2")
	var target = game.guards.filter(func(g): return g is MaintenanceBot and g.guard_id!=hurt_key)[0]
	# (Shot from the east side: the lancer guarding the bot's west side would take a shot from there.)
	game.weapon="pistol"; game.shot_cd=0.0; game.facing=-1.0; game.invulnerable=99.0
	game.player.position=Vector2(target.position.x+110,400); game.player.velocity=Vector2.ZERO
	await frames(2)
	game.facing=-1.0
	game.player.position=Vector2(target.position.x+110,400)
	await frames(1)
	var ammo_before_shot: int = game.ammo
	game._shoot()
	assert(target.health==MaintenanceBot.MAX_HEALTH-3 and game.ammo==ammo_before_shot-1, "Powered shot deals 3 and uses one round")
	game.invulnerable=0.0
	# Restart wipes upgrades and returns the carried parts, even from inside a container.
	game.player.position=Vector2(doors[0].x,400); game._interact()
	await frames(2)
	assert(game.place_id=="container_override")
	game._restart_level()
	await frames(2)
	assert(game.place_id=="seabed" and game.state=="playing" and game.signals==0 and game.read_ids.is_empty())
	assert(game.parts==4 and game.upgrades.is_empty() and game._fist_damage()==1 and game._pistol_damage()==2 and game.ammo==7 and game.health==6)
	assert(game.hud.text.ends_with("FISTS") and game.guards.size()==5 and game.drones.size()==2 and game.civilians.size()==5)
	assert(game.guards.all(func(g): return g.health==(SentryBot.MAX_HEALTH if g is SentryBot else MaintenanceBot.MAX_HEALTH)))
	assert(game.seabed_hazards.filter(func(h): return h.kind=="crack").all(func(h): return h.state=="stable") and game.hazard_memory.is_empty(), "Hazards start fresh after a restart")
	# ---- Completion: the far side needs 6 signals AND every maintenance bot; nothing else is required ----
	var stars_before: int = game.best_stars
	var scrap_before: int = game.saved_scrap
	reach_far_side(0)
	game._interact()
	assert(game.state=="reading" and game.modal_title.text=="THE FAR SIDE" and not game.progress_written)
	assert(game.modal_body.text.contains("Still needed") and game.modal_body.text.contains("Gather more signals (0 / 6)") and game.modal_body.text.contains("(3 left)"), "Both requirements are explained")
	resume()
	# Signals alone are not enough.
	reach_far_side(6)
	game._interact()
	assert(game.state=="reading" and not game.progress_written and not game.modal_body.text.contains("Gather more signals") and game.modal_body.text.contains("(3 left)"), "Only the maintenance bots are still needed")
	resume()
	game._update_hud()
	assert(game.objective_text.text.contains("•  Reach the far side") and not game.objective_text.text.contains("(open)"))
	# Disabling the bots alone is not enough either.
	disable_bots()
	reach_far_side(5)
	game._interact()
	assert(game.state=="reading" and not game.progress_written and game.modal_body.text.contains("Gather more signals (5 / 6)") and not game.modal_body.text.contains("left)"), "Only the signals are still needed")
	resume()
	# Both met. The two security bots and both drones are still alive and do not matter.
	reach_far_side(6)
	assert(game._maintenance_left()==0 and game.guards.size()==2 and game.drones.size()==2 and game._level2_ready())
	game._update_hud()
	assert(game.objective_text.text.contains("→  Reach the far side   (open)"))
	game._interact()
	assert(game.state=="ending" and game.progress_written and game.modal_title.text=="THE OFFER" and game.modal_body.text.contains("ADEQUATE"), "OMNI's offer at the harbor screen comes first")
	var titles: Array = [game.modal_title.text]
	while game.modal_page<game.modal_pages.size()-1:
		press(KEY_ENTER); titles.append(game.modal_title.text)
	assert(titles.back()=="THE WATER KEEPS GOING" and game.state=="ending")
	assert(game.modal_body.text.contains("inland") and game.modal_body.text.contains("smoke") and game.modal_body.text.contains("Somebody chose where"), "The ending points inland toward Level 3")
	assert(titles.has("GUS CATCHES UP")==(titles.size()==3) and game.gus_gave_wheel, "Kai always leaves the coast with the handwheel")
	press(KEY_ENTER)
	assert(game.state=="won" and game.modal_title.text=="LEVEL 2 COMPLETE")
	assert(game.modal_body.text.contains("Signals gathered: 6 of 17") and game.modal_body.text.contains("Maintenance bots disabled: 3 / 3"))
	assert(game.modal_body.text.contains("Optional: industrial sentries 0 / 2   •   drones 0 / 2"), "Optional machines are reported, not required")
	assert(game.modal_body.text.contains("Time: ") and game.modal_body.text.contains("Hits taken: %d" % game.damage_taken))
	assert(game.modal_hint.text.contains("Enter: continue") and game.modal_hint.text.contains("R: replay Level 2"))
	game._interact()
	assert(game.state=="won", "Completing twice does nothing while results show")
	assert(game.best_stars==stars_before and game.saved_scrap==scrap_before, "Level 2 never touches saved stars or scrap")
	# Results: R replays Level 2 from scratch.
	press(KEY_R)
	await frames(2)
	assert(game.level==2 and game.state=="playing" and game.signals==0 and not game.progress_written and game._maintenance_left()==3)
	assert(game.guards.size()==5 and game.civilians.size()==5 and game.drones.size()==2 and game.has_gun and game.ammo==7 and game.parts==4)
	# Results: Enter shows the Level 3 card, and R there replays Level 2.
	complete_level2(); finish_ending()
	assert(game.state=="won")
	press(KEY_ENTER)
	assert(game.state=="level3_tease" and game.card.visible and game.level==2)
	assert(game.card_kicker.text=="LEVEL 3" and game.card_title.text=="THE BURNING FOREST" and game.card_sub.text.contains("inland"))
	assert(game.card_hint.text.contains("Enter: start Level 3") and game.card_hint.text.contains("Esc: main menu") and game.card_hint.text.contains("R: replay Level 2"))
	press(KEY_R)
	await frames(2)
	assert(game.level==2 and game.place_id=="seabed" and game.state=="playing" and game.signals==0 and game._maintenance_left()==3 and not game.card.visible)
	# Enter on the Level 3 card starts Level 3 (tests/level3_smoke.gd covers Level 3 itself).
	complete_level2(); finish_ending()
	press(KEY_ENTER)
	assert(game.state=="level3_tease")
	press(KEY_ENTER)
	await frames(2)
	assert(game.level==3 and game.state=="title_card" and game.place_id=="forest", "Enter on the Level 3 card starts Level 3")
	# Esc on the Level 3 card returns to the main menu.
	await enter_level2_from_menu()
	assert(game.level==2 and game.state=="playing")
	game._show_level3_tease()
	press(KEY_ESCAPE)
	await frames(2)
	assert(game.level==1 and game.state=="menu")
	# Restart Level from the pause menu stays in Level 2.
	await enter_level2_from_menu()
	game._show_pause()
	assert(game.state=="paused")
	game._restart_level()
	await frames(2)
	assert(game.level==2 and game.state=="playing" and game.place_id=="seabed")
	# Returning to the menu goes back to Level 1, which has no seabed hazards.
	game._go_to_menu()
	assert(game.level==1 and game.place_id=="street" and not game.has_gun and game._street_left()==4)
	assert(game.seabed_hazards.is_empty())
	# Level 1 gets none of Level 2's enemies back: only its own street drones and no maintenance bots.
	assert(game._maintenance_left()==0 and game.drones.size()==game.data.drones.size() and game.drones.all(func(d): return d.tag.begins_with("drone_")))
	assert(not game.guard_state.keys().any(func(k): return k.begins_with("seabed_")) and not game.drone_state.keys().any(func(k): return k.begins_with("seabed_")))
	# A Level 1 run without the pistol carries no pistol and no ammo.
	game.has_gun=false; game.ammo=0
	game._show_tease()
	game._on_level2_pressed()
	await frames(2)
	assert(game.level==2 and not game.has_gun and game.ammo==0 and game.parts==0)
	# Without the pistol, the Power Module is refused instead of wasting parts.
	game.parts=3
	assert(not game._craft("pistol") and game.parts==3 and game.upgrades.is_empty() and game.menu_body.text.contains("NO PISTOL CARRIED"))
	print("PASS: level 1 AI Part drops and reset, AI Parts carry into level 2, level 2 teaser start, title card, intro, seabed layout, loadout carry-over, fresh state, objective, endpoint requirements, 10 clues with separate 6-signal target, no completion, pipe vent warning/burst/avoidance, cracked floor warning/collapse/jump-away/settle, hazard pause, hazard reset on restart and death, maintenance bot warning/burst/block/jump-clear/vent window, bot and drone damage, objective count, enemy reset on restart, five survivors (unique, spread out, peaceful, no signals), sentry and maintenance bot health and part drops, three cargo containers (enter/exit, roof is not a door, ceiling, evidence signals, state kept across visits), crafting station (insufficient parts, cost, once only, no ammo used, menu button, fist-only and pistol-only damage, HUD/pause markers, Q switching, real upgraded hits), restart clears upgrades and restores carried parts, far-side requirements (6 signals and all maintenance bots), ending beat, results, Level 3 card (Enter starts Level 3, Esc to menu, R replay), restart stays in Level 2, return to level 1")
	TestSupport.restore(support_backup)
	quit()
