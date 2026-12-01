extends Node
## Each film drives its own soundtrack from its local playback position.

const TRACKS: Array[AudioStream] = [
	preload("res://audio/ruby.ogg"), preload("res://audio/emerald.ogg"),
	preload("res://audio/sapphire.ogg"), preload("res://audio/fluorite.ogg"),
	preload("res://audio/opal.ogg"), preload("res://audio/diamond.ogg"),
	preload("res://audio/quartz_beer.ogg"), preload("res://audio/kunzite.ogg"),
	preload("res://audio/tanzanite.ogg"), preload("res://audio/cats_eye.ogg"),
	preload("res://audio/malachite.ogg"), preload("res://audio/aurora_aster.ogg"),
	preload("res://audio/showcase.ogg"),
]

var _player := AudioStreamPlayer.new()
var _last_time := -1.0
var _last_alignment_ms := 0


func _ready() -> void:
	add_child(_player)


func sync(clip_index: int, time_seconds: float, playing: bool, audible: bool) -> void:
	var track := TRACKS[clip_index] if clip_index >= 0 and clip_index < TRACKS.size() else null
	if _player.stream != track:
		_player.stream = track
		_last_time = -1.0
	var seek_time := maxf(time_seconds, 0.0)
	var jump := seek_time < _last_time - 0.02 or seek_time > _last_time + 0.25
	_last_time = seek_time
	if not playing or not audible or track == null or seek_time >= track.get_length():
		if _player.playing:
			_player.stop()
		return

	var now := Time.get_ticks_msec()
	if _player.playing and not jump:
		# Vorbis reports the position of the last audio mix. Allow a new
		# seek to settle before checking for accumulated clock drift.
		if now - _last_alignment_ms < 400:
			return
		var position := _player.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(position - seek_time) < 0.14:
			return
	_player.play(seek_time)
	_last_alignment_ms = now
