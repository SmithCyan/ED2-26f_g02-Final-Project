extends SceneTree
## Run: godot --headless --path . --script tests/gameplay_smoke.gd --quit-after 6000
## The gameplay upgrade: combo chain and finisher, power attack, parry, dodge roll and perfect dodge,
## Signal Surge, EMP charges, damage numbers and hit counter, Dad's workbench and weapon tiers,
## the upgrade showcase, gear finds and the Gear & Style screen, Scout (joining, following, never attacking,
## the last-stand hold, scrap fetching, digging, the Fetch order, petting), the squad machines (riot bot shield
## and guard breaks, scrap crawlers, lancer bolts and parry returns, crusher armor and slam), scrap drops,
## carry-over into Levels 2 and 3, the SMG Conversion (Level 3 only), the Hard Hat and Spring Boots, the Level 3 bench and
## Ranger Hollis's side quest.
## Backs up and restores the player's progress file, because the Gear screen saves style choices.
const TestSupport = preload("res://tests/test_support.gd")
var support_backup: Dictionary = {}
const MaintenanceBot = preload("res://scripts/maintenance_bot.gd")
const ForestryMachine = preload("res://scripts/forestry_machine.gd")
const Dog = preload("res://scripts/dog.gd")
const Fountain = preload("res://scripts/fountain.gd")
const SquadBot = preload("res://scripts/squad_bot.gd")
var game
var save_backup: String = ""
var had_save: bool = false
const SAVE_PATH: String = "user://dry_city_progress.json"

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
func finish_show():
	assert(game.showcase.visible)
	game.showcase.finish()
func until(cond: Callable, limit: int) -> bool:
	for i in range(limit):
		if cond.call(): return true
		await physics_frame
	return cond.call()
func squad(kind: String):
	for e in game.forest_enemies:
		if is_instance_valid(e) and e is SquadBot and e.kind==kind: return e
	return null
func step(count: int, dt: float = 0.02) -> void:
	for i in range(count): game._update_forest_enemies(dt)
func step_until(cond: Callable, limit: int = 400, dt: float = 0.02) -> bool:
	for i in range(limit):
		if cond.call(): return true
		game._update_forest_enemies(dt)
	return cond.call()
func fresh_guard(x: float, hp: int = 10):
	# A street security bot moved next to the player with extra health, so it survives a whole combo.
	var guard = game.guards[0]
	guard.position=Vector2(x,400); guard.velocity=Vector2.ZERO
	guard.health=hp; game.guard_state[guard.guard_id].hp=hp
	guard.set_meta("stun",0.0); guard.set_meta("knock",0.0)
	return guard

