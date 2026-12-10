extends RefCounted
## Shared by every test suite: keeps the player's real progress file and leaderboard untouched (even when a
## run stops on a failed assert, the next run puts them back first), and starts each
## run from a known state (no achievements, a set leaderboard name, an empty test leaderboard).
##   var backup = TestSupport.prepare(game)   # right after root.add_child(game)
##   ...
##   TestSupport.restore(backup)              # just before quit()

const SAVE_PATH: String = "user://dry_city_progress.json"
const SCORES_PATH: String = "user://dry_city_scores.json"
const TEST_SCORES: String = "user://test_scores.json"
## Written at the start of a run and removed at its end; still there means the last run was cut short.
const BACKUP_PATH: String = "user://test_backup.json"

static func prepare(game) -> Dictionary:
	# If an earlier run stopped on a failed assert, its backup is still on disk: put those files back first.
	if FileAccess.file_exists(BACKUP_PATH):
		var left = JSON.parse_string(FileAccess.get_file_as_string(BACKUP_PATH))
		if left is Dictionary: _put_back(left)
	var backup: Dictionary = {}
	for path in [SAVE_PATH, SCORES_PATH]:
		if FileAccess.file_exists(path): backup[path] = FileAccess.get_file_as_string(path)
	var file: FileAccess = FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(backup)); file.close()
	game.achievements.clear()
	game.lifetime = {"fetches": 0}
	game.player_name = "TESTER"
	if FileAccess.file_exists(TEST_SCORES): DirAccess.remove_absolute(TEST_SCORES)
	game.leaderboard.local_path = TEST_SCORES
	game.leaderboard.url = ""
	game.leaderboard.key = ""
	game.leaderboard.load_local()
	return backup

static func restore(backup: Dictionary) -> void:
	_put_back(backup)
	if FileAccess.file_exists(BACKUP_PATH): DirAccess.remove_absolute(BACKUP_PATH)

static func _put_back(backup: Dictionary) -> void:
	for path in [SAVE_PATH, SCORES_PATH]:
		if backup.has(path):
			var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
			file.store_string(str(backup[path])); file.close()
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if FileAccess.file_exists(TEST_SCORES): DirAccess.remove_absolute(TEST_SCORES)
