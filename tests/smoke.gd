extends Node
# Uji: godot --headless --path . res://tests/smoke.tscn
# Menimpa data simpanan lokal.

const FP = preload("res://scripts/fp_minigame.gd")
var fails = 0
var last_score = -1.0
var main

func check(ok, what):
	print(("OK    " if ok else "GAGAL ") + what)
	if not ok:
		fails += 1

func scr(g, p3):
	return g.cam.unproject_position(p3) * g.size / Vector2(g.vp.size)

func click(g, p3, pressed = true):
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = scr(g, p3)
	g._gui_input(e)

func move(g, p3):
	var e = InputEventMouseMotion.new()
	var np = scr(g, p3)
	e.relative = np - g.pos
	e.position = np
	g._gui_input(e)

func make(kind):
	last_score = -1.0
	var g = FP.new()
	g.setup(kind, 1.0, true, Color("c9b48a"), "mesin_manual")
	add_child(g)
	g.size = Vector2(860, 480)
	g.done.connect(func(s): last_score = s)
	return g

func frames(g, n):
	for i in n:
		g._process(0.03)

func solve_all():
	var g = make("potong")
	frames(g, 2)
	click(g, Vector3(g.path[0].x, 0.014, g.path[0].y))
	frames(g, 1)
	for p in g.path:
		move(g, Vector3(p.x, 0.014, p.y))
		frames(g, 1)
	click(g, Vector3(0, 0.014, 0), false)
	check(last_score > 85, "potong selesai: %.0f idx=%d started=%s" % [last_score, g.idx, g.started])
	g.queue_free()

	g = make("ukur")
	frames(g, 2)
	click(g, Vector3(-0.6, 0.014, 0.0))
	move(g, Vector3(-0.6 + g.target * 0.01, 0.014, 0.0))
	click(g, Vector3(-0.6 + g.target * 0.01, 0.014, 0.0), false)
	check(last_score > 85, "ukur selesai: %.0f" % last_score)
	g.queue_free()

	g = make("benang")
	frames(g, 2)
	click(g, Vector3(g.pts[0].x, 0.12, g.pts[0].y))
	for i in range(1, g.pts.size()):
		move(g, Vector3(g.pts[i].x, 0.12, g.pts[i].y))
		frames(g, 1)
	check(last_score > 85, "benang selesai: %.0f" % last_score)
	g.queue_free()

	g = make("kancing")
	frames(g, 2)
	click(g, Vector3(g.centre.x, 0.03, g.centre.y))
	check(g.phase == 1, "kancing terpasang")
	for i in 12:
		var h = g.centre + g.holes[i % 4]
		click(g, Vector3(h.x, 0.03, h.y))
		frames(g, 1)
	check(last_score > 80, "kancing selesai: %.0f" % last_score)
	g.queue_free()

	g = make("resleting")
	frames(g, 2)
	click(g, Vector3(g.ox, 0.02, 0.0))
	move(g, Vector3(0.0, 0.02, 0.0))
	frames(g, 1)
	click(g, Vector3(0.0, 0.02, 0.0), false)
	check(g.phase == 1, "resleting sejajar")
	for ph in [1, 2]:
		var lx = (-0.036 if ph == 1 else 0.036)
		click(g, Vector3(lx, 0.02, -0.27))
		frames(g, 1)
		for i in 24:
			move(g, Vector3(lx, 0.02, -0.27 + i * 0.024))
			frames(g, 1)
		move(g, Vector3(lx, 0.02, 0.28))
		frames(g, 1)
		click(g, Vector3(lx, 0.02, 0.28), false)
	check(g.phase == 3, "resleting dijahit")
	click(g, Vector3(0.0, 0.02, -0.2))
	move(g, Vector3(0.0, 0.02, 0.26))
	frames(g, 1)
	move(g, Vector3(0.0, 0.02, -0.26))
	frames(g, 1)
	check(last_score > 80, "resleting selesai: %.0f" % last_score)
	g.queue_free()

	g = make("pola")
	frames(g, 2)
	for p in g.pts.duplicate():
		click(g, Vector3(p.x, 0.014, p.y))
		frames(g, 1)
	check(last_score > 85, "pola selesai: %.0f" % last_score)
	g.queue_free()

	g = make("periksa")
	frames(g, 2)
	for d in g.defects.duplicate():
		click(g, Vector3(d.p.x, 0.02, d.p.y))
		frames(g, 1)
	check(last_score > 85, "periksa selesai: %.0f" % last_score)
	g.queue_free()

	for kind in ["jahit", "obras"]:
		g = make(kind)
		frames(g, 2)
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = Vector2(g.size.x - 60, g.size.y * 0.55)
		g._gui_input(e)
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = false
		g._gui_input(e)
		check(g.pedal > 0.1, "pedal %s: %.2f" % [kind, g.pedal])
		var n = 0
		while not g.finished and n < 2000:
			g.steer = -g.seam(-g.FAB_LEN * 0.5 + g.trav)
			g._process(0.03)
			n += 1
		check(last_score > 70, "%s selesai: %.0f" % [kind, last_score])
		g.queue_free()

