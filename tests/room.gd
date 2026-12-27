extends Node
# Foto tata ruang dari beberapa sudut: godot ... res://tests/room.tscn -> /tmp/room/*.png
var main
var drone

func snap(name, pos, look, fov = 50.0):
	drone.current = true
	drone.fov = fov
	drone.position = pos
	drone.look_at(look, Vector3.UP)
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/room/%s.png" % name)

func setup(all):
	Game.new_game("Normal", "Rani", true)
	main.close()
	main.ui.visible = false
	Game.s.open = true
	Game.s.level = 5
	Game.s.money = 90000000
	var items = ["mesin_listrik", "mesin_obras", "mesin_bordir", "meja_jahit", "kursi", "lemari", "rak", "lampu", "qris", "mesin_edc"]
	for m in items:
		Game.s.inv[m] = 3
	Game.s.inv["mesin_listrik"] = 6
	if all:
		for u in Data.UPGRADES:
			Game.s.upgrades.append(u)
	for r in ["Penjahit", "Penjahit", "Penjahit", "Kasir", "Pemotong Kain", "Petugas Toko", "Penjahit", "Penjahit"]:
		Game.hire(r)
	for i in 5:
		Game.spawn_customer().patience = 9000

func _ready():
	DirAccess.make_dir_recursive_absolute("/tmp/room")
	Engine.set_meta("skip_intro", true)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	drone = Camera3D.new()
	main.shop.add_child(drone)
	var which = OS.get_environment("ROOM_ALL") == "1"
	setup(which)
	await get_tree().create_timer(1.0).timeout
	var tag = "all" if which else "base"
	await snap(tag + "_iso", Vector3(11, 11, 11), Vector3(0, 0, 0.3), 36)
	await snap(tag + "_top", Vector3(0.1, 16, 3.0), Vector3(0, 0, 0.0), 40)
	await snap(tag + "_front", Vector3(0, 3.4, 11), Vector3(0, 0.8, 0), 50)
	await snap(tag + "_east", Vector3(14, 3.6, 2), Vector3(0, 0.8, -0.5), 55)
	get_tree().quit()
