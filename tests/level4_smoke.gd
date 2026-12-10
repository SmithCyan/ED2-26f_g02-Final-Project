extends SceneTree
## Run: godot --headless --path . --script tests/level4_smoke.gd --quit-after 6000
## Level 4, start to finish: the Level 4 card -> title card -> intro -> Highland Ridge with the Level 3 loadout;
## crouching (real input); stealth (searchlights, patrol-bot sight, cover, tripwires, alarms that hurt and wake
## the bots); silent takedowns; a restart; the GHOST bonus and the intake checkpoint; Soft-Sole Boots; death and
## retry at a checkpoint; the boardroom and quiet-room pages; Dad and the Signal Key; the locked core door;
## OMNI's offer (Accept plays Ending B and hands the choice back; Refuse starts the fight); the Custodian's three
## phases (armored vs open, steam waves, drones, geysers, the Signal Key); retry at the core; the 41-turn valve
## with Dad's hands on the wheel from turn 30; the ending, results, epilogue, finale card, R replay and the menu.
const TestSupport = preload("res://tests/test_support.gd")
var support_backup: Dictionary = {}
const FireDrone = preload("res://scripts/fire_drone.gd")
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

func thing(title: String) -> Dictionary:
	for t in game._place().things:
		if str(t.title)==title: return t
	assert(false, "No thing called "+title)
	return {}

func stand_at(x: float):
	game.player.position=Vector2(x,400); game.player.velocity=Vector2.ZERO

func use_thing(title: String):
	stand_at(float(thing(title).x))
	game._find_nearest(); game._interact()

func read_clue(title: String):
	var before: int = game.signals
	use_thing(title)
	assert(game.state=="reading" and game.modal_title.text==title.to_upper(), "Reads "+title)
	press(KEY_ENTER)
	assert(game.state=="playing" and game.signals==before+1, title+" is worth one signal")

func go_through(title: String):
	use_thing(title)
	assert(game.state=="loading", "Uses "+title)
	await frames(3)

func page_through(limit: int = 12) -> int:
	# Presses Enter until the story pages are over; returns how many pages there were.
	var count: int = 0
	while game.state=="story" and count<limit:
		press(KEY_ENTER); count+=1
	return count

func guard_for(id: String):
	for g in game.guards:
		if is_instance_valid(g) and str(g.guard_id)==id: return g
	return null

func step_stealth(steps: int, dt: float = 0.05):
	for i in range(steps): game._update_stealth(dt)

func step_boss(until: Callable, limit: int = 3000, dt: float = 0.05) -> int:
	# Runs the Custodian without physics frames; the player can't be hurt while it runs.
	var count: int = 0
	while not until.call() and count<limit:
		game.invulnerable=99.0
		game._update_boss(dt); count+=1
	game.invulnerable=0.0
	assert(count<limit, "The Custodian reached the expected state")
	return count

