extends Node
# Simulasi keseimbangan tanpa tampilan: bot memainkan beberapa hari dengan 2 tingkat keahlian.
# godot --headless --path . res://tests/balance.tscn

var cancels = 0
var busy = 0
var DAYS = 50
var skill_mean = 70.0
var skill_sd = 14.0

var reasons = {}
func _on_notify(t):
	if "membatalkan" in t or "bosan" in t or "pergi" in t or "berhenti" in t:
		cancels += 1
		var k = "deadline" if "membatalkan" in t else ("bosan" if "bosan" in t else "lain")
		reasons[k] = int(reasons.get(k, 0)) + 1

func buy_missing(o):
	var need = Data.JOBS[o.job][6]
	for k in need:
		var miss = need[k] - Game.stock(k)
		if miss > 0:
			var cost = int(Data.ITEMS[k][2] * miss * 1.05)
			if Game.s.money >= cost:
				Game.money(-cost, "Bahan & alat", Data.ITEMS[k][0])
				Game.s.inv[k] = Game.stock(k) + miss + 2
	if Game.stock("jarum") < 3 and Game.s.money > 20000:
		Game.money(-10000, "Bahan & alat", "jarum")
		Game.s.inv["jarum"] = Game.stock("jarum") + 5

func act():
	var s = Game.s
	for o in s.orders.duplicate():
		if o.status == "Baru":
			var sew = s.employees.filter(func(e): return e.role == "Penjahit").size()
			if Game.active_orders().filter(func(x): return x.status != "Baru").size() < 2 + 2 * sew + (1 if int(s.level) < 3 else 0):
				Game.accept(o)
	# pegawai: tugaskan pesanan ke penjahit yang menganggur
	for i in s.employees.size():
		var e = s.employees[i]
		if e.role != "Penjahit":
			continue
		var has = s.orders.any(func(o): return o.who == e.name + "#" + str(i) and o.status in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"])
		if not has:
			for o in s.orders:
				if o.status in ["Menunggu", "Menunggu bahan"] and o.who == "" and not o.get("online", false) and not o.get("later", false):
					buy_missing(o)
					Game.assign(o, i)
					break
	# pemain mengerjakan satu langkah lalu sibuk beberapa menit
	if busy > 0:
		busy -= 1
	else:
		for o in s.orders:
			if o.status in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"] and o.who == "" and not o.get("later", false):
				buy_missing(o)
				if Game.block_reason(o) == "" and Game.consume(o):
					var sc = clampf(randfn(skill_mean, skill_sd), 20, 100)
					Game.finish_step(o, sc, 25)
					busy = 40
					break
	for o in s.orders.duplicate():
		if o.status in ["Selesai", "Menunggu pembayaran"]:
			if o.get("online", false):
				Game.ship_online(o)
			else:
				var tries = [Game.price(o, 1), Game.price(o, 0), int(Game.price(o, 0) * 0.8 / 500) * 500, int(Game.price(o, 0) * 0.65 / 500) * 500]
				for amt in tries:
					if Game.offer(o, amt).ok:
						break
	# DM
	for d in s.dms:
		if d.status == "baru" and s.money > 100000 and Game.active_orders().size() < 3 + s.employees.size():
			Game.dm_reply(d, "terima")
	# investasi
	if s.money > 3000000 and s.employees.size() < Game.max_employees() and s.employees.size() < 6:
		Game.hire("Penjahit")
	if s.employees.size() < 2 and s.money > 400000:
		Game.hire("Penjahit")
	if not _has(s, "Kasir") and s.money > 800000 and s.employees.size() < Game.max_employees():
		Game.hire("Kasir")
	if Game.stock("qris") < 1 and s.money > 600000:
		Game.money(-120000, "Bahan & alat", "qris")
		s.inv["qris"] = 1
	if Game.stock("mesin_edc") < 1 and s.money > 3000000:
		Game.money(-950000, "Bahan & alat", "edc")
		s.inv["mesin_edc"] = 1
	if s.broken and s.money >= Game.repair_cost():
		Game.repair()
	Game.level_up()
	if s.money > 25000000 and not ("ruang" in s.upgrades) and s.level >= 3:
		Game.buy_upgrade("ruang")

func _has(s, role):
	return s.employees.any(func(e): return e.role == role)

func run(diff, mean, sd, label):
	skill_mean = mean
	skill_sd = sd
	cancels = 0
	busy = 0
	seed(12345)
	Game.new_game(diff, "Bot", true)
	Game.s.open = true
	var day = 1
	var out = []
	var guard = 0
	while int(Game.s.day) <= DAYS and guard < 40000:
		guard += 1
		if not Game.s.open and Game.s.minute >= 8 * 60 and Game.s.minute < 20 * 60:
			Game.s.open = true
		act()
		Game.tick()
		if int(Game.s.day) != day:
			day = int(Game.s.day)
			Game.s.open = true
			if day in [7, 14, 21, 30, 40, 50]:
				out.append("h%d: uang %s lv%d rep%.1f selesai %d batal %d pegawai %d" % [day, Game.rp(Game.s.money), int(Game.s.level), float(Game.s.rep), int(Game.s.done), cancels, Game.s.employees.size()])
	print("== %s / %s (skill %d±%d) ==" % [diff, label, mean, sd])
	for l in out:
		print("  " + l)
	print("  alasan batal: ", reasons)
	reasons = {}
	var ach = Extra.m().ach.size()
	print("  pencapaian %d | tip %s | pesanan ruang kedua: %s" % [ach, Game.rp(Extra.m().tips), "ya" if "ruang" in Game.s.upgrades else "belum"])

func _ready():
	Game.notify.connect(_on_notify)
	var only = OS.get_environment("BAL")
	if only == "cepat":
		run("Normal", 70.0, 14.0, "pemain biasa")
	else:
		run("Mudah", 70.0, 14.0, "pemain biasa")
		run("Normal", 70.0, 14.0, "pemain biasa")
		run("Hard", 70.0, 14.0, "pemain biasa")
		run("Normal", 92.0, 6.0, "pemain mahir")
	get_tree().quit()
