extends Node
# Iklan sinematik (drone view). Rekam:
# xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --write-movie /tmp/p2.avi --fixed-fps 30 --path . res://tests/promo2.tscn
var main
var drone
var clock = 0.0
var shot = null   # {t0,t1,fn}
var shots = []

func wait(sec):
	await get_tree().create_timer(sec).timeout

func mark(n):
	print("MARK %s %.2f" % [n, Engine.get_frames_drawn() / 30.0])

func smooth(u):
	return u * u * (3.0 - 2.0 * u)

func orbit(c, r, h, a0, a1, u):
	var a = lerpf(a0, a1, u)
	return c + Vector3(cos(a) * r, h, sin(a) * r)

func worker_pos(role, nth = 0):
	var k = 0
	for i in Game.s.employees.size():
		if Game.s.employees[i].role == role:
			if k == nth and i < main.shop.workers.size():
				return main.shop.workers[i].position
			k += 1
	return Vector3(0, 0, 0)

func cust_pos(n):
	var ks = main.shop.people.keys()
	if ks.is_empty():
		return Vector3(0, 0, 1)
	return main.shop.people[ks[n % ks.size()]].node.position

# shot = {d: durasi, f: Callable(u) -> [pos, look, fov]}
func run_shot(d, f):
	var t = 0.0
	drone.current = true
	hide_names(main.shop)
	while t < d:
		var u = smooth(clampf(t / d, 0.0, 1.0))
		var r = f.call(u, clampf(t / d, 0.0, 1.0))
		drone.fov = r[2]
		drone.position = r[0]
		drone.look_at(r[1], Vector3.UP)
		await get_tree().process_frame
		t += 1.0 / 30.0

func hide_names(n):
	for c in n.get_children():
		if c is Label3D and c.no_depth_test:
			c.visible = false
		else:
			hide_names(c)

func _ready():
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Engine.set_meta("skip_intro", true)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	drone = Camera3D.new()
	drone.fov = 50.0
	drone.near = 0.05
	main.shop.add_child(drone)
	# --- siapkan toko level 4 yang ramai
	Game.new_game("Normal", "Rani", true)
	main.close()
	Game.s.open = true
	Game.s.level = 4
	Game.s.money = 8400000
	Game.s.rep = 4.5
	for m in ["mesin_listrik", "mesin_obras", "kursi", "lemari", "lampu"]:
		Game.s.inv[m] = 1
	for u in ["lantai", "dinding", "interior"]:
		Game.s.upgrades.append(u)
	for r in ["Penjahit", "Penjahit", "Kasir", "Pemotong Kain", "Petugas Toko"]:
		Game.hire(r)
	var types = Data.CUSTOMERS.keys()
	for i in 7:
		var o = Game.spawn_customer()
		o.type = types[i % types.size()]
		o.patience = 9000
		Game.accept(o)
	var pj = 0
	for i in Game.s.employees.size():
		var e = Game.s.employees[i]
		if e.role == "Penjahit" and pj < Game.s.orders.size():
			Game.s.orders[pj].who = e.name + "#" + str(i)
			Game.s.orders[pj].status = "Sedang dikerjakan"
			pj += 1
	Game.s.orders[5].status = "Selesai"
	main.shop.refresh_player()
	main.show_intro()
	mark("intro")
	await wait(3.6)
	main.close()
	main.ui.visible = false
	var S = main.shop
	# B. pembuka tinggi, turun memutar
	mark("B_establishing")
	await run_shot(5.0, func(u, l): return [orbit(Vector3(0, 0, 0), lerpf(11.5, 7.2, u), lerpf(7.0, 3.6, u), 0.95, 0.5, u), Vector3(-0.5, 0.6, 0.3), lerpf(52.0, 46.0, u)])
	# C. menyusuri deretan mesin jahit, rendah
	mark("C_mesin")
	await run_shot(4.0, func(u, l): return [Vector3(lerpf(2.6, -3.4, u), 1.25, 1.9), Vector3(lerpf(0.6, -2.4, u), 0.75, -0.6), 48.0])
	# D. meja potong, orbit dekat
	mark("D_potong")
	await run_shot(3.5, func(u, l):
		var c = worker_pos("Pemotong Kain") + Vector3(0.1, 0.9, -0.3)
		return [orbit(c, 2.0, 0.7, 0.2, 1.2, u), c, 40.0])
	# E. kasir + pelanggan, dolly masuk
	mark("E_kasir")
	await run_shot(3.5, func(u, l):
		var c = worker_pos("Kasir") + Vector3(0.3, 1.1, 0)
		return [Vector3(lerpf(0.6, -2.0, u), lerpf(1.9, 1.4, u), lerpf(5.2, 3.3, u)), c, lerpf(52.0, 38.0, u)])
	# F. ikuti pemain berjalan ke meja kerja
	S.target = Vector3(1.0, 0, 2.2)
	S.pst = {}
	mark("F_pemain")
	await run_shot(3.4, func(u, l):
		var p = S.player.position + Vector3(0, 1.05, 0)
		return [p + Vector3(2.0, 0.7, 2.2).rotated(Vector3.UP, lerpf(-0.5, 0.6, u)), p, 42.0])
	# G. tiket + mini-game first-person (UI)
	S.cam.current = true
	main.ui.visible = true
	var tk = Game.s.orders[6]
	main.open(main.show_ticket.bind(tk.id))
	mark("G_tiket")
	await wait(1.5)
	main.close()
	var fo = Game.spawn_customer()
	for k in Data.JOBS.keys():
		if Data.JOBS[k].size() <= 7 and Data.JOBS[k][5].has("jahit"):
			fo.job = k
			break
	Game.accept(fo)
	fo.step = Data.JOBS[fo.job][5].find("jahit")
	main.start_step(fo.id)
	mark("G_minigame")
	await wait(0.4)
	var g = null
	for c in main.fs.get_children():
		if c.has_signal("done"):
			g = c
	var t = 0.0
	while t < 3.1:
		await get_tree().process_frame
		t += 1.0 / 30.0
		if g and is_instance_valid(g):
			g.pedal = 0.6
			g.pos = Vector2(340 + t * 130.0, 330 + sin(t * 3.0) * 12.0)
	if g and is_instance_valid(g):
		g.done.emit(96.0)
	mark("H_hasil")
	await wait(2.0)
	main._leave_fullscreen()
	for e in Game.s.employees.duplicate():
		if e.role == "Kasir":
			Game.s.employees.erase(e)
	var po = Game.s.orders[5]
	po.scores = [96, 92, 100, 94]
	po.step = 4
	po.status = "Selesai"
	main.open(main.show_payment.bind(po.id))
	mark("I_harga")
	await wait(2.5)
	main.open(main.show_mart)
	mark("J_mart")
	await wait(3.0)
	for i in 3:
		Game.spawn_dm()
	main.open(main.show_phone)
	mark("K_hp")
	await wait(3.0)
	main.close()
	main.ui.visible = false
	# L. penutup: naik tinggi, menjauh, memutar
	mark("L_finale")
	await run_shot(6.5, func(u, l): return [orbit(Vector3(0, 0, 0.5), lerpf(5.5, 13.5, u), lerpf(1.8, 8.5, u), 0.15, 1.0, u), Vector3(-0.3, lerpf(0.9, 0.2, u), 0.2), lerpf(60.0, 44.0, u)])
	main.ui.visible = true
	main.show_start()
	mark("M_akhir")
	await wait(5.0)
	print("SELESAI")
	get_tree().quit()