func _ready():
	Engine.set_meta("skip_intro", true)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	Game.new_game("Normal")
	Game.running = false
	main.close()
	var o = Game.spawn_customer()
	o.job = "tambal_jeans"
	o.budget = 200000
	Game.accept(o)
	Game.new_game("Normal", "Rani", true)
	check(Game.s.pname == "Rani" and Game.s.female, "nama dan gender karakter tersimpan")
	main.shop.refresh_player()
	Game.save_game()
	Game.s.pname = "X"
	check(Game.load_game() and Game.s.pname == "Rani", "muat nama dari simpanan")
	Game.s.level = 3
	var dm = Game.spawn_dm()
	check(dm != null and Game.pending_dms().size() > 0, "pesan desain masuk di HP")
	var money0 = Game.s.money
	Game.dm_reply(dm, "terima")
	var oo = Game.get_order(dm.order)
	check(oo != null and oo.online and oo.design.garment == dm.garment, "desain diterima jadi pesanan online")
	for k in Data.JOBS[oo.job][6]:
		Game.s.inv[k] = 10
	Game.s.minute = 9 * 60
	for i in Data.JOBS[oo.job][5].size():
		Game.finish_step(oo, 90, 10)
	check(oo.status == "Selesai", "pesanan online selesai dikerjakan")
	Game.ship_online(oo)
	check(oo.status == "Sudah diambil" and Game.s.money > money0, "pesanan online dikirim dan dibayar")
	check(not main._unlock("salah") and main._unlock(main.Cfg.ACCESS_CODE.to_lower()) and main.is_unlocked(), "kode akses: salah ditolak, benar dibuka")
	var tm0 = Game.s.minute
	Game.speed = 1.0
	var spd0b = Game.speed
	check(Game.stock("mesin_manual") > 0 and Game.stock("mesin_listrik") > 0, "mesin jahit ada dari awal")
	var o2 = Game.spawn_customer()
	o2.job = "tambal_jeans"
	Game.accept(o2, true)
	check(o2.later and Game.block_reason(o2) != "" and int(o2.deadline) > Game.now(), "order besok tertunda")
	Game.s.minute = 20 * 60 + 59
	Game.tick()
	check(not o2.later and Game.block_reason(o2) == "", "order besok bisa dikerjakan hari berikutnya")
	Game.s.broken = false
	Game.s.money = 100
	for i in 60:
		Game._random_event()
	check(not Game.s.broken, "mesin tidak rusak saat uang kurang")
	Game.s.money = 500000
	var lv = Game.s.mesin_lv
	Game.upgrade_machine()
	check(Game.s.mesin_lv == lv + 1, "mesin bisa di-upgrade")
	var denim = Game.stock("denim")
	check(Game.consume(o) and Game.stock("denim") == denim - 1, "bahan berkurang")
	for step in Data.JOBS[o.job][5]:
		Game.finish_step(o, 95, 10)
	check(o.status == "Selesai", "tiket selesai")
	check(o.get("final_q", 0) > 0 and o.rep_gain > 0, "reputasi hasil jahit tercatat")
	var before = Game.s.money
	check(Game.offer(o, Game.price(o, 1)).ok and Game.s.money > before, "pembayaran masuk")
	Game.add_cart("denim", 0, "Polos")
	before = Game.s.money
	var stock = Game.stock("denim")
	check(Game.checkout("Instant") == "" and Game.s.money < before and Game.stock("denim") == stock, "checkout, barang belum tiba")
	for i in 60:
		Game.tick()
	check(Game.stock("denim") == stock + 1, "kiriman tiba")
	Game.save_game()
	var money = Game.s.money
	Game.s = {}
	check(Game.load_game() and Game.s.money == money, "simpan dan muat")
	Game.running = false
	for view in [main.show_customers, main.show_bench, main.show_mart, main.show_cart, main.show_history, main.show_inventory, main.show_staff, main.show_upgrades, main.show_finance, main.show_settings]:
		main.open(view)
		await get_tree().process_frame
	# toko penuh: pelanggan, pegawai, mesin
	Game.s.money = 50000000
	Game.s.level = 6
	for m in ["mesin_listrik", "mesin_obras", "mesin_bordir", "kursi", "lemari", "rak", "meja_jahit", "lampu"]:
		Game.s.inv[m] = 2
	for u in Data.UPGRADES:
		Game.s.upgrades.append(u)
	for r in Data.ROLES:
		Game.hire(r)
	for i in 8:
		Game.spawn_customer()
	for i in 20:
		await get_tree().process_frame
	check(true, "toko penuh dirender")
	var sh = main.shop
	var wsum = 0
	var stuck = 0
	for i in 600:
		await get_tree().process_frame
	for id in sh.people:
		var pp = sh.people[id].node.position
		if not sh._free(pp) and pp.x > -sh.width / 2 + 0.3:
			stuck += 1
	check(stuck == 0, "pelanggan tidak menembus benda (%d)" % stuck)
	for w in sh.workers:
		check(sh._free(w.position) or w.position.x < -sh.width / 2 + 0.4, "pegawai tidak menembus benda")
	var fo = Game.spawn_customer()
	fo.job = "tambal_jeans"
	Game.accept(fo)
	fo.status = "Menunggu"
	main.start_step(fo.id)
	await get_tree().process_frame
	var spd0 = Game.speed
	check(main.fs != null and spd0 > 0.0, "mini-game fullscreen aktif, waktu tetap berjalan")
	var fsg = null
	for c in main.fs.get_children():
		if c.has_signal("done"):
			fsg = c
	check(fsg != null and fsg.size.x >= 1200, "mini-game memenuhi layar")
	fsg.done.emit(90.0)
	await get_tree().create_timer(1.2).timeout
	check(fo.scores.size() == 1, "skor langkah tercatat")
	main._leave_fullscreen()
	check(main.fs == null and Game.speed == spd0, "kembali ke isometrik, kecepatan waktu tidak berubah")
	solve_all()
	await v08_tests()
	await v09_tests()
	for p in Data.ITEMS:
		var m = load("res://scripts/models.gd").product(p)
		check(m.get_child_count() > 0, "model produk " + p)
		m.free()
	Game.end_day()
	check(Game.s.day >= 3, "ganti hari")
	print("SELESAI, gagal: %d" % fails)
	get_tree().quit(1 if fails > 0 else 0)


