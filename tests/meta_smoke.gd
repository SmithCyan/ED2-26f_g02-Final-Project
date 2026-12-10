extends SceneTree
## Run: godot --headless --path . --script tests/meta_smoke.gd --quit-after 3000
## Achievements (unlocks, saving, rewards, locked colors, the pop-up, the screen), scoring (level and full-run
## scores, the fists-only bonus), the first-score name prompt, the results lines, the Leaderboards screen,
## local boards (ranks, ties, top 10, saving) and the optional online board against a local mock server
## (tests/mock_supabase.py; skipped with a note if python3 is not installed).
const TestSupport = preload("res://tests/test_support.gd")
const Leaderboard = preload("res://scripts/leaderboard.gd")
const Achievements = preload("res://scripts/achievements.gd")
var support_backup: Dictionary = {}
var game

func _initialize():
	call_deferred("check")
func frames(count: int):
	for i in range(count): await physics_frame
func press(key: int):
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode=key; event.pressed=true
	game._unhandled_key_input(event)
func saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(TestSupport.SAVE_PATH))
func finish(lv: int, time: float, hits: int, shots: int) -> void:
	# Stands in for winning a level: the numbers the score uses, then the same call every _win function makes.
	game.level=lv; game.elapsed=time; game.damage_taken=hits; game.level_shots=shots
	game.signals=6; game.best_combo=5; game.alarms_raised=0
	game._finish_level()
func labels_in(node: Node) -> String:
	var text: Array = []
	for child in node.find_children("*","Label",true,false): text.append(child.text)
	return "\n".join(text)

