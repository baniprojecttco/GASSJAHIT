extends Node
# Screenshot fitur v0.9: xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/shots3.tscn
var out = "/tmp/shots3/"

func shot(name):
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")

func wait(sec):
	await get_tree().create_timer(sec).timeout

func _ready():
	Engine.set_meta("skip_intro", true)
	DirAccess.make_dir_recursive_absolute(out)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	main.show_gate()
	await wait(0.3)
	await shot("01_gerbang")
	Game.new_game("Normal", "Rani", true)
	main.close()
	Game.s.level = 5
	Game.s.day = 30
	Game.s.money = 40000000
	Game.s.rep = 4.3
	Extra.on_day_start()
	for r in ["Penjahit", "Kasir"]:
		Game.hire(r)
	Extra.mkt_tick()
	Extra.mkt_tick()
	Extra.take_loan(1)
	Extra.deposit(1500000)
	Extra.buy_ins()
	Extra.intern_start("Penjahit")
	Extra.intern_teach(80)
	for app in ["home", "bank", "grosir", "foto"]:
		main.phone_app = app
		main.open(main.show_phone)
		await wait(0.8)
		await shot("10_hp_" + app)
	Extra.branch_buy()
	Extra.branch_hire(0)
	Extra.m().branch.total = 1250000
	Extra.m().branch.last = 310000
	main.phone_app = "cabang"
	main.open(main.show_phone)
	await wait(0.4)
	await shot("10_hp_cabang")
	main.close()
	main.open(main.show_staff)
	await wait(0.3)
	await shot("20_pegawai")
	main.open(main.show_teach)
	await wait(0.3)
	await shot("21_ajari")
	get_tree().quit()
