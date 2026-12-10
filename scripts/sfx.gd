extends Node
## Procedural sound effects. Every sound is synthesized into an AudioStreamWAV at startup,
## so the project needs no audio files. Replace an entry in `sounds` to use a recorded file later.
const RATE: int = 22050
const VOICES: int = 10
const BASE_DB: float = -8.0
const PEAK: float = 0.6
var sounds: Dictionary = {}
var gains: Dictionary = {}
var players: Array = []
var next_voice: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 7
	for i in range(VOICES):
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.volume_db = BASE_DB
		add_child(voice)
		players.append(voice)
	_build()

func has_sound(id: String) -> bool:
	return sounds.has(id)

func play(id: String, pitch_jitter: float = 0.0) -> void:
	if not sounds.has(id): return
	var voice: AudioStreamPlayer = null
	for candidate in players:
		if not candidate.playing:
			voice = candidate; break
	if voice == null:
		voice = players[next_voice]
		next_voice = (next_voice + 1) % VOICES
	voice.stream = sounds[id]
	voice.volume_db = BASE_DB + float(gains.get(id, 0.0))
	voice.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	voice.play()

func _build() -> void:
	# Every sound is normalized to the same peak, then trimmed by a per-sound gain in dB.
	_store("punch", [_seg(0.09, 160, 55, "sine", 0.35, 0.25, 2.0)], -2)
	_store("hit", [_seg(0.11, 620, 380, "square", 0.3, 0.6, 2.5)], -5)
	_store("block", [_seg(0.09, 1400, 1100, "sine", 0.15, 0.9, 3.0)], -3)
	_store("hurt", [_seg(0.22, 420, 140, "square", 0.1, 0.5, 1.2)], -5)
	_store("shot", [_seg(0.16, 220, 60, "sine", 0.75, 0.85, 3.5)], -1)
	_store("bot_charge", [_seg(0.18, 300, 900, "saw", 0.0, 1.0, 0.6, 0.03)], -9)
	_store("drone_alarm", [_seg(0.12, 880, 880, "square", 0.0, 1.0, 0.3), _seg(0.12, 660, 660, "square", 0.0, 1.0, 0.3),
		_seg(0.12, 880, 880, "square", 0.0, 1.0, 0.3), _seg(0.12, 660, 660, "square", 0.0, 1.0, 0.3)], -9)
	_store("drone_destroy", [_seg(0.4, 300, 40, "saw", 0.6, 0.35, 1.5)], -2)
	_store("hunter_lock", [_seg(0.07, 1050, 1050, "square", 0.0, 1.0, 0.5), _rest(0.05),
		_seg(0.07, 1050, 1050, "square", 0.0, 1.0, 0.5), _rest(0.05), _seg(0.12, 1400, 1400, "square", 0.0, 1.0, 1.0)], -9)
	_store("hunter_disabled", [_seg(0.25, 120, 50, "sine", 0.8, 0.3, 1.5), _seg(0.45, 320, 45, "saw", 0.1, 1.0, 1.0)], -3)
	_store("ammo", [_seg(0.03, 2000, 1500, "square", 0.5, 0.9, 2.0), _rest(0.04), _seg(0.04, 1600, 1200, "square", 0.5, 0.9, 2.0)], -8)
	_store("health", [_seg(0.08, 523, 523, "sine", 0.0, 1.0, 0.8), _seg(0.08, 659, 659, "sine", 0.0, 1.0, 0.8),
		_seg(0.16, 784, 784, "sine", 0.0, 1.0, 1.5)], -5)
	_store("clue", [_seg(0.12, 784, 784, "sine", 0.0, 1.0, 1.5), _seg(0.28, 1175, 1175, "sine", 0.0, 1.0, 2.0)], -7)
	_store("switch", [_seg(0.025, 900, 700, "square", 0.6, 0.7, 2.0), _rest(0.03), _seg(0.04, 520, 360, "square", 0.5, 0.6, 2.0)], -10)
	_store("door", [_seg(0.3, 90, 60, "sine", 0.7, 0.08, 1.0, 0.08)], -6)
	# Level 2 seabed hazards. The vent's warning hiss reuses "bot_charge".
	_store("vent_burst", [_seg(0.6, 700, 250, "saw", 0.85, 0.35, 1.3, 0.03)], -6)
	_store("crack_rumble", [_seg(0.5, 75, 45, "sine", 0.45, 0.2, 1.0, 0.05)], -4)
	_store("crack_collapse", [_seg(0.5, 160, 35, "saw", 0.7, 0.3, 1.6, 0.01)], -3)
	# Level 3 forest hazards. A splintering crack before a branch drops, its thud on landing, and the
	# suppression riser's wet, sputtering burst (its warning hiss reuses "bot_charge" like the Level 2 vent).
	_store("branch_crack", [_seg(0.03, 1800, 900, "square", 0.9, 0.8, 3.0), _rest(0.05), _seg(0.04, 1500, 700, "square", 0.9, 0.8, 3.0),
		_rest(0.03), _seg(0.12, 600, 200, "saw", 0.85, 0.6, 2.5)], -6)
	_store("branch_impact", [_seg(0.35, 110, 40, "sine", 0.6, 0.25, 1.8, 0.002)], -2)
	_store("pipe_burst", [_seg(0.5, 420, 160, "saw", 0.92, 0.55, 1.4, 0.02), _seg(0.15, 300, 200, "sine", 0.9, 0.7, 2.0)], -7)
	# Level 3 machines: a saw spinning up, the saw arm's swing, the drone's retardant dump,
	# the sentry's two-tone boundary warning and its pulse shot. The drone's warning reuses "hunter_lock".
	_store("saw_rev", [_seg(0.6, 180, 1100, "saw", 0.25, 0.9, 0.4, 0.02)], -11)
	_store("saw_swing", [_seg(0.22, 900, 300, "saw", 0.6, 0.6, 1.6, 0.003)], -5)
	_store("drone_spray", [_seg(0.45, 300, 140, "sine", 0.9, 0.35, 1.0, 0.03)], -4)
	_store("sentry_warn", [_seg(0.14, 740, 740, "square", 0.0, 1.0, 0.2), _seg(0.14, 990, 990, "square", 0.0, 1.0, 0.2),
		_seg(0.14, 740, 740, "square", 0.0, 1.0, 0.2)], -12)
	_store("pulse_shot", [_seg(0.18, 1400, 500, "sine", 0.1, 1.0, 1.8, 0.002)], -6)
	# Level 3 manual suppression stations: a panel key, the handwheel ratcheting, pressure building in the line,
	# the restoration chime, and the water coming through.
	_store("panel_key", [_seg(0.05, 1250, 1250, "square", 0.0, 1.0, 1.5)], -12)
	_store("valve_turn", [_seg(0.05, 180, 140, "square", 0.7, 0.5, 2.0), _rest(0.04), _seg(0.05, 170, 130, "square", 0.7, 0.5, 2.0),
		_rest(0.04), _seg(0.05, 160, 120, "square", 0.7, 0.5, 2.0), _seg(0.3, 70, 55, "saw", 0.4, 0.3, 1.2)], -5)
	_store("pressure_build", [_seg(0.7, 110, 420, "sine", 0.35, 0.5, 0.3, 0.05)], -6)
	_store("restore_chime", [_seg(0.1, 523, 523, "sine", 0.0, 1.0, 0.8), _seg(0.1, 659, 659, "sine", 0.0, 1.0, 0.8),
		_seg(0.1, 784, 784, "sine", 0.0, 1.0, 0.8), _seg(0.35, 1047, 1047, "sine", 0.0, 1.0, 1.4)], -6)
	_store("water_spray", [_seg(0.9, 600, 400, "sine", 0.95, 0.45, 0.6, 0.08)], -8)
	# AI Parts: a bright two-step chirp on salvage, and a clank plus chime when an upgrade is fitted.
	_store("salvage", [_seg(0.05, 900, 1400, "square", 0.15, 0.9, 1.0), _rest(0.02), _seg(0.09, 1400, 2100, "sine", 0.0, 1.0, 1.6)], -10)
	_store("craft", [_seg(0.12, 190, 90, "square", 0.6, 0.4, 2.0), _seg(0.08, 140, 80, "square", 0.6, 0.4, 2.0),
		_seg(0.3, 988, 988, "sine", 0.0, 1.0, 1.4)], -6)
	# Combat moves: swings, the combo finisher, the charged power hit, parry, perfect dodge, dodge roll,
	# the air slam, Signal Surge and the EMP charge.
	_store("whoosh", [_seg(0.12, 500, 180, "sine", 0.85, 0.25, 1.2, 0.02)], -9)
	_store("heavy", [_seg(0.14, 120, 40, "sine", 0.4, 0.2, 1.6), _seg(0.08, 700, 300, "square", 0.3, 0.6, 2.5)], -2)
	_store("power", [_seg(0.08, 900, 300, "saw", 0.5, 0.5, 1.5), _seg(0.3, 90, 30, "sine", 0.5, 0.15, 1.4)], 0)
	_store("parry", [_seg(0.05, 2400, 2200, "square", 0.1, 1.0, 1.5), _seg(0.35, 1760, 1700, "sine", 0.0, 1.0, 2.0)], -6)
	_store("perfect", [_seg(0.08, 880, 880, "sine", 0.0, 1.0, 0.8), _seg(0.08, 1320, 1320, "sine", 0.0, 1.0, 0.8),
		_seg(0.25, 1760, 1760, "sine", 0.1, 1.0, 1.8)], -8)
	_store("roll", [_seg(0.2, 300, 120, "sine", 0.9, 0.12, 1.0, 0.03)], -10)
	_store("slam", [_seg(0.4, 80, 28, "sine", 0.55, 0.2, 1.3, 0.002)], 0)
	_store("surge", [_seg(0.35, 200, 1400, "saw", 0.2, 0.9, 0.3, 0.02), _seg(0.6, 120, 30, "sine", 0.6, 0.25, 1.2, 0.002)], -1)
	_store("emp_throw", [_seg(0.12, 600, 900, "sine", 0.3, 0.7, 1.0)], -11)
	_store("emp", [_seg(0.08, 3000, 200, "square", 0.6, 0.9, 1.0), _seg(0.4, 140, 40, "saw", 0.5, 0.5, 1.3)], -3)
	_store("smg", [_seg(0.045, 1700, 500, "square", 0.45, 0.8, 2.8)], -12)
	_store("jump2", [_seg(0.12, 400, 900, "sine", 0.3, 0.8, 1.2)], -11)
	_store("rank", [_seg(0.06, 660, 660, "square", 0.0, 1.0, 1.0), _seg(0.12, 990, 990, "square", 0.0, 1.0, 1.6)], -12)
	# The upgrade showcase: hammer on anvil, the reveal fanfare, the shorter find chime, and each tier star.
	_store("clang", [_seg(0.03, 2600, 2400, "square", 0.6, 0.9, 1.0), _seg(0.4, 1850, 1800, "sine", 0.15, 1.0, 2.2)], -3)
	_store("upgrade_reveal", [_seg(0.1, 392, 392, "square", 0.0, 1.0, 0.6), _seg(0.1, 523, 523, "square", 0.0, 1.0, 0.6),
		_seg(0.1, 659, 659, "square", 0.0, 1.0, 0.6), _seg(0.5, 784, 784, "square", 0.05, 1.0, 1.4)], -9)
	_store("reveal", [_seg(0.09, 659, 659, "sine", 0.0, 1.0, 0.7), _seg(0.09, 880, 880, "sine", 0.0, 1.0, 0.7),
		_seg(0.35, 1319, 1319, "sine", 0.0, 1.0, 1.5)], -7)
	_store("star", [_seg(0.12, 1568, 1568, "sine", 0.0, 1.0, 1.8)], -10)
	# Scout: a two-part bark, a whine when caught by a machine, digging and a happy huff when petted.
	_store("bark", [_seg(0.07, 520, 300, "saw", 0.35, 0.5, 1.2, 0.005), _rest(0.06), _seg(0.08, 560, 320, "saw", 0.35, 0.5, 1.2, 0.005)], -6)
	_store("whine", [_seg(0.45, 900, 600, "sine", 0.1, 1.0, 0.8, 0.04)], -10)
	_store("dig", [_seg(0.06, 400, 200, "sine", 0.95, 0.4, 2.0), _rest(0.05), _seg(0.06, 380, 200, "sine", 0.95, 0.4, 2.0),
		_rest(0.05), _seg(0.06, 360, 200, "sine", 0.95, 0.4, 2.0)], -9)
	# Level 4: the facility alarm siren, a silent takedown, the master valve's ratchet, steam waves,
	# the Custodian's roar and a floor geyser erupting.
	_store("siren", [_seg(0.35, 520, 880, "square", 0.0, 1.0, 0.1, 0.02), _seg(0.35, 880, 520, "square", 0.0, 1.0, 0.1, 0.02)], -12)
	_store("takedown", [_seg(0.06, 300, 120, "sine", 0.6, 0.3, 2.0), _seg(0.2, 900, 300, "sine", 0.2, 0.8, 2.5)], -6)
	_store("crank", [_seg(0.04, 220, 160, "square", 0.7, 0.5, 2.0), _rest(0.03), _seg(0.04, 200, 150, "square", 0.7, 0.5, 2.0), _seg(0.12, 80, 60, "saw", 0.4, 0.3, 1.5)], -6)
	_store("steam", [_seg(0.5, 900, 500, "sine", 0.97, 0.5, 1.0, 0.02)], -8)
	_store("roar", [_seg(0.8, 70, 45, "saw", 0.5, 0.25, 0.8, 0.05), _seg(0.4, 140, 60, "saw", 0.6, 0.3, 1.2)], -3)
	_store("geyser", [_seg(0.6, 300, 120, "sine", 0.95, 0.35, 1.0, 0.01)], -4)
	_store("pet", [_seg(0.15, 260, 200, "sine", 0.6, 0.3, 1.0, 0.03), _seg(0.2, 660, 880, "sine", 0.0, 1.0, 1.4)], -9)

