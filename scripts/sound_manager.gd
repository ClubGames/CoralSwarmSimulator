extends Node

## Автолоад Sound: процедурные звуковые эффекты без единого аудиофайла.
## Все звуки синтезируются в AudioStreamWAV при загрузке игры.

const RATE: int = 22050

var _players: Array[AudioStreamPlayer] = []
var _pool_index: int = 0
var _streams: Dictionary = {}


func _ready() -> void:
	for i: int in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_streams["pop"] = _make_stream([[520.0, 0.05], [780.0, 0.06]], 0.35)
	_streams["coin"] = _make_stream([[988.0, 0.07], [1319.0, 0.12]], 0.32)
	_streams["buy"] = _make_stream([[659.0, 0.07], [880.0, 0.07], [1175.0, 0.14]], 0.35)
	_streams["error"] = _make_stream([[220.0, 0.12], [185.0, 0.16]], 0.3)
	_streams["click"] = _make_stream([[700.0, 0.04]], 0.25)
	_streams["levelup"] = _make_stream([[523.0, 0.1], [659.0, 0.1], [784.0, 0.1], [1047.0, 0.22]], 0.38)
	_streams["quest"] = _make_stream([[784.0, 0.09], [988.0, 0.09], [1175.0, 0.18]], 0.35)
	_streams["splash"] = _make_noise(0.18, 0.22)


func _play(stream_name: String) -> void:
	if not GameState.sound_on:
		return
	if not _streams.has(stream_name):
		return
	var p: AudioStreamPlayer = _players[_pool_index]
	_pool_index = (_pool_index + 1) % _players.size()
	p.stream = _streams[stream_name]
	p.play()


func play_pop() -> void:
	_play("pop")


func play_coin() -> void:
	_play("coin")


func play_buy() -> void:
	_play("buy")


func play_error() -> void:
	_play("error")


func play_click() -> void:
	_play("click")


func play_levelup() -> void:
	_play("levelup")


func play_quest() -> void:
	_play("quest")


func play_splash() -> void:
	_play("splash")


func _make_stream(notes: Array, volume: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	for note: Array in notes:
		var freq: float = float(note[0])
		var dur: float = float(note[1])
		var count: int = int(RATE * dur)
		for i: int in range(count):
			var t: float = float(i) / float(RATE)
			var env: float = 1.0 - float(i) / float(maxi(count, 1))
			env = env * env
			var sample: float = sin(TAU * freq * t) * env * volume
			var harmonics: float = sin(TAU * freq * 2.0 * t) * 0.3 * env * volume
			var v: float = clampf(sample + harmonics, -1.0, 1.0)
			data.append(int(128.0 + v * 120.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _make_noise(dur: float, volume: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count: int = int(RATE * dur)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var smooth: float = 0.0
	for i: int in range(count):
		var env: float = 1.0 - float(i) / float(maxi(count, 1))
		smooth = smooth * 0.82 + rng.randf_range(-1.0, 1.0) * 0.18
		var v: float = clampf(smooth * env * volume * 3.0, -1.0, 1.0)
		data.append(int(128.0 + v * 120.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
