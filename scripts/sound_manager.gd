extends Node

## Автолоад Sound: эффекты и подводный эмбиент из WAV-файлов,
## синтезированных tools/generate_audio.py (без внешних ассетов со стороны).
## Эмбиент (шум волн + пады + пузырьки) крутится бесшовным лупом.

const S_POP: AudioStream = preload("res://audio/pop.wav")
const S_COIN: AudioStream = preload("res://audio/coin.wav")
const S_BUY: AudioStream = preload("res://audio/buy.wav")
const S_ERROR: AudioStream = preload("res://audio/error.wav")
const S_CLICK: AudioStream = preload("res://audio/click.wav")
const S_LEVELUP: AudioStream = preload("res://audio/levelup.wav")
const S_QUEST: AudioStream = preload("res://audio/quest.wav")
const S_SPLASH: AudioStream = preload("res://audio/splash.wav")
const S_SPARKLE: AudioStream = preload("res://audio/sparkle.wav")
const S_AMBIENCE: AudioStreamWAV = preload("res://audio/ambience.wav")

var _players: Array[AudioStreamPlayer] = []
var _pool_index: int = 0
var _ambience_player: AudioStreamPlayer


func _ready() -> void:
	for i: int in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.stream = S_AMBIENCE
	_ambience_player.volume_db = -17.0
	(S_AMBIENCE as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	(S_AMBIENCE as AudioStreamWAV).loop_begin = 0
	(S_AMBIENCE as AudioStreamWAV).loop_end = int(S_AMBIENCE.get_length() * float(S_AMBIENCE.mix_rate))
	add_child(_ambience_player)
	if GameState.sound_on:
		_ambience_player.play()


func set_enabled(on: bool) -> void:
	if on:
		if not _ambience_player.playing:
			_ambience_player.play()
	else:
		_ambience_player.stop()


func _play(stream: AudioStream, pitch_var: float = 0.06) -> void:
	if not GameState.sound_on:
		return
	var p: AudioStreamPlayer = _players[_pool_index]
	_pool_index = (_pool_index + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()


func play_pop() -> void:
	_play(S_POP, 0.14)


func play_coin() -> void:
	_play(S_COIN, 0.03)


func play_buy() -> void:
	_play(S_BUY, 0.02)


func play_error() -> void:
	_play(S_ERROR, 0.02)


func play_click() -> void:
	_play(S_CLICK, 0.08)


func play_levelup() -> void:
	_play(S_LEVELUP, 0.0)


func play_quest() -> void:
	_play(S_QUEST, 0.02)


func play_splash() -> void:
	_play(S_SPLASH, 0.06)


func play_sparkle() -> void:
	_play(S_SPARKLE, 0.08)