func check():
	had_save=FileAccess.file_exists(SAVE_PATH)
	if had_save: save_backup=FileAccess.get_file_as_string(SAVE_PATH)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	support_backup=TestSupport.prepare(game)
	# Start from default colors even if an earlier, aborted run left its choices in the save.
	game.style={"bandana":0,"coat":0,"scarf":0}
	game._start_game(); game._end_title_card(); resume()
	await frames(3)
	for id in ["whoosh","heavy","power","parry","perfect","roll","slam","surge","emp","smg","clang","upgrade_reveal","reveal","star","bark","whine","dig","pet","jump2","rank"]:
		assert(game.sfx.has_sound(id), "Missing synthesized sound: "+id)
	assert(game.controls_return=="menu" and game.CONTROLS_TEXT.contains("Punch") and game.CONTROLS_TEXT.contains("PARRY") and game.CONTROLS_TEXT.contains("Scout"))
	assert(game.hint.text.contains("Shift roll") and game.hint.text.contains("Tab gear"))
	# ---- Scout waits by the dry fountain on the Level 1 street ----
	assert(is_instance_valid(game.dog) and not game.dog.joined and game.dog.mode=="wait" and absf(game.dog.position.x-455)<2)
	assert(game.dog.collision_layer==0, "Shots and machines pass through Scout")
	game.player.position=Vector2(470,400); game.player.velocity=Vector2.ZERO
	game._find_nearest(); game.note_timer=0.0; game._update_hud()
	assert(game.nearest.has("dog") and game.dog.focused and game.bottom_text.text.contains("Kneel"))
	game._interact()
	assert(game.state=="dog_choice" and game.menu_buttons.get_child_count()==2 and game.menu_body.text.contains("SCOUT"))
	press(KEY_ESCAPE)
	assert(game.state=="playing" and not game.dog_joined and game.note.contains("come back"), "Declining is allowed")
	game._interact()
	assert(game.state=="dog_choice")
	game._dog_join()
	assert(game.dog_joined and game.dog.joined and game.state=="showcase" and game.showcase.title=="SCOUT JOINED YOU")
	assert(not game.note.contains("stray dog"), "The joining message replaces the stray-dog hint")
	assert(game.world.get_children().any(func(c): return c is Fountain), "The dry fountain stands on the street")
	press(KEY_ENTER)
	assert(game.state=="playing" and not game.showcase.visible and game.player.aura>0, "Closing the reveal returns to play with a glow")
	# ---- Combo chain: jab, cross, uppercut finisher; a miss resets ----
	var guard = fresh_guard(game.player.position.x+40)
	game.facing=1.0; game.player.facing=1.0
	game.attack_cd=0; game._punch()
	assert(guard.health==9 and game.combo_step==1 and game.player.pose=="jab" and game.hitstop>0 and game.combo_count==1)
	assert(game.world.get_children().any(func(c): return c is Label and c.text=="1"), "A damage number pops up")
	game._punch()
	assert(guard.health==8 and game.combo_step==2 and game.player.pose=="cross")
	game._punch()
	assert(guard.health==7 and game.combo_step==0 and game.player.pose=="upper")
	assert(float(guard.get_meta("stun"))>0.5 and float(guard.get_meta("knock"))>0, "The finisher staggers and knocks back")
	assert(game.combo_count==3 and game.best_combo==3 and game.surge>=18.0, "Hits fill the counter and Signal Surge")
	guard.position.x=game.player.position.x+300
	game._punch()
	assert(game.combo_step==0, "A miss resets the chain")
	# A stunned bot does not attack.
	guard.position.x=game.player.position.x+40; guard.set_meta("stun",1.0); guard.cooldown=0.0
	game._update_guards(0.1)
	assert(guard.windup==0.0, "Stunned bots skip their attack")
	guard.set_meta("stun",0.0)
	# ---- Power attack: double damage and a long stun ----
	game.weapon="fists"; game.combo_step=0
	var hp: int = guard.health
	guard.position.x=game.player.position.x+50
	game._power_attack()
	assert(guard.health==hp-2 and float(guard.get_meta("stun"))>=0.9 and game.player.pose=="power")
	guard.set_meta("stun",0.0)
	# ---- Parry: tapping K right before a hit ----
	game.invulnerable=0; game.health=6; game.stamina=100; game.blocking=true; game.parry_window=0.15
	game._hurt(guard.position.x,true,"test")
	assert(game.health==6 and game.stamina==100 and game.callout=="PARRY!" and float(guard.get_meta("stun"))>1.0, "A parry costs no guard and stuns the attacker")
	game.blocking=false
	# ---- Dodge roll: avoids attacks, perfect dodge at the start, but never the ground itself ----
	game.invulnerable=0; game.surge=0
	game._start_dodge(1.0)
	assert(game.dodge_time>0 and game.dodge_cd>game.dodge_time)
	game._hurt(game.player.position.x+20,false,"car")
	assert(game.health==6 and game.callout=="PERFECT DODGE!" and game.surge==25.0)
	game._hurt(game.player.position.x+20,false,"fire",0.0,false)
	assert(game.health==5, "Fire, steam and scans are not dodgeable")
	assert(game.combo_count==0, "Taking a hit ends the hit counter")
	game.dodge_time=0; game.invulnerable=0; game.health=6
	# ---- Signal Surge ----
	game.surge=50
	game._surge_release()
	assert(game.surge==50 and game.note.contains("50%"), "Surge needs a full meter")
	game.surge=100
	guard.position.x=game.player.position.x+120; guard.set_meta("stun",0.0)
	hp=guard.health
	game._surge_release()
	assert(game.surge==0 and guard.health==hp-3 and float(guard.get_meta("stun"))>=2.0 and game.callout=="SIGNAL SURGE!")
	guard.set_meta("stun",0.0)
	# ---- EMP charge: thrown in an arc, blasts on landing or contact ----
	game.emps=0
	game._throw_emp()
	assert(game.projectiles.is_empty() and game.note.contains("No EMP"))
	game.emps=1; game.gadget_cd=0
	guard=fresh_guard(game.player.position.x+70)
	hp=guard.health
	game._throw_emp()
	assert(game.emps==0 and game.projectiles.size()==1)
	for i in range(120):
		if game.projectiles.is_empty(): break
		game._update_projectiles(1.0/60.0)
	assert(game.projectiles.is_empty() and guard.health==hp-2 and float(guard.get_meta("stun"))>=2.0, "EMP damages and freezes")
	guard.set_meta("stun",0.0)
	# ---- Scout never attacks: a machine right beside you is left to you ----
	game.invulnerable=99.0; game.health=6
	guard=fresh_guard(game.player.position.x+60)
	hp=guard.health
	await frames(150)
	assert(guard.health==hp and game.hold_target==null and game.dog.mode in ["follow","recover"], "Scout never bites a machine while you're fine")
	# ---- The last stand: down to 2 hearts, Scout rushes the nearest machine and holds it (no damage) ----
	guard=fresh_guard(game.player.position.x+60)
	guard.cooldown=99.0; guard.windup=0.0; game.dog.recover=0.0
	hp=guard.health
	game.health=game.DOG_RESCUE_HEALTH; game.dog_rescue_cd=0.0
	assert(await until(func(): return game.dog.mode=="hold", 240), "Scout rushes in and grabs the machine")
	assert(game.hold_target==guard and game.callout=="SCOUT HOLDS IT!" and game.note.contains("pinned"))
	assert(float(guard.get_meta("stun"))>2.0 and absf(game.dog_hold-game.DOG_HOLD_TIME)<0.2 and game.DOG_HOLD_TIME==3.0, "The hold freezes it for 3 s")
	await frames(30)
	assert(guard.health==hp and guard.windup==0.0, "Scout's hold does no damage, and a held machine can't attack")
	assert(await until(func(): return game.hold_target==null, 400), "The hold ends")
	assert(guard.health==hp and is_instance_valid(guard) and game.dog_rescue_cd>10.0, "Scout lets go without hurting it; the rescue goes on cooldown")
	await frames(60)
	assert(game.hold_target==null and game.dog.mode!="hold", "No second rescue while it cools down")
	# Dog gear: the Spiked Collar makes the hold longer, the Hi-Vis vest brings the rescue back sooner.
	game.dog_gear["collar"]=true; game.dog_gear["hivis"]=true
	assert(game._dog_hold_time()==4.5)
	game.hold_target=guard; game.dog_hold=1.0
	game._dog_release()
	assert(absf(game.dog_rescue_cd-game.DOG_RESCUE_COOLDOWN*0.65)<0.01 and game.hold_target==null)
	game.dog_gear.clear(); game.dog_rescue_cd=0.0; game.health=6
	# Ordering Scout while there's no scrap about.
	game._dog_command()
	assert(game.fetch_order==null and game.note.contains("No scrap nearby"))
	# ---- Scrap: wrecked machines drop a scrap pile (+1 AI Part) that Scout fetches ----
	var parts_before: int = game.parts
	game._damage_guard(guard,99)
	var scrap = game.supplies.filter(func(p): return p.kind=="parts" and p.item=="scrap")
	assert(scrap.size()==1 and scrap[0].label_text=="SCRAP +1" and game.parts==parts_before+1, "A wrecked security bot: +1 AI Part, and a scrap pile")
	assert(await until(func(): return not game.supplies.has(scrap[0]), 300), "Scout fetches the scrap")
	assert(game.parts==parts_before+2 and game.note.contains("Scout fetched it") and game.note.contains("Scrap from a wrecked machine"))
	# The Fetch order (C) sends Scout after scrap well beyond the usual range.
	game._drop_scrap(game.player.position+Vector2(700,0))
	scrap=game.supplies.filter(func(p): return p.item=="scrap")
	assert(scrap.size()==1 and game._dog_fetch_target()==null, "Too far for Scout to notice on its own")
	game._dog_command()
	assert(game.fetch_order==scrap[0] and game.note.contains("fetch"))
	assert(await until(func(): return not game.supplies.has(scrap[0]), 400), "Scout fetches on command")
	assert(game.parts==parts_before+3)
	# ---- Squad machines: the scrap-crawler pack (no scrap left in a crawler) ----
	var crawlers: Array = game.forest_enemies.filter(func(e): return e is SquadBot and e.kind=="crawler")
	assert(crawlers.size()==5 and game.forest_enemies.filter(func(e): return e is SquadBot).size()==7, "Level 1: two crawler packs, a riot bot and a lancer on the street")
	assert(crawlers.all(func(c): return c.max_health==2 and c.health==2), "Level 1 squads have 70% health")
	# Placement: no melee squad machine can strike someone stepping out of a door (lancers, ranged, may still shoot).
	var strike: Dictionary = {"riot":62.0,"crawler":170.0,"crusher":125.0}
	for lvl in [1,2,3]:
		var places: Dictionary = {1:game.data.places,2:game.level2.places,3:game.level3.places}[lvl]
		for entry in game.SQUADS[lvl]:
			if entry.kind=="lancer": continue
			var low: float = float(entry.x)-float(entry.range)-float(entry.leash)
			var high: float = float(entry.x)+float(entry.range)+float(entry.leash)
			for door in places[str(entry.place)].things.filter(func(t): return t.kind=="door"):
				var seen: bool = float(door.x)>low-80.0 and float(door.x)<high+80.0
				var reach: bool = float(door.x)>low-float(strike[entry.kind]) and float(door.x)<high+float(strike[entry.kind])
				assert(not (seen and reach), "Level %d %s at %d can strike the door at %d" % [lvl,entry.kind,int(entry.x),int(door.x)])
	var crawler = crawlers[0]
	game.invulnerable=0.0; game.health=6; game.blocking=false
	game.player.position=Vector2(crawler.position.x-120,400); game.player.velocity=Vector2.ZERO; game.facing=1.0
	crawler.attack_cd=0.0; game.note_timer=0.0
	assert(step_until(func(): return crawler.mode=="windup"), "A crawler crouches before it leaps")
	assert(game.note.contains("SCRAP CRAWLERS") or game.tips_shown.has("squad_crawler"))
	assert(step_until(func(): return game.health<6 or crawler.mode=="recover"), "...then leaps")
	assert(game.health==5 and game.note.contains("Scrap crawler"), "A crawler's leap costs a heart")
	parts_before=game.parts
	var supplies_before: int = game.supplies.size()
	for c in crawlers: game._damage_forest_enemy(c,99)
	assert(game.parts==parts_before and game.supplies.size()==supplies_before and crawlers.all(func(c): return not game.forest_enemies.has(c)), "Crawlers leave no parts or scrap")
	assert(game.squad_state.values().filter(func(e): return e.kind=="crawler").all(func(e): return int(e.hp)==0), "Wrecks are remembered")
	game.health=6; game.invulnerable=0.0
	# ---- Riot bot: the shield blocks from the front, guard breakers knock it aside, the back is open ----
	var riot = squad("riot")
	assert(riot!=null and riot.max_health==7)
	riot.position.x=1600.0; riot.home_x=1600.0; riot.facing=-1.0; riot.mode="patrol"; riot.attack_cd=9.0
	game.player.position=Vector2(riot.position.x-40,400); game.facing=1.0; game.combo_step=0; game.combo_window=0.0
	game.attack_cd=0; game.note_timer=0.0; game._punch()
	assert(riot.health==7 and game.tips_shown.has("riot_block"), "A jab rings off the shield")
	game._power_attack()
	assert(riot.mode=="open" and riot.health==5 and game.callout=="GUARD BROKEN!", "A power attack breaks its guard")
	riot.set_meta("stun",0.0)
	game.combo_step=0; game.combo_window=0.0; game._punch()
	assert(riot.health==4, "With the shield down, every hit lands")
	riot.mode="patrol"; riot.facing=-1.0
	game.combo_step=0; game.combo_window=0.0; game._punch()
	assert(riot.health==4, "Shield back up")
	game.player.position=Vector2(riot.position.x+40,400); game.facing=-1.0
	game.combo_step=0; game.combo_window=0.0; game._punch()
	assert(riot.health==3, "Hits from behind always land")
	# It turns slowly, then bashes (blockable).
	riot.set_meta("stun",0.0); riot.attack_cd=0.0
	game.invulnerable=0.0; game.blocking=true; game.stamina=100.0; game.facing=-1.0
	assert(step_until(func(): return riot.mode=="attack" or riot.mode=="recover", 300), "The riot bot turns and bashes")
	step(5)
	assert(game.health==6 and game.stamina==75.0, "Blocking stops the shield bash")
	game.blocking=false
	parts_before=game.parts
	game._damage_forest_enemy(riot,99)
	assert(game.forest_enemies.has(riot), "Facing you again, the shield stops even a huge hit")
	riot.break_guard()
	game._damage_forest_enemy(riot,99)
	assert(game.parts==parts_before+1 and game.supplies.any(func(p): return p.item=="scrap"), "Riot bot: +1 AI Part and a scrap pile")
	# ---- Lancer: slow bolts, and a parry sends one straight back ----
	var lancer = squad("lancer")
	assert(lancer!=null and lancer.max_health==4)
	# (The street security bot near the lancer would take the returned bolt first, so it's cleared away.)
	for g in game.guards.duplicate():
		if absf(g.position.x-lancer.position.x)<600.0: game._damage_guard(g,99)
	lancer.health=lancer.max_health
	game.player.position=Vector2(lancer.position.x-200,400); game.facing=1.0; game.invulnerable=0.0; game.health=6
	lancer.attack_cd=0.0
	assert(step_until(func(): return not lancer.bolts.is_empty(), 300), "The lancer fires a bolt")
	assert(step_until(func(): return game.health<6, 300) and game.note.contains("Lancer bolt"), "A bolt costs a heart")
	game.invulnerable=0.0; game.health=6
	lancer.attack_cd=0.0; lancer.position.x=game.player.position.x+220; lancer.mode="patrol"
	assert(step_until(func(): return not lancer.bolts.is_empty(), 300))
	var returned: bool = false
	for i in range(300):
		game.parry_window=0.15; game.facing=1.0
		game._update_forest_enemies(0.02)
		if lancer.bolts.any(func(b): return b.reflected): returned=true; break
	assert(returned and game.callout=="PARRY! RETURNED!" and game.health==6, "Tapping K as a bolt arrives sends it back")
	game.parry_window=0.0
	assert(step_until(func(): return not game.forest_enemies.has(lancer) or lancer.health<lancer.max_health, 200), "The returned bolt hits the lancer")
	assert(not game.forest_enemies.has(lancer), "A returned bolt hits hard (4)")
	# ---- Crusher (Level 2 on): armored until its unblockable slam misses ----
	game.squad_state["test_crusher"]={"place":"street","kind":"crusher","x":game.player.position.x+90,"range":20,"leash":200,"hp":18}
	var crusher = game._spawn_squad("test_crusher")
	await frames(2)
	assert(crusher.max_health==13 and crusher.health==18)
	game.player.position=Vector2(crusher.position.x-40,400); game.facing=1.0; game.combo_step=0; game.combo_window=0.0
	game.note_timer=0.0; game._power_attack()
	assert(crusher.health==17 and game.tips_shown.has("crusher_armor"), "Armor halves a power attack's 2")
	crusher.set_meta("stun",0.0); crusher.attack_cd=0.0; crusher.mode="patrol"
	game.invulnerable=0.0; game.health=6; game.blocking=true; game.stamina=100.0
	assert(step_until(func(): return crusher.mode=="windup", 300))
	assert(step_until(func(): return crusher.mode!="windup", 300))
	assert(game.health==4 and game.stamina==100.0 and game.note.contains("Crusher slam"), "The slam can't be blocked and costs 2 hearts")
	game.blocking=false
	assert(crusher.mode=="attack" or crusher.mode=="stuck")
	step_until(func(): return crusher.mode=="stuck", 50)
	assert(crusher.exposed())
	game.combo_step=0; game.combo_window=0.0; game._punch()
	assert(crusher.health==16, "The open core takes full damage")
	# Jumping clears the slam.
	crusher.mode="patrol"; crusher.attack_cd=0.0; crusher.set_meta("stun",0.0)
	game.invulnerable=0.0; game.health=6
	assert(step_until(func(): return crusher.mode=="windup", 300))
	game.player.position.y=330.0
	assert(step_until(func(): return crusher.mode!="windup", 300))
	step(3)
	assert(game.health==6, "Jumping clears the shockwave")
	game.player.position.y=400.0
	parts_before=game.parts
	game._damage_forest_enemy(crusher,99)
	assert(game.parts==parts_before+2, "Crusher: +2 AI Parts")
	game.invulnerable=0.0; game.health=6
	# ---- Scout digs up a buried cache near the player ----
	game.invulnerable=99.0
	game.player.position=Vector2(1110,400); game.player.velocity=Vector2.ZERO
	parts_before=game.parts
	assert(await until(func(): return game.digs_done.has("dig_l1_a"), 600), "Scout finds and digs the cache")
	var cache = game.supplies.filter(func(p): return p.tag=="dig_l1_a")
	assert(cache.size()==1 and cache[0].kind=="parts")
	assert(await until(func(): return not is_instance_valid(cache[0]) or not game.supplies.has(cache[0]), 300), "Scout fetches the salvage")
	assert(game.parts>=parts_before+3)
	# Petting is just affection now: no healing.
	game.health=4
	game.dog.position=game.player.position; game._find_nearest()
	assert(game.nearest.has("dog") and game._prompt_text().contains("Pet Scout"))
	game._interact()
	assert(game.health==4 and game.dog.heart>0 and game.note.contains("wags"), "Petting doesn't heal")
	game.health=6; game.invulnerable=0.0
	# ---- No wrench in the house any more; Dad's workbench ----
	game.player.position=Vector2(210,400); game._interact()
	await frames(3)
	assert(game.place_id=="home" and is_instance_valid(game.dog) and game.dog.joined, "Scout follows you indoors")
	assert(game.supplies.filter(func(p): return p.kind=="weapon").is_empty(), "No weapon pickup in the house")
	assert(game._owned_weapons()==["fists"] and not game.WEAPON_ORDER.has("wrench"))
	game._select_weapon(1)
	assert(game.weapon=="fists" and game.note.contains("don't have the pistol"))
	game.parts=3
	var bench: Dictionary = game._place().things.filter(func(t): return t.kind=="workbench")[0]
	game.player.position=Vector2(bench.x,400); game._find_nearest(); game.note_timer=0; game._update_hud()
	assert(game.bottom_text.text.contains("Dad's workbench") and game.bottom_text.text.contains("AI Parts: 3"))
	game._interact()
	assert(game.state=="crafting")
	# Level 1 bench without the pistol: fists, EMP, Shock Vest, Close (no SMG row until you carry the pistol).
	assert(game.menu_buttons.get_child_count()==4 and game.menu_buttons.get_child(0).text.contains("Reinforced Fists"))
	assert(not game._craft("smg") and game.parts==3 and game.menu_body.text.contains("NO PISTOL CARRIED"))
	assert(game._craft("fists") and game.parts==0 and game._fist_damage()==2 and game.showcase.visible and game.showcase.title=="FISTS  —  MK II" and game.showcase.tier==2)
	assert(not game.menu_panel.visible, "The forge animation gets the whole screen")
	finish_show()
	assert(game.state=="crafting" and game.menu_panel.visible and game.menu_buttons.get_child(0).has_focus(), "The bench menu comes back afterwards")
	assert(game.menu_buttons.get_child(0).text.contains("Shock Knuckles"), "The fists row moves on to Mk III")
	assert(not game._craft("fists_mk3") and game.menu_body.text.contains("needs 5"))
	game.parts=2
	assert(game._craft("emp") and game.emps==1 and game.parts==0)
	game.parts=5
	assert(game._craft("fists_mk3") and game.showcase.visible and not game.menu_panel.visible)
	press(KEY_E)
	assert(game.state=="playing" and not game.showcase.visible and not game.menu_panel.visible and game.player.aura>0, "Leaving the bench during the reveal does not reopen the menu")
	game._update_hud()
	assert(game.hud.text.ends_with("FISTS++"))
	# Shock Knuckles: 3 damage and a jolt that freezes the machine for a moment.
	game._change_place("street",300)
	await frames(2)
	guard=game.guards[0]
	guard.position=Vector2(game.player.position.x+40,400); guard.health=10; game.guard_state[guard.guard_id].hp=10
	game.facing=1.0; game.combo_step=0; game.combo_window=0.0
	game._punch()
	assert(guard.health==7 and float(guard.get_meta("stun"))>0.0, "Shock Knuckles: 3 damage and a stun")
	# ---- Gear: Signal Goggles in the data center ----
	game._change_place("facility",120)
	await frames(2)
	var goggles = game.supplies.filter(func(p): return p.kind=="gear")
	assert(goggles.size()==1 and goggles[0].item=="goggles")
	game.player.position=goggles[0].position+Vector2(0,17); game._collect_supplies()
	assert(game.gear_on.head=="goggles" and game.player.hat=="goggles" and game.state=="showcase")
	finish_show()
	assert(game.goggles_target()!=null, "Goggles point at an unread clue")
	# ---- Gear & Style screen ----
	press(KEY_TAB)
	assert(game.state=="loadout" and game.menu_title.text=="GEAR & STYLE" and is_instance_valid(game.loadout_preview))
	assert(game.menu_buttons.get_child_count()==7, "Head, body, feet, jacket, scarf, Scout's bandana, close")
	assert(game.menu_buttons.get_child(0).text.contains("Signal Goggles"))
	game._cycle_loadout("head",1)
	assert(game.gear_on.head=="cap" and game.player.hat=="cap")
	game._cycle_loadout("coat",1)
	assert(game.style.coat==1 and game.player.coat_color==Color("3f7f7a") and game.loadout_preview.coat_color==Color("3f7f7a"))
	game._cycle_loadout("scarf",1)
	assert(game.player.scarf.a>0)
	game._cycle_loadout("bandana",1)
	assert(game.dog.bandana==Color("3a6ea5"))
	press(KEY_ESCAPE)
	assert(game.state=="playing" and not is_instance_valid(game.loadout_preview))
	var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	assert(int(saved.style.coat)==1, "Style is saved")
	# ---- Carry-over into Level 2 ----
	game.has_gun=true; game.ammo=6; game.parts=4
	game._show_tease()
	game._on_level2_pressed()
	await frames(2)
	game._end_title_card(); resume()
	await frames(2)
	assert(game.level==2 and game.upgrades.has("fists_mk3") and game.dog_joined and game.emps==1)
	assert(game.gear_owned.has("goggles") and game.style.coat==1 and game.health==6 and game.weapon=="fists")
	assert(is_instance_valid(game.dog) and game.dog.joined and game.loot_state.is_empty(), "Scout comes along; Level 2 loot starts empty")
	# Workshop: Hard Hat, and the SMG Conversion is listed but locked until Level 3.
	var doors: Array = game._place().things.filter(func(t): return t.kind=="door")
	game.player.position=Vector2(doors[1].x,400); game._interact()
	await frames(2)
	assert(game.place_id=="container_workshop")
	var hat = game.supplies.filter(func(p): return p.kind=="gear" and p.item=="hardhat")
	assert(hat.size()==1)
	game.health=6
	game.player.position=hat[0].position+Vector2(0,17); game._collect_supplies()
	finish_show()
	assert(game._max_health()==7 and game.health==7)
	game._update_hud()
	assert(game.hud.text.contains("Health 7/7"))
	game.parts=8
	var smg_row: Array = game._craft_rows().filter(func(r): return r[0]=="smg")
	assert(smg_row.size()==1 and smg_row[0][1].contains("unlocks in Level 3") and smg_row[0][2].contains("UNLOCKS AT THE RANGER FIELD BENCH"))
	assert(not game._craft("smg") and game.parts==8 and not game.upgrades.has("smg") and game.craft_message.contains("Level 3 field bench"), "No SMG before Level 3")
	press(KEY_E)
	assert(game.state=="playing")
	game._select_weapon(1)
	assert(game.weapon=="pistol" and game.player.held=="pistol" and game.hud.text.contains("PISTOL") and not game.WEAPON_ORDER.has("rivet"))
	# Restart Level 2 restores the carried loadout and brings the Level 2 finds back.
	game._restart_level()
	await frames(2)
	assert(not game.gear_owned.has("hardhat") and game.upgrades.has("fists_mk3") and game.dog_joined and game.extras.has("hardhat") and not game.extras.hardhat.taken)
	assert(game.forest_enemies.filter(func(e): return e is SquadBot).size()==10 and squad("crusher").max_health==18, "Level 2: ten squad machines, full health")
	# ---- Level 3: carry, bench, Hollis's side quest ----
	game.gear_owned["spring"]=true; game.gear_on["feet"]="spring"
	game._on_level3_pressed()
	await frames(2)
	game._end_title_card(); resume()
	await frames(4)
	assert(game.level==3 and game.has_gun and game._wearing("spring") and game.air_jumps==1, "Spring Boots give one air jump")
	var forest_bench: Array = game._place().things.filter(func(t): return t.kind=="workbench")
	assert(forest_bench.size()==1 and game.markers.size()==game._place().things.size())
	# ---- SMG Conversion at the ranger field bench ----
	game.player.position=Vector2(forest_bench[0].x,400); game._find_nearest(); game.note_timer=0; game._update_hud()
	assert(game.bottom_text.text.contains("NEW: SMG Conversion"))
	game.parts=6; game.ammo=40
	game._interact()
	assert(game.state=="crafting")
	assert(game._craft("smg") and game.parts==0 and game.upgrades.has("smg") and game.showcase.kicker=="PISTOL  →  SMG" and game.showcase.icon=="smg")
	finish_show()
	assert(not game._craft("smg") and game.craft_message.contains("already installed"))
	press(KEY_E)
	game._find_nearest(); game._update_hud()
	assert(not game.bottom_text.text.contains("NEW: SMG"))
	game._select_weapon(0); game._select_weapon(1)
	assert(game.weapon=="pistol" and game.player.held=="smg" and game.note.contains("SMG equipped") and game.hud.text.contains("SMG"))
	assert(game._smg_damage()==maxi(1,game._pistol_damage()-1))
	# Holding L fires a stream of rounds, one per SMG_RATE, each using ammo.
	game.player.position=Vector2(forest_bench[0].x,400); game.facing=1.0
	for e in game.forest_enemies.duplicate():
		if is_instance_valid(e) and absf(e.position.x-game.player.position.x)<900: game.forest_enemies.erase(e); e.queue_free()
	game.shot_cd=0
	Input.action_press("city_shoot")
	await frames(31)
	Input.action_release("city_shoot")
	var fired: int = 40-game.ammo
	assert(fired>=3 and fired<=6, "Holding L for half a second fires several rounds (fired %d)" % fired)
	await frames(10)
	assert(game.ammo==40-fired, "Releasing L stops the stream")
	# Each round does SMG damage; Piercing Rounds still pass through.
	var target = game.forest_enemies.filter(func(e): return is_instance_valid(e) and not (e is SquadBot))[0]
	target.position=Vector2(game.player.position.x+120,game.player.position.y); target.health=20; game._stun(target,2.0)
	await frames(2)
	var before: int = target.health
	game.shot_cd=0; game._fire_smg()
	assert(target.health<before, "An SMG round hits the machine in front")
	# Ammo boxes give half as much again with the drum magazine.
	game.ammo=0
	game.loot_state["smg_test"]={"place":game.place_id,"x":game.player.position.x,"y":game.player.position.y-12,"kind":"ammo","amount":3,"taken":false}
	game._spawn_supply("smg_test")
	game._collect_supplies()
	assert(game.ammo==5, "Drum magazine: 3 ammo becomes 5")
	game.shot_cd=0; game.ammo=0; game.note_timer=0
	Input.action_press("city_shoot"); await frames(2); Input.action_release("city_shoot")
	assert(game.note.contains("Out of ammo"))
	var hollis = game.civilians[0]
	game.player.position=Vector2(hollis.position.x-10,hollis.position.y); game._find_nearest(); game._interact()
	assert(game.state=="reading" and game.hollis_quest=="active" and game.modal_body.text.contains("SIDE QUEST"))
	press(KEY_ENTER)
	var machines: Array = game.forest_enemies.duplicate()
	for i in range(3): game._damage_forest_enemy(machines[i],99)
	game.parts=0
	game._find_nearest(); game._interact()
	assert(game.hollis_quest=="done" and game.modal_body.text.contains("SIDE QUEST COMPLETE") and game.parts==2)
	press(KEY_ENTER)
	assert(game.state=="showcase" and game.showcase.title=="RANGER HAT")
	finish_show()
	assert(game.gear_on.head=="ranger")
	# The Ranger Hat keeps burning brush from hurting.
	var zone = game.fire_zones[0]
	game.invulnerable=0; game.health=6
	game.player.position=Vector2(zone.position.x,400)
	game._update_fires(0.02)
	assert(game.health==6, "Ranger Hat: fire on the ground can't hurt you")
	# Stunned forest machines skip their AI.
	var saw = game.forest_enemies.filter(func(e): return e is ForestryMachine)
	if not saw.is_empty():
		var clock_before: float = saw[0].clock
		game._stun(saw[0],1.0)
		game._update_forest_enemies(0.1)
		assert(saw[0].clock==clock_before and float(saw[0].get_meta("stun"))<1.0)
	# Results report the best combo.
	game._go_to_menu()
	assert(game.level==1 and not game.dog_joined and game.upgrades.is_empty() and game.emps==0 and game.gear_on.head=="cap", "A new game starts with nothing")
	if had_save:
		var file=FileAccess.open(SAVE_PATH,FileAccess.WRITE); file.store_string(save_backup); file.close()
	else:
		DirAccess.remove_absolute(SAVE_PATH)
	print("PASS: Scout (wait, decline, join, never attacks, last-stand hold with no damage and a cooldown, collar and vest, scrap fetch, Fetch order, dig, petting without healing, follows indoors), squad machines (crawler pack leap and no scrap, riot shield/guard break/back/bash block, lancer bolt and parry return, crusher armor/unblockable 2-heart slam/jump/open core, parts), scrap drops, combo chain and finisher, stun, power attack, parry, dodge and perfect dodge, Signal Surge, EMP, damage numbers, hit counter, no wrench, Dad's workbench and fist tiers, Shock Knuckles, upgrade showcase, gear finds, Gear & Style screen and saved style, carry-over to Levels 2 and 3, Hard Hat, SMG locked before Level 3, SMG Conversion (bench prompt, showcase, hold-to-fire stream, damage, drum magazine, out of ammo), restart restores loadout, Spring Boots, Level 3 bench, Hollis side quest and Ranger Hat")
	TestSupport.restore(support_backup)
	quit()
