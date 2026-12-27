extends Node3D
# Barisan semua model karakter GLB.
func _ready():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("3a342e")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("f0dcc0")
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 0.8
	add_child(sun)
	var dir = DirAccess.open("res://assets/characters")
	var names = []
	for f in dir.get_files():
		if f.ends_with(".glb"):
			names.append(f)
	names.sort()
	var info = ""
	for i in names.size():
		var ps = load("res://assets/characters/" + names[i])
		var n = ps.instantiate()
		n.position = Vector3((i % 8 - 3.5) * 0.8, 0, -(i / 8) * 2.4)
		add_child(n)
		var sk = _find(n, "Skeleton3D")
		var ap = _find(n, "AnimationPlayer")
		if i == 0:
			info += "children: " + str(n.get_children()) + "\n"
			if sk:
				for b in sk.get_bone_count():
					info += "bone %d %s parent %d rest %s\n" % [b, sk.get_bone_name(b), sk.get_bone_parent(b), sk.get_bone_rest(b)]
			if ap:
				info += "anims: " + str(ap.get_animation_list()) + "\n"
				var a = ap.get_animation(ap.get_animation_list()[0])
				info += "len %f tracks %d\n" % [a.length, a.get_track_count()]
				for t in a.get_track_count():
					info += "%s %s\n" % [a.track_get_path(t), a.track_get_type(t)]
		if ap and ap.get_animation_list().size() > 0:
			ap.play(ap.get_animation_list()[0])
			ap.get_animation(ap.get_animation_list()[0]).loop_mode = Animation.LOOP_LINEAR
	print(info)
	var cam = Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 9.5), Vector3(0, 0.95, -1.0))
	await get_tree().create_timer(1.3).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/cast_glb.png")
	get_tree().quit()

func _find(n, cls):
	if n.get_class() == cls:
		return n
	for c in n.get_children():
		var r = _find(c, cls)
		if r:
			return r
	return null