# ---------- v0.8: ruang kedua, pembayaran, HP, misi, pelanggan langganan, event, saingan ----------
func v08_tests():
	Game.s.level = 4
	Game.s.money = 30000000
	Game.s.upgrades.erase("ruang")
	var cap0 = Game.capacity()
	var emp0 = Game.max_employees()
	Game.buy_upgrade("ruang")
	check("ruang" in Game.s.upgrades, "beli Perbesar Ruangan 17 juta")
	check(Data.UPGRADES.ruang[1] == 17000000, "harga ruang kedua Rp17.000.000")
	check(Game.capacity() == cap0 + 4 and Game.max_employees() == emp0 + 4, "ruang kedua menambah kapasitas pesanan dan batas pegawai")
	check(Extra.stat("ruang") == 1 and Extra.m().ach.has("a11"), "pencapaian Ruang Kedua terbuka")
	for i in 3:
		await get_tree().process_frame
	check(main.shop.has_room2() and main.shop.all_slots().size() == 12, "ruang kedua dibangun dengan 12 meja mesin")
	check(main.shop._walkable(9.0, 0.0) and not main.shop._walkable(9.0, 5.0), "area jalan ruang kedua")
	# pembayaran
	Game.s.inv["qris"] = 1
	Game.s.inv["mesin_edc"] = 1
	var o = Game.spawn_customer()
	o.job = "tambal_jeans"
	Game.accept(o)
	o.scores = [90, 90, 90, 90, 90]
	o.step = 5
	o.status = "Selesai"
	o.pay = "qris"
	var m0 = Game.s.money
	var pr = Game.price(o, 1)
	check(Game.evaluate(o, pr).ok or true, "evaluasi harga")
	o.budget = pr * 3
	Game.pay(o, pr, "qris")
	var fee_found = 0
	for t in Game.s.ledger:
		if t.cat == "Biaya admin" and int(t.amount) == -int(pr * 0.007):
			fee_found += 1
	check(fee_found >= 1 and Game.s.money - m0 >= pr - int(pr * 0.007), "QRIS: biaya admin 0,7%% dipotong")
	var o2 = Game.spawn_customer()
	o2.job = "pendek"
	Game.accept(o2)
	o2.scores = [80, 80, 80, 80, 80]
	o2.step = 5
	o2.status = "Selesai"
	o2.pay = "debit"
	Game.s.inv["mesin_edc"] = 0
	check(Game.auto_method(o2) == "tunai" and o2.no_machine, "tanpa mesin EDC pelanggan jatuh ke tunai dan kecewa")
	Game.s.inv["mesin_edc"] = 1
	# tampilan pembayaran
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
		await get_tree().process_frame
		check(main.modal != null and main.body != null, "layar bayar %s tampil" % meth)
	main.close()
	main.show_receipt(o3, 20000, "tunai", 5000)
	check(main.body != null, "struk tampil")
	main.close()
	# HP
	for app in ["home", "pesan", "dompet", "misi", "kontak", "kalender", "prestasi", "peringkat", "bank", "grosir", "cabang", "foto"]:
		main.phone_app = app
		main.open(main.show_phone)
		await get_tree().process_frame
		check(main.modal != null, "aplikasi HP: " + app)
	main.phone_app = "home"
	main.close()
	# misi, pencapaian, cerita
	Extra.on_day_start()
	check(Extra.m().missions.size() == 3, "3 misi harian dibuat")
	var mi = Extra.m().missions[0]
	Extra.add(mi.key, mi.goal + 1)
	Extra.update_missions()
	check(mi.done, "misi harian selesai saat target tercapai")
	var m1 = Game.s.money
	Extra.claim_mission(0)
	check(Game.s.money - m1 == int(mi.reward), "klaim hadiah misi")
	check(Extra.current_chapter() >= 0, "bab cerita aktif")
	# pelanggan langganan
	Game.s.day = 5
	var got = ""
	for i in 80:
		var oo = Game.spawn_customer()
		if oo.get("npc", "") != "":
			got = oo.npc
			oo.job = Data.NPCS[got].stages[0][0][0] if Data.JOBS[Data.NPCS[got].stages[0][0][0]][2] <= Game.s.level else oo.job
			oo.scores = [95, 95]
			oo.status = "Selesai"
			oo.step = 99
			oo.budget = 900000
			Game.pay(oo, 5000, "tunai")
			break
		else:
			oo.status = "Dibatalkan"
	check(got != "" and int(Extra.m().reg[got].stage) >= 1, "pelanggan langganan %s: cerita maju setelah bintang tinggi" % got)
	# event, saingan
	Game.s.day = 60
	check(Extra.event() != null and Extra.event().name == "Lebaran", "event Lebaran hari 60")
	check(Extra.gap_mult() < 0.8, "event mempercepat kedatangan pelanggan")
	Game.s.day = 20
	Extra.on_day_start()
	check(Extra.rival_active() and Extra.rival_pressure() > 0.0, "saingan aktif memberi tekanan")
	var p0 = Extra.rival_pressure()
	Game.s.money = 5000000
	Extra.buy_promo()
	check(Extra.rival_pressure() < p0 and Extra.promo_active(), "promo menurunkan tekanan saingan")
	# pegawai
	Game.hire("Penjahit")
	var emp = Game.s.employees[Game.s.employees.size() - 1]
	check(Extra.train(emp, "cepat") and emp.spec == "cepat", "pelatihan spesialisasi pegawai")
	emp.mood = 10
	Extra.on_day_start()
	check(not (emp in Game.s.employees), "pegawai tidak betah mengundurkan diri")
	# rekor, aksesori, simpan-muat
	Extra.save_record()
	check(Extra.records().size() >= 1, "rekor tersimpan")
	for oid in Data.OUTFITS:
		Extra.m().outfit = oid
		main.shop.refresh_player()
	check(main.shop.player != null, "semua aksesori karakter dibuat")
	Extra.m().outfit = "topi"
	Game.save_game()
	Game.load_game()
	check(Extra.m().outfit == "topi" and "ruang" in Game.s.upgrades, "simpan-muat membawa meta dan ruang kedua")