func _seg(duration: float, f0: float, f1: float, wave: String = "sine", noise: float = 0.0,
		smooth: float = 1.0, decay: float = 2.0, attack: float = 0.004) -> PackedFloat32Array:
	# One sweep from f0 to f1 Hz, mixed with filtered noise, under an attack/decay envelope.
	var count: int = int(duration * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	var filtered: float = 0.0
	for i in range(count):
		var t: float = float(i) / count
		phase = fmod(phase + f0 * pow(f1 / f0, t) / RATE, 1.0)
		var osc: float = sin(phase * TAU)
		if wave == "square":
			osc = 1.0 if phase < 0.5 else -1.0
		elif wave == "saw":
			osc = phase * 2.0 - 1.0
		filtered = lerpf(filtered, rng.randf_range(-1.0, 1.0), smooth)
		var envelope: float = minf(1.0, i / (attack * RATE)) * pow(1.0 - t, decay)
		out[i] = (osc * (1.0 - noise) + filtered * noise) * envelope
	return out

func _rest(duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(duration * RATE))
	return out

func _store(id: String, parts: Array, gain_db: float) -> void:
	var samples: PackedFloat32Array = PackedFloat32Array()
	for part in parts:
		samples.append_array(part)
	var peak: float = 0.0001
	for value in samples:
		peak = maxf(peak, absf(value))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		bytes.encode_s16(i * 2, int(clampf(samples[i] * PEAK / peak, -1.0, 1.0) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	sounds[id] = wav
	gains[id] = gain_db
