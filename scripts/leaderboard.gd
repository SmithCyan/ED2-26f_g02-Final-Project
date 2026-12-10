extends Node
## Leaderboards. Every finished level, and every full run from Level 1 to the end of Level 4, posts a score.
##
## LOCAL: the top 10 of each board is kept on this device in user://dry_city_scores.json. This always works,
## in the editor, in a desktop build and in a browser (where it lives in the browser's storage).
##
## ONLINE (optional): to share one board between everyone who plays your upload, create a free Supabase project,
## run the SQL in PUBLISHING.md, and paste the project URL and its anon / publishable key below. Scores are then
## also sent online, and the Leaderboards screen shows the online top 10 next to your own. If the keys are
## empty, or the server can't be reached, the game quietly stays local.

## Emitted when an online top 10 arrives (`entries` empty with `ok` false when it could not be loaded).
signal online_loaded(board: String, entries: Array, ok: bool)
## Emitted when an online submission finishes.
signal online_sent(board: String, ok: bool)

const ONLINE_URL: String = ""  # e.g. "https://abcdefghijklmnop.supabase.co"
const ONLINE_KEY: String = ""  # the project's anon (or sb_publishable_...) key: it is safe to ship in a game
const TABLE: String = "scores"
const LOCAL_PATH: String = "user://dry_city_scores.json"
const MAX_ENTRIES: int = 10
const MAX_NAME: int = 12
## Board id, then its title on the Leaderboards screen.
const BOARDS: Array = [
	["level1", "Level 1  ·  Empty City"],
	["level2", "Level 2  ·  The Seabed"],
	["level3", "Level 3  ·  The Burning Forest"],
	["level4", "Level 4  ·  The Facility"],
	["run", "Full Run  ·  Levels 1 to 4"],
]

var boards: Dictionary = {}
## The last online top 10 per board, and whether that board is still loading.
var online: Dictionary = {}
var loading: Dictionary = {}
## Copied from the constants so tests (and a future settings screen) can point at another server.
var url: String = ONLINE_URL
var key: String = ONLINE_KEY
var local_path: String = LOCAL_PATH

func _ready() -> void:
	load_local()

func online_enabled() -> bool:
	return url.strip_edges() != "" and key.strip_edges() != ""

static func clean_name(text: String) -> String:
	# Letters, digits, spaces, dots, dashes and underscores, at most 12 characters; empty becomes PLAYER.
	var out: String = ""
	for ch in text.strip_edges():
		var code: int = ch.unicode_at(0)
		var ok: bool = (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or ch in [" ", ".", "-", "_"] or code > 191
		if ok: out += ch
		if out.length() >= MAX_NAME: break
	out = out.strip_edges()
	return out if out != "" else "PLAYER"

static func title_of(board: String) -> String:
	for entry in BOARDS:
		if entry[0] == board: return str(entry[1])
	return board

static func format_score(value: int) -> String:
	# 12450 -> "12,450"
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out

static func format_time(seconds: float) -> String:
	var s: int = int(seconds)
	if s >= 3600: return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]

# ---------- Local boards ----------

func load_local() -> void:
	boards = {}
	for entry in BOARDS: boards[entry[0]] = []
	if not FileAccess.file_exists(local_path): return
	var saved = JSON.parse_string(FileAccess.get_file_as_string(local_path))
	if not saved is Dictionary: return
	var saved_boards = saved.get("boards", {})
	if not saved_boards is Dictionary: return
	for board in boards:
		var list = saved_boards.get(board, [])
		if not list is Array: continue
		for item in list:
			if item is Dictionary and item.has("score"):
				boards[board].append(_entry(str(item.get("name", "PLAYER")), int(item.score), float(item.get("time", 0)), bool(item.get("fists", false)), str(item.get("date", ""))))
		_sort(boards[board])

func save_local() -> void:
	var file: FileAccess = FileAccess.open(local_path, FileAccess.WRITE)
	if file: file.store_string(JSON.stringify({"boards": boards}, "\t"))

