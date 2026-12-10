extends SceneTree
## Run: godot --headless --path . --script tests/smoke.gd --quit-after 1200
## Tests save/reload against a temporary backup of the player's progress file.
const TestSupport = preload("res://tests/test_support.gd")
var support_backup: Dictionary = {}
var game
var save_backup: String = ""
var had_save: bool = false
func _initialize():
	call_deferred("check")
func frames(count: int):
	for i in range(count): await physics_frame
func resume():
	game.state="playing"; game.modal.visible=false
func check():
	var save_path: String = "user://dry_city_progress.json"
	had_save=FileAccess.file_exists(save_path)
	if had_save: save_backup=FileAccess.get_file_as_string(save_path)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	support_backup=TestSupport.prepare(game)
	# Main menu -> level title card -> existing intro panel -> play.
	assert(game.state=="menu" and game.menu_panel.visible and game.menu_buttons.get_child_count()==5 and game.menu_title.text=="AI POINT OF NO RETURN" and game.get_window().title=="AI Point of No Return" and game.menu_body.text.contains("A game by Kishore Arulselvan, Nitsa Saint Fort,\nLucas Rozenman and Jadyn Reid"))
	assert(game.menu_buttons.get_child(1).text=="Achievements" and game.menu_buttons.get_child(2).text=="Leaderboards")
	game._start_game()
	assert(game.state=="title_card" and game.card_title.text=="EMPTY CITY" and not game.menu_panel.visible)
	game._end_title_card()
	assert(game.state=="intro" and game.modal.visible and not game.card.visible)
	# The intro is three pages: Kai's home, the Mayor, then how to play. Enter moves on; the last Enter starts play.
	var enter_key: InputEventKey = InputEventKey.new()
	enter_key.physical_keycode=KEY_ENTER; enter_key.pressed=true
	assert(game.modal_title.text=="HOME" and game.modal_body.text.contains("Theo") and game.modal_hint.text.contains("1 / 3"))
	game._unhandled_key_input(enter_key)
	assert(game.state=="intro" and game.modal_title.text=="THE MAYOR" and game.modal_body.text.contains("Phase 3"))
	game._unhandled_key_input(enter_key)
	assert(game.state=="intro" and game.modal_title.text=="DRY CITY" and game.modal_hint.text.contains("Enter: begin") and game.modal_hint.text.contains("3 / 3"))
	game._unhandled_key_input(enter_key)
	assert(game.state=="playing" and not game.modal.visible and game.modal_pages.is_empty(), "The last intro page starts play")
	for id in ["punch","hit","block","hurt","shot","bot_charge","drone_alarm","drone_destroy","hunter_lock","hunter_disabled","ammo","health","clue","door","switch"]:
		assert(game.sfx.has_sound(id), "Missing synthesized sound: "+id)
	resume()
	await frames(5)
	assert(game.player.is_on_floor())
	assert(not game.has_gun and game.ammo==0)
	assert(game.guards.size()==4 and game.civilians.size()==8)
	assert(game.objective_panel.visible and game.objective_text.text.contains("0 / 14"), "Objectives show at the start of play")
	# Before the pistol is unlocked, Q cannot leave fists.
	game._switch_weapon()
	assert(game.weapon=="fists" and not game.player.armed and game.hud.text.ends_with("FISTS"))
	# Pause menu: four options, controls returns to pause, resume continues the same run.
	game._show_pause()
	assert(game.state=="paused" and game.menu_buttons.get_child_count()==4 and not game.objective_panel.visible)
	game._show_controls("paused")
	assert(game.state=="controls" and game.modal_body.text.contains("Punch"))
	game._close_controls()
	assert(game.state=="paused")
	game._resume()
	assert(game.state=="playing" and not game.menu_panel.visible and game.guards.size()==4)
	# Re-reading the paper never duplicates its three signals.
	game.player.position=Vector2(120,400)
	for i in range(4):
		game._interact(); resume()
	assert(game.signals==3)
	# Exact supplied story data appears through the actual interaction.
	game.player.position=Vector2(280,400)
	game._interact()
	assert(game.state=="reading" and game.modal_body.text.contains("Theo"))
	var clock_before=game.elapsed
	await frames(4)
	assert(game.elapsed==clock_before, "Reading pauses danger and timer")
	resume()
	# Civilian remains alive when punched and is not in the ray mask.
	var civilian=game.civilians[0]
	game.player.position=civilian.position-Vector2(30,0)
	game.facing=1
	game._punch()
	await frames(3)
	assert(is_instance_valid(civilian) and civilian.collision_layer==0)
	# Talking to a resident reuses the reading panel, has a unique line, and never awards a signal.
	var signals_before=game.signals
	var seen={}
	for i in range(game.civilians.size()):
		game.player.position=game.civilians[i].position
		game._interact()
		assert(game.state=="reading" and game.signals==signals_before)
		assert(game.modal_title.text==str(game.story.civilians[i].title).to_upper())
		seen[game.modal_body.text]=true
		resume()
	assert(seen.size()==8, "Every resident has a different line")
	# Nonlethal regression: wait between hits so queued deletion actually runs.
	var guard=game.guards[0]
	game.player.position=guard.position-Vector2(40,0)
	game._punch()
	await frames(3)
	assert(is_instance_valid(guard) and guard.health==game.GUARD_HP-1 and game.GUARD_HP==5, "Security bots take 5 hits")
	game._punch()
	await frames(3)
	assert(is_instance_valid(guard) and guard.health==game.GUARD_HP-2)
	game._damage_guard(guard,game.GUARD_HP-3)
	assert(is_instance_valid(guard) and guard.health==1)
	game._punch()
	await frames(3)
	assert(not is_instance_valid(guard))
	assert(game._street_left()==3)
	# AI Parts: a disabled security bot yields one, shown on the HUD; they never replace ammo drops.
	assert(game.parts==1 and game.note.contains("+1 AI PART"), "Security bot gives 1 AI Part")
	game._update_hud()
	assert(game.hud.text.contains("AI Parts 1") and game.hud.text.ends_with("FISTS"))
	game.invulnerable=0; game.blocking=true; game.stamina=100
	var hp=game.health
	game._hurt(game.player.position.x+10,true,"test")
	assert(game.health==hp and game.stamina==75)
	game.invulnerable=0
	game._hurt(game.player.position.x-10,true,"test")
	assert(game.health==hp-1)
	assert(game.screen_flash.modulate.a>0 and game.shake==0, "Hurt flashes the screen; a bot punch does not shake it")
	# Enter and exit via E, retaining signals and dead-guard state.
	game.player.position=Vector2(210,400)
	game._interact()
	await frames(3)
	assert(game.place_id=="home" and game.guards.size()==0)
	game.player.position=Vector2(200,400)
	game._interact(); resume()
	assert(game.signals==5)
	game.player.position=Vector2(400,400)
	game._interact(); resume()
	assert(game.signals==6)
	game.player.position=Vector2(80,400)
	game._interact()
	await frames(3)
	assert(game.place_id=="street" and game._street_left()==3)
	# Data center locker requires six signals and gives a gun once.
	game.player.position=Vector2(1892,400)
	game._interact()
	await frames(3)
	assert(game.place_id=="facility")
	game.player.position=Vector2(745,400)
	game.signals=5
	game._interact()
	assert(not game.has_gun)
	resume(); game.signals=6
	game._interact()
	assert(game.has_gun and game.ammo==6)
	resume()
	# One active weapon: the pistol is equipped on pickup, Q toggles, and the inactive one does nothing.
	assert(game.weapon=="pistol" and game.player.armed)
	game._update_hud()
	assert(game.hud.text.ends_with("PISTOL · 6"))
	game._switch_weapon()
	assert(game.weapon=="fists" and not game.player.armed and game.ammo==6 and game.note=="Fists equipped.")
	game.shot_cd=0
	game._shoot()
	assert(game.ammo==6 and game.shot_cd==0, "L does nothing with fists equipped")
	game._switch_weapon()
	assert(game.weapon=="pistol" and game.ammo==6 and game.note=="Pistol equipped.")
	game.attack_cd=0
	game._punch()
	assert(game.attack_cd==0 and game.player.anim<=0, "J does nothing with the pistol equipped")
	guard=game.guards[0]
	game.player.position=Vector2(450,400)
	guard.position=Vector2(560,400)
	game.facing=1
	await frames(3)
	game._shoot()
	await frames(3)
	assert(game.ammo==5 and guard.health==game.GUARD_HP-2)
	game._damage_guard(guard,1)
	game.shot_cd=0
	game._shoot()
	await frames(3)
	assert(not is_instance_valid(guard))
	assert(game.loot_state.has("drop_facility_560"))
	assert(game.parts==2, "The optional data-center bot gives 1 AI Part too, alongside its ammo drop")
	game.player.position=Vector2(665,400)
	game._collect_supplies()
	assert(game.ammo==10)
	game.ammo=0; game.shot_cd=0; game._shoot()
	assert(game.ammo==0)
	# Collect every remaining signal through interactions and visit all rooms.
	for place_id in ["home","market","facility","clinic"]:
		game._change_place(place_id,120)
		for thing in game.data.places[place_id].things:
			if thing.kind=="exit": continue
			game.player.position=Vector2(thing.x,thing.y+22)
			game._interact(); resume()
	assert(game.signals>=14)
	# Drones: punches never reach them, two pistol hits destroy one, and it stays destroyed.
	game._change_place("street",900)
	assert(game.drones.size()==3)
	var drone=game.drones[0]
	# (West of the scrap-crawler pack at 1000, so the level shot has nothing in its way.)
	drone.position=Vector2(400,195)
	game.player.position=Vector2(300,400); game.facing=1
	game.ammo=6; game.shot_cd=0; game.attack_cd=0
	game._punch()
	assert(drone.health==game.DRONE_HP and game.DRONE_HP==3, "Drones take three pistol hits")
	game._shoot()
	assert(drone.health==2 and game.ammo==5 and drone.hurt>0)
	game.shot_cd=0
	game._shoot()
	assert(drone.health==1 and game.note.contains("One more shot"))
	game.shot_cd=0
	game._shoot()
	assert(not game.drones.has(drone) and drone.destroyed and game.drone_state[drone.tag].hp==0)
	assert(game.parts==3 and game.note.contains("+1 AI PART"), "Drone gives 1 AI Part")
	# A full scan meter deals one hit and raises the alarm without teleporting the player.
	var watcher=game.drones[0]
	game.invulnerable=0
	var before_hp=game.health
	game.player.position=Vector2(watcher.position.x,370)
	watcher.alert=1.39
	game._update_hazards(0.02)
	assert(game.health==before_hp-1 and watcher.alarm>0)
	assert(absf(game.player.position.x-watcher.position.x)<5, "Drone alarm no longer teleports")
	game.health=6
	# Hunter robotaxi: separate from looping traffic, chases, brakes and reverses, rams with a cooldown.
	var hunter=game.hunter
	assert(hunter!=null and not hunter.destroyed and hunter.health==game.HUNTER_HP and game.HUNTER_HP==9)
	assert(game.traffic.size()==3 and not game.traffic.has(hunter))
	hunter.position.x=2250; hunter.speed=0
	game.player.position=Vector2(2050,400)
	game._update_hunter(0.1)
	assert(hunter.speed<0, "Hunter accelerates toward the player")
	game.player.position=Vector2(2450,400)
	for i in range(3): game._update_hunter(0.1)
	assert(hunter.speed>0, "Hunter brakes and turns around when the player gets behind it")
	game.invulnerable=0
	game.player.position=Vector2(hunter.position.x+20,400)
	game._update_hunter(0.016)
	assert(game.health==5 and hunter.hit_cd>0 and game.shake>=6.0)
	game.invulnerable=0
	game.player.position=Vector2(hunter.position.x+20,400)
	game._update_hunter(0.016)
	assert(game.health==5, "Ram cooldown prevents damage every frame")
	# Punches do nothing; three pistol hits disable it and it stops moving.
	hunter.speed=0
	game.player.position=Vector2(hunter.position.x-40,400); game.facing=1; game.attack_cd=0
	game._punch()
	assert(hunter.health==game.HUNTER_HP)
	game.player.position=Vector2(hunter.position.x-80,400)
	game.ammo=6; game.shot_cd=0
	game._shoot()
	assert(hunter.health==game.HUNTER_HP-2 and hunter.hurt>0 and game.ammo==5)
	for i in range(4):
		game.shot_cd=0; game._shoot()
	assert(hunter.destroyed and game.hunter_state.hp<=0)
	assert(game.parts==5 and game.note.contains("+2 AI PARTS"), "Hunter robotaxi gives 2 AI Parts")
	game._update_hunter(0.1); game._damage_hunter(2)
	assert(game.parts==5, "A wreck gives nothing more")
	var wreck_x=hunter.position.x
	game._update_hunter(0.5)
	assert(hunter.position.x==wreck_x and hunter.speed==0)
	game.health=6
	game._change_place("street",3480)
	assert(game.drones.size()==2, "Destroyed drones stay destroyed across room visits")
	assert(game.hunter.destroyed and game.hunter.position.x==wreck_x, "Hunter stays disabled across room visits")
	game.player.position=Vector2(3480,400)
	game._interact()
	assert(game.state=="reading", "Gate requires street guards too")
	resume()
	for target in game.guards.duplicate(): game._damage_guard(target,game.GUARD_HP)
	await frames(3)
	assert(game._street_left()==0 and game.parts==8)
	game.player.position=Vector2(3480,400)
	game._interact()
	assert(game.state=="ending" and game.modal_title.text=="THE EAST GATE" and game.modal_body.text.contains("I'm sorry I left"), "Dad's recording at the gate shows first")
	var next_key: InputEventKey = InputEventKey.new()
	next_key.physical_keycode=KEY_ENTER; next_key.pressed=true
	game._unhandled_key_input(next_key)
	assert(game.state=="ending" and game.modal_title.text=="THE SERVICE ROAD" and game.modal_body.text.contains("harbor"), "Then the road to the harbor")
	game._show_results()
	assert(game.state=="won" and game.modal_body.text.contains("STARS"))
	game._show_tease()
	assert(game.state=="tease" and game.card_kicker.text=="LEVEL 2" and game.card_title.text=="THE DRIED OCEAN")
	game._go_to_menu()
	assert(game.state=="menu" and game.signals==0 and game.parts==0, "Returning to the menu resets the run")
	assert(FileAccess.file_exists(save_path))
	var recorded=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	assert(recorded.best_stars>=1)
	game._reset_run()
	assert(game.signals==0 and not game.has_gun and game.weapon=="fists" and game._street_left()==4 and game.drones.size()==3)
	assert(not game.hunter.destroyed and game.hunter.health==game.HUNTER_HP and game.hunter.position.x==2250.0)
	await frames(3)
	if had_save:
		var file=FileAccess.open(save_path,FileAccess.WRITE); file.store_string(save_backup); file.close()
	else:
		DirAccess.remove_absolute(save_path)
	print("PASS: main menu, title card, pause menu, objectives, level 2 tease, story reads, duplicate prevention, reading pause, civilian safety, civilian dialogue, combat lifecycle, directional block, all rooms, pistol unlock, weapon switching, ammo and drops, drone combat and alarm, hunter robotaxi, sound and feedback hooks, combined gate, ending beat, save, restart")
	TestSupport.restore(support_backup)
	quit()