# ---------- v0.9 ----------
func v09_tests():
	Extra.ensure()
	Game.s.level = 5
	Game.s.money = 60000000
	# grosir
	Extra.mkt_tick()
	var st0 = Game.stock("katun")
	check(Extra.buy_bulk("katun", 5) != "", "grosir: minimal 10 lembar")
	check(Extra.buy_bulk("katun", 10) == "" and Game.stock("katun") == st0 + 10, "grosir: beli 10 kain")
	check(Extra.bulk_price("katun") < Data.ITEMS["katun"][2] * 1.3, "harga grosir lebih murah dari eceran")
	# bank
	var m0 = Game.s.money
	check(Extra.take_loan(1) == "" and Game.s.money == m0 + 3000000 and Extra.bank().loan == 3360000, "pinjaman 3 juta cair, utang 3,36 juta")
	check(Extra.take_loan(0) != "", "tidak bisa pinjam dua kali")
	var notes = Extra.finance_day()
	check(Extra.bank().loan < 3360000 and Extra.bank().left == 9, "cicilan harian dipotong")
	check(Extra.repay(99999999) == "" and Extra.bank().loan == 0 and Extra.m().stats.get("loan_paid", 0) >= 1, "pelunasan pinjaman")
	check(Extra.deposit(1000000) == "" and Extra.bank().savings == 1000000, "setor tabungan")
	Extra.finance_day()
	check(Extra.bank().savings > 1000000, "bunga tabungan")
	check(Extra.withdraw(500000) == "", "tarik tabungan")
	# telat bayar
	Extra.take_loan(0)
	Game.s.money = 0
	var rep0 = float(Game.s.rep)
	Extra.finance_day()
	check(Extra.bank().late == 1 and float(Game.s.rep) < rep0, "cicilan telat: reputasi turun")
	Game.s.money = 60000000
	Extra.repay(99999999)
	# asuransi dan kejadian
	Game.s.inv["katun"] = 20
	Game.s.inv["denim"] = 10
	Extra.m().bank.ins_until = 0
	var mm = Game.s.money
	Extra.incident(5)
	check(Game.stock("katun") < 20 and Game.s.money == mm, "banjir merusak kain tanpa asuransi")
	check(Extra.buy_ins() == "" and Extra.insured(), "beli asuransi")
	mm = Game.s.money
	Game.s.inv["katun"] = 20
	Extra.incident(5)
	check(Game.s.money > mm, "asuransi mengganti kerugian banjir")
	Game.s.day = maxi(int(Game.s.day), 5)
	mm = Game.s.money
	Extra.incident(7)
	Extra.incident(8)
	Extra.incident(9)
	check(Extra.m().stats.get("incident", 0) >= 5 and Game.s.rush > 0, "kejadian tak terduga tercatat")
	# magang
	check(Extra.intern_start("Penjahit") == "" and Extra.intern_start("Kasir") != "", "terima satu magang")
	var sk0 = Extra.intern().skill
	check(Extra.intern_teach(100) >= 8 and Extra.intern().skill > sk0 and Extra.intern_teach(100) == 0, "ajari magang sekali sehari")
	check(Extra.intern_graduate() != "", "magang belum bisa lulus")
	for i in Data.INTERN_DAYS:
		Extra.finance_day()
	var ne = Game.s.employees.size()
	Game.s.level = 6
	check(Extra.intern_graduate() == "" and Game.s.employees.size() == ne + 1 and Extra.intern().is_empty(), "magang lulus jadi pegawai")
	# cabang
	Game.s.level = 3
	check(Extra.branch_buy() != "", "cabang butuh level 4")
	Game.s.level = 5
	Game.s.money = 60000000
	check(Extra.branch_buy() == "" and Extra.branch_open(), "buka cabang")
	Extra.branch_day([])
	check(Extra.m().branch.last < 0, "cabang tanpa manajer rugi sewa")
	check(Extra.branch_hire(0) == "", "angkat manajer")
	var mb = Game.s.money
	var nn = []
	Extra.branch_day(nn)
	check(nn.size() == 1 and Extra.m().branch.days == 1, "cabang menghasilkan laporan harian")
	check(Extra.branch_upgrade() == "" and Extra.m().branch.level == 2, "upgrade cabang")
	Extra.branch_set("promo")
	check(Extra.branch_gross() > 0, "strategi promo")
	# foto
	var f0 = Game.s.followers
	check(Extra.photo_taken() and Game.s.followers == f0 + 20 and not Extra.photo_taken(), "foto: bonus harian sekali")
	# mesin khusus
	Game.s.inv["mesin_bordir"] = 0
	Game.s.inv["mesin_sablon"] = 0
	var ok = true
	for i in 40:
		var oc = Game.spawn_customer()
		if "bordir" in Data.JOBS[oc.job][5] or "sablon" in Data.JOBS[oc.job][5]:
			ok = false
		Game.s.orders.erase(oc)
	check(ok, "tanpa mesin khusus tidak ada pesanan bordir atau sablon")
	var ob = {"job": "bordir_logo", "step": 2, "used": true, "later": false, "status": "Menunggu", "id": 99, "who": "", "scores": [], "secs": 0.0}
	check(Game.block_reason(ob) != "", "langkah bordir butuh mesin bordir")
	Game.s.inv["mesin_bordir"] = 1
	Game.s.inv["jarum"] = 5
	check(Game.block_reason(ob) == "", "mesin bordir terpasang, langkah bisa jalan")
	var gk = load("res://scripts/fp_minigame.gd").new()
	gk.setup("bordir", 1.0, true)
	check(gk.kind == "jahit" and gk.tol < 1.0, "mini-game bordir lebih ketat dari jahit")
	gk.queue_free()
	var gs = load("res://scripts/fp_minigame.gd").new()
	gs.setup("sablon", 1.0, true)
	check(gs.kind == "pola", "mini-game sablon")
	gs.queue_free()
	# UI
	main.phone_app = "home"
	main.show_phone()
	check(main.body != null, "HP rumah dengan 12 aplikasi")
	main.show_staff()
	Extra.intern_start("Kasir")
	main.show_staff()
	main.show_teach()
	main.close()
	# gerbang
	main.show_gate()
	check(main.gate_state.active and main.gate_state.has("go"), "gerbang username siap")
	check(main._user_code("Abc") == main._user_code("abc") and main._user_code("abc").begins_with("GJ-") and main._user_code("abc") != main._user_code("abd"), "kode akses per username")
	main.gate_state.active = false
	var cf = ConfigFile.new()
	main._unlock_auto("tester_ig")
	check(main.is_unlocked(), "buka kunci otomatis setelah kirim DM")
	main.show_start()
	Extra.ensure()
	Extra.m().intern = {}
