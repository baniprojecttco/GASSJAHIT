extends Node3D
# Barisan karakter untuk cek tampilan 3D.
const Models = preload("res://scripts/models.gd")

func _ready():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("3a342e")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("f0dcc0")
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 0.8
	add_child(sun)
	var modes = ["idle", "walk", "sit", "sew", "cut", "talk"]
	var chars = []
	for i in modes.size():
		var c = Models.character({"type": "Pemain", "female": i % 2 == 1})
		c.position = Vector3((i - 2.5) * 0.9, 0, 0)
		add_child(c)
		chars.append(c)
	var seat = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(0.5, 0.05, 0.5)
	seat.mesh = bm
	seat.position = Vector3(0 + (2 - 2.5) * 0.9, 0.48, -0.1)
	add_child(seat)
	for i in 40:
		for j in modes.size():
			Models.animate(chars[j], i * 0.05, modes[j])
		await get_tree().process_frame
	var cam = Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, 5.2), Vector3(0, 0.85, 0))
	for i in 30:
		for j in modes.size():
			Models.animate(chars[j], 3.0 + i * 0.05, modes[j])
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/cast.png")
	get_tree().quit()