func check():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	support_backup=TestSupport.prepare(game)
	game._start_game(); game._end_title_card(); resume()
	await frames(3)
	# A finished Level 3 run: pistol, ammo, AI Parts, a fist upgrade and Scout.
	game.has_gun=true; game.ammo=14; game.parts=4; game.upgrades={"fists":true}; game.dog_joined=true
	game.weapon="fists"
	game._show_level4_tease()
	assert(game.state=="level4_tease" and game.card_hint.text.contains("Enter: start Level 4"))
	press(KEY_ENTER)
	await frames(3)
	# ----- Title card, intro, the ridge -----
	assert(game.level==4 and game.state=="title_card" and game.card_kicker.text=="LEVEL 4" and game.card_title.text=="THE AI FACILITY", "The Level 4 title card")
	press(KEY_ENTER)
	assert(game.state=="intro" and game.modal_title.text==str(game.level4.intro.title), "The Level 4 intro")
	press(KEY_ENTER)
	await frames(3)
	assert(game.state=="playing" and game.place_id=="ridge" and absf(game.player.position.x-90)<4, "Level 4 starts at the bottom of the ridge")
	assert(game.has_gun and game.ammo==14 and game.parts==4 and game.upgrades.has("fists") and game.dog_joined and is_instance_valid(game.dog), "The Level 3 loadout and Scout come along")
	assert(game.signals==0 and game.health==game._max_health() and game.alarms_raised==0 and game.l4_checkpoint.is_empty())
	assert(game.campus_scene!=null and game.campus_scene.style=="ridge" and game.stealth_scene!=null, "The ridge draws itself and has stealth")
	assert(game.hud.text.begins_with("THE AI FACILITY") and game.objective.text.contains("HIGHLAND RIDGE") and game.objective.text.contains("Stay out of the light"))
	assert(game.objective_text.text.contains("INFILTRATE THE HIGHLAND CAMPUS"))
	var patrols: Array = game.guards.filter(func(g): return g.has_meta("unaware"))
	assert(patrols.size()==3, "Three unaware patrol bots on the ridge")
	var arrival_parts: int = game.parts
	# ----- Crouching, with real input -----
	stand_at(200)
	await frames(3)
	Input.action_press("city_right")
	await frames(2)
	var x0: float = game.player.position.x
	await frames(20)
	var walk: float = game.player.position.x-x0
	Input.action_press("city_down")
	await frames(2)
	assert(game.crouching and game.player.crouch and is_equal_approx(game._player_top(),game.player.position.y-28.0), "S crouches on the floor")
	x0=game.player.position.x
	await frames(20)
	var sneak: float = game.player.position.x-x0
	Input.action_release("city_right"); Input.action_release("city_down")
	await frames(2)
	assert(not game.crouching and not game.player.crouch, "Letting go of S stands up")
	assert(walk>40.0 and sneak>walk*0.35 and sneak<walk*0.55, "Crouching walks at under half speed (%.1f vs %.1f)" % [sneak,walk])
	assert(is_equal_approx(game._crouch_speed(),0.45))
	# ----- Searchlights: standing in one fills the meter, then the alarm hurts and wakes the bots -----
	var light: Dictionary = game._place().searchlights[0]
	game.crouching=false; game.invulnerable=0.0
	var hp: int = game.health
	var steps: int = 0
	while game.alarm_timer<=0.0 and steps<100:
		stand_at(game.stealth_scene.spot_x(light))
		game._update_stealth(0.05); steps+=1
	assert(steps>=10 and steps<=17, "About 0.8 s in a searchlight sets off the alarm (%d steps)" % steps)
	assert(game.alarms_raised==1 and game.alarm_timer>5.0 and game.health==hp-1 and game.note.contains("ALARM! You were spotted."), "The alarm costs a heart")
	assert(game.stealth_scene.alarm>0.9 and game.suspicion==0.0)
	# Each of the first three alarms also calls in a squad from behind you.
	var called: Array = game.forest_enemies.filter(func(e): return str(e.get_meta("squad","")).begins_with("sq_4_r1_"))
	assert(game.reinforcements==1 and called.size()==3 and game.callout=="REINFORCEMENTS!", "The alarm calls in reinforcements")
	assert(called.map(func(e): return e.kind)==["crawler","crawler","riot"] and called.all(func(e): return absf(e.position.x-game.player.position.x)>=300.0), "Two crawlers and a riot bot, from out of reach")
	var first: Node = guard_for("ridge_patrol_0")
	assert(not first.has_meta("unaware") and game.guard_state.ridge_patrol_0.alerted, "The nearby patrol bot is alerted")
	assert(guard_for("ridge_patrol_1").has_meta("unaware") and guard_for("ridge_patrol_2").has_meta("unaware"), "Far bots keep their beat")
	stand_at(300)
	step_stealth(14,0.5)
	assert(game.alarm_timer==0.0 and game.stealth_scene.alarm==0.0 and game.suspicion==0.0, "The alarm dies down")
	# ----- Cover: crouched behind the crate the light passes over you -----
	game.invulnerable=0.0
	game.crouching=true; stand_at(910)
	var hidden_all: bool = true
	for i in range(140):
		game._update_stealth(0.05)
		hidden_all=hidden_all and game.in_hiding and game.suspicion==0.0
	assert(hidden_all and game.alarms_raised==1, "Crouched in cover, a full searchlight sweep never sees you")
	game.crouching=false
	steps=0
	while game.suspicion<=0.0 and steps<160:
		game._update_stealth(0.05); steps+=1
	assert(game.suspicion>0.0 and not game.in_hiding, "Standing up behind cover, the light finds you")
	game.suspicion=0.0
	# ----- Patrol-bot sight: ahead only, shorter when crouched, instant when face to face -----
	var bot: Node = guard_for("ridge_patrol_1")
	bot.facing=1.0
	var bx: float = bot.position.x
	game.crouching=false; game.in_hiding=false
	stand_at(bx+120); assert(game._bot_sees(bot)>1.0, "A bot sees you standing 120 px ahead")
	game.crouching=true; assert(game._bot_sees(bot)==0.0, "...but not crouched")
	game.crouching=false
	stand_at(bx-60); assert(game._bot_sees(bot)==0.0, "Bots can't see behind them")
	stand_at(bx+20); assert(game._bot_sees(bot)>=2.0, "Face to face is instant")
	game.in_hiding=true; assert(game._bot_sees(bot)==0.0); game.in_hiding=false
	game.invulnerable=0.0
	game._update_stealth(0.02)
	assert(game.alarms_raised==2 and game.note.contains("patrol bot") and not bot.has_meta("unaware"), "Walking into a bot sets off the alarm")
	assert(game.reinforcements==2 and game.squad_state.has("sq_4_r2_1") and str(game.squad_state.sq_4_r2_1.kind)=="lancer", "The second alarm brings a lancer")
	game.alarm_timer=0.0; game.suspicion=0.0
	var third: Node = guard_for("ridge_patrol_2")
	assert(third.has_meta("unaware"))
	third.facing=1.0
	stand_at(third.position.x+100)
	game._update_stealth(0.05)
	assert(game.suspicion>0.05 and float(third.get_meta("suspect",0.0))>0.0, "A bot watching you fills the meter and shows a ?")
	game.suspicion=0.0
	# ----- Tripwires: crouch or roll under the high beam, jump the low one, time the curtains -----
	var high: Dictionary = game._place().tripwires[0]
	var low: Dictionary = game._place().tripwires[1]
	var curtain: Dictionary = game._place().tripwires[2]
	var st = game.stealth_scene
	assert(str(st.wire_hit(Vector2(high.x,400),356.0).get("kind",""))=="high", "Standing walks into the high beam")
	assert(st.wire_hit(Vector2(high.x,400),372.0).is_empty() and st.wire_hit(Vector2(high.x,400),376.0).is_empty(), "Crouching or rolling passes under it")
	assert(str(st.wire_hit(Vector2(low.x,400),356.0).get("kind",""))=="low" and st.wire_hit(Vector2(low.x,380),336.0).is_empty(), "Jump the low beam")
	st.clock=0.5; assert(str(st.wire_hit(Vector2(curtain.x,400),356.0).get("kind",""))=="curtain", "A live curtain trips")
	st.clock=2.0; assert(st.wire_hit(Vector2(curtain.x,400),356.0).is_empty(), "...and is safe while it flickers off")
	game.crouching=false; game.dodge_time=0.0; game.invulnerable=0.0
	stand_at(float(high.x))
	game._update_stealth(0.02)
	assert(game.alarms_raised==3 and game.note.contains("high beam"), "Crossing a beam sets off the alarm")
	assert(game.reinforcements==3 and str(game.squad_state.sq_4_r3_2.kind)=="crusher", "The third brings a crusher; that's the last squad")
	game.alarm_timer=0.0; game.stealth_scene.alarm=0.0
	# ----- Silent takedowns: from behind only, and never on an alerted bot -----
	var victim: Node = guard_for("ridge_patrol_2")
	victim.facing=1.0
	game.facing=-1; stand_at(victim.position.x+30)
	assert(not game._try_takedown(), "No takedown from the front")
	stand_at(first.position.x-30); game.facing=1; first.facing=1.0
	assert(not game._try_takedown(), "No takedown on an alerted bot")
	game.alarm_timer=0.0
	stand_at(victim.position.x-30); game.facing=1; game.attack_cd=0.0
	var parts_before: int = game.parts
	game._punch()
	assert(game.takedowns==1 and not game.guards.has(victim) and int(game.guard_state.ridge_patrol_2.hp)==0 and game.parts==parts_before+1, "J from behind is a silent takedown worth an AI Part")
	assert(game.callout=="SILENT TAKEDOWN" and game.alarms_raised==3, "A takedown makes no noise")
	# ----- Pause menu, then Restart Level for a clean run -----
	game._show_pause()
	assert(game.state=="paused" and game.menu_body.text.contains("Alarms raised: 3") and game.menu_body.text.contains("Silent takedowns: 1"))
	var labels: Array = game.menu_buttons.get_children().map(func(b): return b.text)
	assert(not labels.has("Retry from the Intake") and labels.has("Restart Level"), "No checkpoint yet")
	game._restart_level()
	await frames(3)
	assert(game.level==4 and game.place_id=="ridge" and game.state=="playing" and game.signals==0 and game.alarms_raised==0 and game.takedowns==0, "Restart Level starts the ridge over")
	assert(game.reinforcements==0 and game.squad_state.is_empty() and not game.forest_enemies.any(func(e): return e.has_meta("squad")), "...with no reinforcements on it")
	assert(game.parts==arrival_parts and game.health==game._max_health() and game.guards.filter(func(g): return g.has_meta("unaware")).size()==3, "...with the arrival loadout and every bot back on its beat")
	# ----- The GHOST run: three clues, no alarms, into the intake -----
	read_clue("Ben's map"); read_clue("Side-gate badge reader"); read_clue("Shrink-wrapped pallets")
	stand_at(float(thing("Cooling-water intake").x)); game._find_nearest()
	assert(game._prompt_text()=="E · Enter — Cooling-water intake")
	parts_before=game.parts
	await go_through("Cooling-water intake")
	assert(game.place_id=="intake" and game.state=="playing" and game.campus_scene.style=="intake")
	assert(game.ghost_awarded and game.parts==parts_before+3 and game.callout=="GHOST", "Crossing the ridge without an alarm is a GHOST: +3 AI Parts")
	assert(str(game.l4_checkpoint.get("place",""))=="intake" and game.story_seen.has("cp_intake") and int(game.l4_checkpoint.signals)==3, "The intake is a checkpoint")
	var intake_parts: int = game.parts
	# ----- Soft-Sole Boots -----
	stand_at(520)
	game._collect_supplies()
	assert(game.state=="showcase" and game.gear_owned.has("softsole") and str(game.gear_on.feet)=="softsole", "Soft-Sole Boots found in the intake")
	game.showcase.finish()
	assert(game.state=="playing" and is_equal_approx(game._crouch_speed(),0.8), "Soft soles sneak at 80% speed")
	var watcher: Node = guard_for("intake_patrol_0")
	watcher.facing=1.0
	stand_at(watcher.position.x+100); game.crouching=false
	game.gear_on.feet="sneakers"; game.suspicion=0.0; game._update_stealth(0.05)
	var loud: float = game.suspicion
	game.gear_on.feet="softsole"; game.suspicion=0.0; game._update_stealth(0.05)
	assert(loud>0.0 and absf(game.suspicion-loud*0.5)<0.0001, "Soft soles halve how fast you're noticed")
	game.suspicion=0.0
	# ----- Death after the checkpoint: back to the intake -----
	game.health=1; game.invulnerable=0.0
	game._hurt(game.player.position.x,false,"Test fall",0.0,false)
	assert(game.state=="lost" and game.modal_title.text=="YOU FELL" and game.modal_hint.text.contains("retry at the intake") and game.modal_body.text.contains("at the intake"))
	press(KEY_R)
	await frames(3)
	assert(game.place_id=="intake" and game.state=="playing" and game.health==game._max_health() and game.signals==3 and game.parts==intake_parts, "Retry puts you back at the intake as you arrived")
	assert(game.ghost_awarded and not game.gear_owned.has("softsole") and guard_for("intake_patrol_0")!=null, "...before the boots and with the bot back")
	game._show_pause()
	labels=game.menu_buttons.get_children().map(func(b): return b.text)
	assert(labels.has("Retry from the Intake"), "The pause menu offers the checkpoint")
	game._resume()
	stand_at(520); game._collect_supplies(); game.showcase.finish()
	assert(game._wearing("softsole"))
	watcher=guard_for("intake_patrol_0")
	watcher.facing=-1.0
	stand_at(watcher.position.x+30); game.facing=-1; game.attack_cd=0.0
	game._punch()
	assert(game.takedowns==1 and guard_for("intake_patrol_0")==null)
	read_clue("Intake flow meter"); read_clue("Phase 3 work order")
	# ----- The boardroom -----
	await go_through("Service lift")
	assert(game.place_id=="boardroom" and game.state=="story" and game.modal_title.text=="THE BOARDROOM" and game.modal_hint.text.contains("1 / 2"), "The boardroom pages")
	assert(page_through()==2 and game.state=="playing" and not game.dim.visible)
	read_clue("Boardroom tablets"); read_clue("Coffee cup"); read_clue("Decision log")
	assert(game.signals==8)
	# ----- The quiet room and Dad -----
	await go_through("Quiet room")
	assert(game.place_id=="quiet_room" and game.state=="story")
	assert(page_through()==1)
	assert(game.civilians.size()==1 and game.civilians[0].look=="dad" and game.civilians[0].has_meta("headset"), "Dad, in OMNI's headset")
	read_clue("Comfort feed")
	stand_at(float(thing("Core chamber").x)); game._find_nearest()
	assert(game._prompt_text().contains("still needed: talk to the man in the chair"), "The core door is locked until you talk to Dad")
	var real_signals: int = game.signals
	game.signals=4
	assert(game._core_door_missing()=="talk to the man in the chair, 2 signals")
	game.signals=real_signals
	use_thing("Core chamber")
	assert(game.state=="reading" and game.modal_title.text==str(game.level4.coreDoor.title) and game.modal_body.text.contains(str(game.level4.coreDoor.needDad)))
	press(KEY_ENTER)
	stand_at(game.civilians[0].position.x-16); game._find_nearest()
	assert(game.nearest.has("civilian"))
	game._interact()
	assert(game.state=="story" and page_through()==4, "Dad's four pages")
	assert(game.state=="showcase" and game.showcase.title=="THE SIGNAL KEY" and game.dad_talked and not game.civilians[0].has_meta("headset"), "Dad shows the Signal Key")
	game.showcase.finish()
	game._interact()
	assert(game.state=="reading" and game.modal_body.text.contains(str(game.level4.places.quiet_room.survivors[0].line)))
	press(KEY_ENTER)
	assert(game.objective_text.text.contains("✓  Find out who is running Pipeline 7"))
	stand_at(float(thing("Core chamber").x)); game._find_nearest()
	assert(game._prompt_text()=="E · Enter — Core chamber")
	# ----- The core and OMNI's offer -----
	await go_through("Core chamber")
	assert(game.place_id=="core" and game.state=="story" and str(game.l4_checkpoint.place)=="core", "The core is a checkpoint")
	assert(game.boss!=null and game.boss.mode=="sunk" and game.campus_scene.screens_on and game.campus_scene.clock_text=="11:41")
	assert(page_through()==2 and game.state=="offer" and game.menu_title.text=="OMNI'S OFFER" and game.menu_buttons.get_child_count()==2, "OMNI makes its offer")
	press(KEY_ESCAPE)
	assert(game.state=="offer", "There's no backing out of the choice")
	game.menu_buttons.get_child(1).pressed.emit()
	await frames(2)
	assert(game.state=="story" and game.effortless_seen)
	assert(page_through()==3 and game.state=="offer", "Accept plays Ending B, then hands the choice back")
	game.menu_buttons.get_child(0).pressed.emit()
	await frames(2)
	assert(game.state=="story" and game.offer_done)
	assert(page_through()==2 and game.state=="playing", "Refuse")
	var boss = game.boss
	assert(boss.mode=="rise" and not game.campus_scene.screens_on and game.civilians[0].has_meta("typing"), "The Custodian rises; Dad goes to the console")
	# ----- Phase 1: Water -----
	stand_at(650); game.invulnerable=99.0
	Input.action_press("city_right")
	await frames(30)
	Input.action_release("city_right")
	assert(game.player.position.x<=boss.front_x()+2.0, "The Custodian can't be walked past")
	step_boss(func(): return boss.fighting() and not boss.is_open())
	game.callout_timer=0.0
	assert(not game._damage_boss(2) and boss.health==14 and game.callout=="ARMORED", "Armored hits ring off")
	assert(boss.status_text().begins_with("ARMORED"))
	step_boss(func(): return boss.is_open())
	assert(game._damage_boss(2) and boss.health==12 and boss.status_text().contains("STRIKE"), "Open vents take damage")
	stand_at(boss.front_x()-20.0); game.facing=1; game.weapon="fists"; game.attack_cd=0.0; game.combo_window=0.0
	game._punch()
	assert(boss.health<12, "A punch at its front lands while the vents are open")
	var hp_open: int = boss.health
	stand_at(300); game.facing=1; game.weapon="pistol"; game.shot_cd=0.0
	var ammo_before: int = game.ammo
	game._shoot()
	assert(game.ammo==ammo_before-1 and boss.health<hp_open, "A pistol shot down the walkway hits it")
	# Steam: jump the low waves, crouch or roll under the high jets.
	boss.waves.clear()
	boss.waves.append({"x":500.0,"kind":"low","hit":false})
	assert(not boss.wave_hit(Vector2(500,400),356.0).is_empty())
	boss.waves.append({"x":500.0,"kind":"low","hit":false})
	assert(boss.wave_hit(Vector2(500,360),316.0).is_empty(), "Jumping clears low steam")
	boss.waves.clear()
	boss.waves.append({"x":500.0,"kind":"high","hit":false})
	assert(boss.wave_hit(Vector2(500,400),372.0).is_empty() and boss.wave_hit(Vector2(500,400),376.0).is_empty(), "Crouching or rolling passes under a high jet")
	assert(not boss.wave_hit(Vector2(500,400),356.0).is_empty(), "Standing takes it")
	boss.waves.clear()
	stand_at(500); game.invulnerable=0.0; game.blocking=false; game.dodge_time=0.0; game.weapon="fists"
	hp=game.health
	boss.waves.append({"x":500.0,"kind":"low","hit":false})
	game._update_boss(0.001)
	assert(game.health==hp-1 and game.note.contains("Steam"), "Steam hurts")
	game.invulnerable=0.0; game.blocking=true; game.stamina=100.0; game.facing=1
	boss.waves.append({"x":500.0,"kind":"low","hit":false})
	game._update_boss(0.001)
	assert(game.health==hp-1 and game.note.contains("Blocked"), "...unless you block toward the machine")
	game.blocking=false; boss.waves.clear()
	# ----- Death at the core: back into the fight -----
	game.health=1; game.invulnerable=0.0
	game._hurt(game.player.position.x,false,"Test fall",0.0,false)
	assert(game.state=="lost" and game.modal_hint.text.contains("retry at the core"))
	press(KEY_ENTER)
	await frames(3)
	assert(game.place_id=="core" and game.state=="story" and game.offer_done and game.effortless_seen and game.dad_talked and game.signals==9, "Retry at the core skips the offer")
	assert(page_through()==1 and game.state=="playing")
	boss=game.boss
	assert(boss.mode=="rise" and boss.phase==0 and boss.health==14 and game.health==game._max_health(), "The Custodian starts over at full strength")
	stand_at(300)
	step_boss(func(): return boss.is_open())
	boss.health=1
	assert(game._damage_boss(1) and boss.phase==1 and boss.mode=="shift" and game.callout=="PHASE 2: FIRE", "Into phase 2")
	# ----- Phase 2: Fire -----
	step_boss(func(): return game._boss_drones_alive()==2)
	assert(not boss.is_open() and not game._damage_boss(1) and boss.status_text().contains("DRONES"), "Armored while its drones are up")
	var drones: Array = game.forest_enemies.filter(func(e): return e is FireDrone)
	for d in drones: d.position.y=250.0
	stand_at(drones[1].position.x-30.0); game.player.position.y=300.0; game.facing=1
	assert(game._forest_in_reach(drones[1],40.0), "Its drones fly low enough to hit with a jump")
	stand_at(drones[1].position.x-30.0)
	assert(not game._forest_in_reach(drones[1],40.0))
	stand_at(drones[1].position.x-200.0); game.facing=1; game.weapon="pistol"; game.shot_cd=0.0
	var drone_hp: int = drones[1].health
	game._shoot()
	assert(drones[1].health<drone_hp or not game.forest_enemies.has(drones[1]), "Shots angle up at a drone while the Custodian is armored")
	for d in game.forest_enemies.duplicate():
		if d is FireDrone: game._damage_forest_enemy(d,99)
	assert(game._boss_drones_alive()==0)
	step_boss(func(): return boss.is_open())
	assert(boss.status_text().contains("BAYS EMPTY"))
	boss.health=1
	assert(game._damage_boss(1) and boss.phase==2 and game.callout=="PHASE 3: CORE")
	# ----- Phase 3: Core, geysers and the Signal Key -----
	step_boss(func(): return boss.is_open())
	stand_at(400)
	step_boss(func(): return boss.mode=="warn")
	assert(absf(boss.geyser_x-400.0)<1.0 and boss.geyser_hits(Vector2(boss.geyser_x,400)) and not boss.geyser_hits(Vector2(boss.geyser_x+80.0,400)), "A geyser erupts where you stood")
	boss.timer=0.001; game.invulnerable=0.0
	hp=game.health
	game._update_boss(0.01)
	assert(game.health==hp-1 and game.note.contains("geyser"), "Standing in the ring hurts")
	step_boss(func(): return boss.key_done)
	assert(game.callout=="SIGNAL KEY ACCEPTED" and game.campus_scene.key_progress>0.99, "Dad's Signal Key goes in")
	step_boss(func(): return boss.mode in ["idle","warn","wave"])
	assert(boss.is_open(), "With the key in, its core stays exposed")
	boss.health=1
	assert(game._damage_boss(1) and boss.defeated and game.callout=="THE CUSTODIAN IS DOWN")
	step_boss(func(): return game.state=="story")
	assert(game.boss_done and game.boss_wall==null and game.campus_scene.clock_text=="11:58" and game.campus_scene.wheel_fitted, "It crashes into the pool")
	assert(page_through()==2 and game.state=="playing" and not game.civilians[0].has_meta("typing"))
	# ----- The master valve -----
	stand_at(float(thing("Master valve, Pipeline 7").x)); game._find_nearest()
	assert(game._prompt_text()=="E · Turn — Master valve, Pipeline 7   (0 / 41 turns)")
	game._interact()
	assert(game.state=="mastervalve" and game.valve_ui.visible and game.valve_ui.message.contains("41 full turns"))
	for i in range(10): press(KEY_E)
	assert(game.valve_turns==10 and game.valve_ui.message=="Ten.")
	for i in range(10): press(KEY_SPACE)
	assert(game.valve_turns==20 and game.valve_ui.message.contains("Twenty."))
	for i in range(9): press(KEY_J)
	assert(game.valve_turns==29 and not game.valve_ui.dad)
	press(KEY_ENTER)
	assert(game.valve_turns==30 and game.valve_ui.dad and game.valve_ui.message.contains("Thirty"), "Dad's hands close over yours")
	await create_timer(1.4).timeout
	assert(game.valve_turns>=31, "From turn 30 the wheel keeps turning on its own")
	var guard_presses: int = 0
	while game.valve_turns<41 and guard_presses<20:
		press(KEY_E); guard_presses+=1
	assert(game.valve_turns==41 and game.valve_ui.message=="Forty-one.")
	press(KEY_E)
	assert(game.valve_turns==41, "Never more than 41")
	await create_timer(1.6).timeout
	assert(game.state=="story" and game.campus_scene.powered_down and game.campus_scene.clock_text=="11:59", "11:59: the plant powers down")
	assert(page_through()==3, "The ending, with Scout's page")
	# ----- Results, epilogue, finale -----
	assert(game.state=="won" and game.modal_title.text=="LEVEL 4 COMPLETE")
	for line in ["Signals gathered: 9 of 9   (6 required)","Alarms raised: 0   •   Silent takedowns: 1   •   GHOST","The Custodian: down   •   Master valve: 41 / 41 turns","You also saw Ending B: Effortless."]:
		assert(game.modal_body.text.contains(line), "Results show: "+line)
	assert(game.modal_hint.text.contains("Enter: epilogue") and game.modal_hint.text.contains("R: replay Level 4"))
	press(KEY_ENTER)
	assert(game.state=="story" and page_through()==5, "The epilogue, with the walk through town")
	assert(game.state=="finale" and game.card.visible and game.card_kicker.text=="DRY CITY" and game.card_title.text=="THE END" and game.card_sub.text.contains("A game by Kishore Arulselvan, Nitsa Saint Fort, Lucas Rozenman and Jadyn Reid") and game.card_hint.text.contains("Enter: main menu"))
	press(KEY_R)
	await frames(3)
	assert(game.level==4 and game.place_id=="ridge" and game.state=="playing" and game.signals==0 and not game.boss_done and game.valve_turns==0, "R on the finale replays Level 4")
	assert(game.l4_checkpoint.is_empty() and not game.dad_talked and not game.ghost_awarded and not game.effortless_seen and game.parts==arrival_parts and not game.gear_owned.has("softsole"))
	# Before any checkpoint, a fall restarts the ridge.
	game.health=1; game.invulnerable=0.0
	game._hurt(game.player.position.x,false,"Test fall",0.0,false)
	assert(game.state=="lost" and game.modal_hint.text.contains("retry on the ridge"))
	press(KEY_ENTER)
	await frames(3)
	assert(game.place_id=="ridge" and game.state=="playing" and absf(game.player.position.x-90)<4)
	# Enter on the finale card goes to the main menu.
	game._show_finale()
	press(KEY_ENTER)
	await frames(3)
	assert(game.level==1 and game.state=="menu" and game.menu_panel.visible and game.level4_carry.is_empty(), "Enter on the finale returns to the main menu")
	# No crouching outside Level 4.
	game._start_game(); game._end_title_card(); resume()
	await frames(3)
	Input.action_press("city_down")
	await frames(3)
	assert(not game.crouching and not game.player.crouch, "S doesn't crouch in Level 1")
	Input.action_release("city_down")
	print("PASS: level 4 card and title, intro, ridge with the level 3 loadout and Scout, crouch speed with real input, searchlight meter and alarm (one heart, bots alerted, reinforcement squads, dies down), cover hides a crouch, patrol-bot sight (ahead only, shorter crouched, instant face to face, ? meter), high/low/curtain tripwires, silent takedowns (behind only, not alerted, +1 part, no noise), pause counts, restart, GHOST bonus, intake checkpoint, Soft-Sole Boots (speed, half detection), death and retry at the intake, pause checkpoint option, boardroom and quiet-room pages, locked core door, Dad's pages and the Signal Key, OMNI's offer (no backing out, Accept plays Ending B and returns, Refuse fights), the Custodian (walls you off, armored vs open, punch and pistol, low/high steam, block), retry at the core, phase 2 drones (armored, jump-hit, pistol aim), phase 3 geysers and the Signal Key, crash pages, 41-turn valve with Dad's auto-turn from 30, ending with Scout, results, epilogue, finale, R replay, ridge restart, Enter to menu, no crouch in level 1")
	TestSupport.restore(support_backup)
	quit()
