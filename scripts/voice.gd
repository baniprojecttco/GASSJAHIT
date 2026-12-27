extends Node
# Ucapan karakter: gelembung teks di atas kepala + subtitle + suara (TTS bawaan perangkat).
# Teks selalu tampil. Suara memakai suara bahasa Indonesia di perangkat bila ada
# (Android, Windows, Mac, browser); kalau tidak ada, hanya teks yang muncul.

signal line(who, text)

var enabled = true
var voice_id = ""
var _last_speech = 0.0

func _ready():
	var vs = DisplayServer.tts_get_voices_for_language("id")
	if vs.is_empty():
		vs = DisplayServer.tts_get_voices_for_language("ms")
	if not vs.is_empty():
		voice_id = vs[0]

func has_voice():
	return voice_id != ""

# who: nama yang tampil. node: karakter 3D (boleh null). prio: ucapan penting memotong yang lain.
func say(who, text, node = null, female = false, pitch = 1.0, rate = 1.0, prio = false):
	line.emit(who, text)
	if node != null and is_instance_valid(node):
		_bubble(node, text)
	if not enabled or voice_id == "":
		return
	var now = Time.get_ticks_msec() / 1000.0
	if DisplayServer.tts_is_speaking():
		if not prio:
			return
		DisplayServer.tts_stop()
	_last_speech = now
	var p = (1.3 if female else 0.85) * pitch
	DisplayServer.tts_speak(text, voice_id, 80, clampf(p, 0.5, 2.0), clampf(rate, 0.5, 2.0))

func _bubble(node, text):
	var old = node.get_node_or_null("Bubble")
	if old:
		old.queue_free()
	var l = Label3D.new()
	l.name = "Bubble"
	l.text = text
	l.position = Vector3(0, 2.3, 0)
	l.font_size = 40
	l.pixel_size = 0.0045
	l.outline_size = 14
	l.outline_modulate = Color(0.1, 0.07, 0.05, 0.95)
	l.modulate = Color("fff6dc")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.width = 520
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_child(l)
	var tw = l.create_tween()
	tw.tween_interval(2.8 + text.length() * 0.03)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
