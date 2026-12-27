extends Node
func _ready():
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.3, 4.6)
	cam.fov = 30
	cam.look_at(Vector3(0, 1.0, 0))
	var l = DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 25, 0)
	add_child(l)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("d8d0c0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	add_child(env)
	var ids = ["polos", "pita", "topi", "kacamata", "selendang", "blazer"]
	for fem in [false, true]:
		for i in ids.size():
			var ch = Models.character({"type": "Pemain", "skin": "e0ac84", "hair": "1b1512", "female": fem})
			add_child(ch)
			ch.position = Vector3(-2.6 + i * 1.04, 0, 0.0 if not fem else -2.4)
			Models.accessorize(ch, ids[i])
	cam.position = Vector3(0, 3.2, 8.0)
	cam.fov = 38
	cam.look_at(Vector3(0, 1.0, -1.2))
	for i in 5:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/outfit.png")
	get_tree().quit()
const Models = preload("res://scripts/models.gd")