func check():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	support_backup=TestSupport.prepare(game)
	await frames(2)
	# ---------- Data ----------
	assert(Achievements.LIST.size()==13 and Achievements.find("fists").name=="Bare Knuckles")
	for info in Achievements.LIST:
		var reward: Dictionary = info.reward
		if str(reward.kind)=="gear":
			assert(game.GEAR.has(str(reward.id)) and str(game.GEAR[str(reward.id)].unlock)==str(info.id), "Gear reward wired: "+str(info.id))
		else:
			var table: Array = game._style_table(str(reward.kind))
			assert(table.filter(func(c): return c.size()>2 and str(c[2])==str(info.id)).size()==1, "Color reward wired: "+str(info.id))
	# ---------- A fresh game: nothing unlocked, locked colors skipped ----------
	game._start_game(); game._end_title_card(); game.state="playing"; game.modal.visible=false
	await frames(2)
	assert(game.achievements.is_empty() and not game.gear_owned.has("headband") and not game.gear_owned.has("riot"))
	assert(game._next_style("scarf",3,1)==0, "Locked scarves are skipped: Sun yellow wraps to None")
	assert(game._locked_note("scarf").contains("3 more"))
	# ---------- Combo Artist: a 20-hit combo, saved, rewarded, popped up ----------
	game.combo_count=18
	game._register_hit(1,0.0)
	assert(not game.achievements.has("combo"))
	game._register_hit(1,0.0)
	assert(game.achievements.has("combo") and game.level_unlocks==["combo"] and game.toast_queue.size()==1)
	assert(saved().achievements.has("combo"), "Unlocks are saved at once")
	assert(not game._unlock("combo") and game.toast_queue.size()==1, "Only once")
	assert(game._next_style("scarf",3,1)==5, "Neon pink is now on the scarf list")
	game._update_toast(0.1)
	assert(game.toast.visible and game.toast_name.text=="Combo Artist" and game.toast_reward.text.contains("Neon pink"))
	for i in range(60): game._update_toast(0.1)
	assert(not game.toast.visible and game.toast_queue.is_empty())
	# ---------- Iron Wall and Fetch! ----------
	game.run_stats.parries=14
	game._parry(game.player.position.x+40)
	assert(game.achievements.has("parry") and int(game.run_stats.parries)==15)
	game.lifetime.fetches=24
	game._count_fetch()
	assert(game.achievements.has("fetch") and int(saved().lifetime.fetches)==25)
	# ---------- Scores ----------
	assert(game.toast_queue.size()==2, "Iron Wall and Fetch! pop up")
	game.level_unlocks.clear(); game.toast_queue.clear()
	finish(1,100.0,0,0)
	var expected: int = game.CLEAR_POINTS+500*game.TIME_POINTS+6*game.SIGNAL_POINTS+5*game.COMBO_POINTS+game.FISTS_POINTS
	assert(game.pending_scores.size()==1 and game.pending_scores[0][0]=="level1" and int(game.pending_scores[0][1])==expected, "Level score: clear, time, signals, combo, fists only")
	assert(str(game.pending_scores[0][4]).contains("Fists only +1,500") and game.achievements.has("level1") and game.achievements.has("untouchable"))
	assert(game.toast_queue.is_empty(), "Unlocks from finishing a level are listed on the results, not popped up over the story")
	assert(game.gear_owned.has("riot"), "Gear rewards go straight into your kit")
	game.gear_on["body"]="riot"
	assert(game._block_cost()==10.0)
	# The results ask for a name the first time, then show score, rank and unlocks.
	game.player_name=""
	game._show_results()
	assert(game.state=="name_entry" and is_instance_valid(game.name_edit))
	await frames(2)
	assert(game.name_edit.has_focus(), "The name box takes the keyboard")
	game.name_edit.text="  Kai <3!! "
	game.name_edit.text_submitted.emit(game.name_edit.text)
	assert(game.player_name=="Kai 3" and saved().name=="Kai 3")
	assert(game.state=="won" and game.modal_body.text.contains("SCORE: %s   •   #1 on this device" % Leaderboard.format_score(expected)))
	assert(game.modal_body.text.contains("★ UNLOCKED: Out of the Dust → Sunset orange jacket") and game.modal_body.text.contains("Untouchable → Riot Plate"))
	assert(game.modal_hint.text.contains("B: leaderboards") and game.leaderboard.entries("level1").size()==1)
	# B opens the boards on this level; Back returns to the same results, not posted twice.
	press(KEY_B)
	assert(game.state=="leaderboard" and game.wide_panel.visible and game.board_shown=="level1")
	assert(labels_in(game.board_area).contains("Kai 3") and labels_in(game.board_area).contains("FISTS ONLY"))
	await frames(2)
	press(KEY_ESCAPE)
	assert(game.state=="won" and not game.wide_panel.visible and game.modal_body.text.count("SCORE:")==1 and game.leaderboard.entries("level1").size()==1)
	# ---------- A full run: Levels 2-4, with Scout, no shots ----------
	game.dog_joined=true
	finish(2,300.0,2,0); game.pending_scores.clear()
	finish(3,300.0,1,0); game.pending_scores.clear()
	finish(4,400.0,1,0)
	assert(game.pending_scores.size()==2 and game.pending_scores[1][0]=="run" and bool(game.pending_scores[1][3]))
	var run_total: int = 0
	for n in [1,2,3,4]: run_total+=int(game.run_stats.levels[n].score)
	assert(int(game.pending_scores[1][1])==run_total and float(game.pending_scores[1][2])==1100.0)
	for id in ["level2","level3","finish","ghost","fists","good_dog","speed"]:
		assert(game.achievements.has(id), "Unlocked: "+id)
	assert(game.gear_owned.has("headband"))
	game.gear_on["head"]="headband"
	assert(game._charge_time()==game.CHARGE_TIME*0.5)
	game._show_results()
	assert(game.modal_body.text.contains("FULL RUN SCORE: %s   (18:20)   •   FISTS ONLY   •   #1" % Leaderboard.format_score(run_total)))
	assert(game.modal_body.text.contains("Bare Knuckles → Champion's Headband"))
	# A shot anywhere in the run means no Bare Knuckles; Level 1's restart begins a new run.
	game.achievements.erase("fists")
	game._reset_run()
	finish(1,100.0,0,3); finish(2,100.0,0,0); finish(3,100.0,0,0); finish(4,100.0,0,0)
	assert(not game.achievements.has("fists") and not bool(game.pending_scores[1][3]))
	assert(not str(game.run_stats.levels[1]).is_empty() and int(game.run_stats.levels[1].shots)==3)
	game.pending_scores.clear()
	# Unlocked gear is in every new game.
	game._go_to_menu()
	assert(game.gear_owned.has("riot") and not game.gear_owned.has("headband"), "Every new game gets the gear of the achievements you hold")
	assert(game.state=="menu" and game.menu_body.text.contains("Achievements: %d / 13" % game.achievements.size()) and game.menu_body.text.contains("Playing as Kai 3"))
	# ---------- Achievements screen ----------
	game._show_achievements()
	var listed: String = labels_in(game.wide_panel)
	assert(game.state=="achievements" and listed.contains("★  Combo Artist") and listed.contains("☆  Bare Knuckles") and listed.contains("☆  ") == (game.achievements.size()<13))
	press(KEY_ESCAPE)
	assert(game.state=="menu" and game.menu_panel.visible)
	# ---------- Leaderboards screen and name change ----------
	game._show_leaderboards("menu","run")
	await frames(2)
	assert(game.state=="leaderboard" and labels_in(game.board_area).contains("FULL RUN"))
	game._change_name()
	assert(game.state=="name_entry")
	press(KEY_ESCAPE)
	assert(game.state=="leaderboard" and game.player_name=="Kai 3", "Esc keeps the name")
	game._close_wide()
	assert(game.state=="menu")
	# ---------- Local boards: order, ties, top 10, saving ----------
	assert(Leaderboard.clean_name("  <b>Hello World 123</b>").length()<=12 and not Leaderboard.clean_name("<b>").contains("<"))
	assert(Leaderboard.clean_name("   ")=="PLAYER" and Leaderboard.format_score(1234567)=="1,234,567" and Leaderboard.format_score(999)=="999")
	assert(Leaderboard.format_time(75)=="1:15" and Leaderboard.format_time(3725)=="1:02:05")
	var lb = game.leaderboard
	for i in range(12): lb.submit("level2","P%d" % i,1000+i*100,200,false)
	assert(lb.entries("level2").size()==10 and int(lb.entries("level2")[0].score)==2100)
	assert(lb.submit("level2","LOW",50,100,false)==0, "Not in the top 10")
	assert(lb.submit("level2","FAST",2100,150,true)==1 and lb.entries("level2")[1].name=="P11", "A tie goes to the faster time")
	var reloaded = Leaderboard.new()
	reloaded.local_path=TestSupport.TEST_SCORES
	reloaded.load_local()
	assert(reloaded.entries("level2").size()==10 and reloaded.entries("level2")[0].name=="FAST" and bool(reloaded.entries("level2")[0].fists))
	reloaded.free()
	# ---------- Online board (mock Supabase) ----------
	var port: int = 18000+randi()%2000
	var pid: int = OS.create_process("python3",[ProjectSettings.globalize_path("res://tests/mock_supabase.py"),str(port),"eyJtest.key"])
	var online_note: String = "online board"
	if pid<=0:
		online_note="online board SKIPPED (no python3)"
	else:
		lb.url="http://127.0.0.1:%d/" % port; lb.key="eyJtest.key"
		assert(lb.online_enabled())
		await create_timer(0.8).timeout
		lb.submit("level3","ONLINE A",4000,300,false)
		var sent: Array = await lb.online_sent
		assert(sent[0]=="level3" and sent[1], "Score posted online")
		lb.submit("level3","ONLINE B",5000,280,true)
		await lb.online_sent
		# The Leaderboards screen loads the online top 10 and shows it above this device's.
		game._show_leaderboards("menu","level3")
		assert(labels_in(game.board_area).contains("Loading"))
		var got: Array = await lb.online_loaded
		assert(got[0]=="level3" and got[2] and got[1].size()==2 and got[1][0].name=="ONLINE B" and bool(got[1][0].fists))
		assert(labels_in(game.board_area).contains("ONLINE  ·  EVERYONE") and labels_in(game.board_area).contains("ONLINE B") and labels_in(game.board_area).contains("ON THIS DEVICE"))
		# A wrong key is refused, and the game says so instead of hanging.
		lb.key="wrong"
		lb.online.erase("level4")
		lb.fetch("level4")
		got=await lb.online_loaded
		assert(got[0]=="level4" and not got[2])
		OS.kill(pid)
		# A server that is not there: the board says it could not be reached.
		lb.key="eyJtest.key"; lb.url="http://127.0.0.1:%d" % (port+1)
		game.online_failed.clear()
		game._show_board("level1")
		got=await lb.online_loaded
		assert(not got[2] and labels_in(game.board_area).contains("Couldn't reach"))
	lb.url=""; lb.key=""
	TestSupport.restore(support_backup)
	print("PASS: achievements (13 wired rewards, combo/parry/fetch unlocks, saved once, pop-up, locked colors skipped, gear in kit and in every new game, Headband and Riot Plate effects), level and full-run scores (fists-only bonus, a shot breaks Bare Knuckles), first-score name prompt, results lines, B to the boards and back, Achievements screen, Leaderboards screen and name change, local boards (order, ties, top 10, saving), "+online_note)
	quit()
