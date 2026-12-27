extends Node
# Screenshot fitur v0.8: xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/shots2.tscn
var out = "/tmp/shots2/"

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
	Game.s.open = true
	Game.s.level = 4
	Game.s.day = 59
	Game.s.money = 31000000
	Game.s.rep = 4.4
	for m in ["mesin_listrik", "mesin_obras", "kursi", "lemari", "lampu", "qris", "mesin_edc", "rak"]:
		Game.s.inv[m] = 2
	Game.s.inv["mesin_listrik"] = 5
	for u in ["lantai", "dinding", "interior", "ruang"]:
		Game.s.upgrades.append(u)
	Extra.on_day_start()
	for r in ["Penjahit", "Penjahit", "Kasir", "Pemotong Kain", "Petugas Toko"]:
		Game.hire(r)
	Game.s.employees[0].spec = "cepat"
	var types = Data.CUSTOMERS.keys()
	for i in 6:
		var o = Game.spawn_customer()
		o.type = types[i % types.size()]
		o.patience = 5000
		if i < 4:
			Game.accept(o)
	for i in Game.s.employees.size():
		var e = Game.s.employees[i]
		if e.role == "Penjahit" and i < Game.s.orders.size():
			Game.s.orders[i].who = e.name + "#" + str(i)
			Game.s.orders[i].status = "Sedang dikerjakan"
	Game.spawn_dm()
	Game.spawn_dm()
	await wait(7.0)
	await shot("02_toko_ruang2")
	for app in ["home", "pesan", "dompet", "misi", "kontak", "kalender", "prestasi", "peringkat"]:
		main.phone_app = app
		main.open(main.show_phone)
		await wait(0.3)
		await shot("10_hp_" + app)
	main.close()
	var o3 = Game.spawn_customer()
	o3.job = "kancing"
	Game.accept(o3)
	o3.scores = [95, 95, 95, 95]
	o3.step = 4
	o3.status = "Selesai"
	o3.budget = 500000
	for meth in ["tunai", "qris", "debit"]:
		o3.pay = meth
		main.open(main.show_pay_method.bind(o3.id, 20000))
		await wait(3.6 if meth != "tunai" else 0.3)
		await shot("20_bayar_" + meth)
	main.close()
	main.show_receipt(o3, 20000, "qris", 0)
	await wait(0.6)
	await shot("24_struk")
	main.open(main.show_staff)
	await wait(0.3)
	await shot("30_pegawai")
	main.open(main.show_settings)
	await wait(0.3)
	await shot("31_pengaturan")
	main.open(main.show_upgrades)
	await wait(0.3)
	await shot("32_upgrade")
	get_tree().quit()