func entries(board: String) -> Array:
	return boards.get(board, [])

func best(board: String) -> int:
	var list: Array = entries(board)
	return int(list[0].score) if not list.is_empty() else 0

func submit(board: String, player_name: String, score: int, time: float, fists: bool) -> int:
	# Adds the score to this device's board and, when configured, sends it online. Returns its local rank
	# (1 = top), or 0 when it did not make the top 10.
	if not boards.has(board): return 0
	var entry: Dictionary = _entry(clean_name(player_name), score, time, fists, Time.get_date_string_from_system())
	boards[board].append(entry)
	_sort(boards[board])
	var rank: int = boards[board].find(entry) + 1
	if boards[board].size() > MAX_ENTRIES: boards[board].resize(MAX_ENTRIES)
	if rank > MAX_ENTRIES: rank = 0
	save_local()
	if online_enabled(): _post(board, entry)
	return rank

func _entry(player_name: String, score: int, time: float, fists: bool, date: String) -> Dictionary:
	return {"name": clean_name(player_name), "score": score, "time": int(time), "fists": fists, "date": date}

static func _sort(list: Array) -> void:
	# Highest score first; on a tie the faster time wins.
	list.sort_custom(func(a, b): return int(a.score) > int(b.score) or (int(a.score) == int(b.score) and int(a.time) < int(b.time)))

# ---------- Online boards (Supabase REST, optional) ----------

func _headers(json: bool) -> PackedStringArray:
	var list: PackedStringArray = PackedStringArray(["apikey: " + key.strip_edges()])
	# Legacy anon keys are JWTs and also go in Authorization; the newer sb_publishable_ keys must not.
	if key.strip_edges().begins_with("eyJ"): list.append("Authorization: Bearer " + key.strip_edges())
	if json:
		list.append("Content-Type: application/json")
		list.append("Prefer: return=minimal")
	return list

func _base() -> String:
	return url.strip_edges().trim_suffix("/") + "/rest/v1/" + TABLE

func _post(board: String, entry: Dictionary) -> void:
	var request: HTTPRequest = HTTPRequest.new()
	request.timeout = 10.0
	add_child(request)
	request.request_completed.connect(func(result: int, code: int, _h, _body):
		request.queue_free()
		var ok: bool = result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
		if ok: online.erase(board)
		online_sent.emit(board, ok)
	)
	var body: String = JSON.stringify({"board": board, "name": entry.name, "score": entry.score, "time": entry.time, "fists": entry.fists})
	if request.request(_base(), _headers(true), HTTPClient.METHOD_POST, body) != OK:
		request.queue_free()
		online_sent.emit(board, false)

func fetch(board: String) -> void:
	# Loads the online top 10 for `board`; the answer comes back through `online_loaded`.
	if not online_enabled() or loading.get(board, false): return
	loading[board] = true
	var request: HTTPRequest = HTTPRequest.new()
	request.timeout = 10.0
	add_child(request)
	request.request_completed.connect(func(result: int, code: int, _h, body: PackedByteArray):
		request.queue_free()
		loading[board] = false
		var list: Array = []
		var ok: bool = result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
		if ok:
			var parsed = JSON.parse_string(body.get_string_from_utf8())
			if parsed is Array:
				for item in parsed:
					if item is Dictionary and item.has("score"):
						list.append(_entry(str(item.get("name", "PLAYER")), int(item.score), float(item.get("time", 0)), bool(item.get("fists", false)), ""))
				_sort(list)
				online[board] = list
			else:
				ok = false
		online_loaded.emit(board, list, ok)
	)
	var query: String = "?select=name,score,time,fists&board=eq.%s&order=score.desc,time.asc&limit=%d" % [board.uri_encode(), MAX_ENTRIES]
	if request.request(_base() + query, _headers(false), HTTPClient.METHOD_GET) != OK:
		request.queue_free()
		loading[board] = false
		online_loaded.emit(board, [], false)
