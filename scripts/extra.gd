extends Node
# Sistem tambahan: pelanggan langganan, event musiman, misi, pencapaian, saingan, skill pegawai, rekor.

const REKOR_FILE = "user://rekor.cfg"

func m():
	if not Game.s.has("meta"):
		ensure()
	return Game.s.meta

func ensure():
	var s = Game.s
	if s.is_empty():
		return
	if not s.has("meta"):
		s["meta"] = {}
	var d = s.meta
	for k in [["ach", {}], ["stats", {}], ["missions", []], ["mday", 0], ["chapters", {}], ["reg", {}], ["outfit", "polos"],
			["outfits", ["polos"]], ["rival", {}], ["promo_day", 0], ["rival_days", 0], ["event_seen", ""], ["tips", 0], ["recorded", false],
			["bank", {"loan": 0, "daily": 0, "left": 0, "late": 0, "savings": 0, "ins_until": 0}], ["mkt", {}], ["mkt_prev", {}], ["intern", {}], ["branch", {}], ["photo_day", 0], ["news", ""]]:
		if not d.has(k[0]):
			d[k[0]] = k[1]
	for e in s.get("employees", []):
		if not e.has("spec"):
			e["spec"] = ""
		if not e.has("mood"):
			e["mood"] = 80
	for o in s.get("orders", []):
		if not o.has("pay"):
			o["pay"] = pick_pay(o.get("type", ""))

# ---------- statistik ----------
func stat(k):
	var s = Game.s
	match k:
		"level":
			return int(s.level)
		"rep":
			return float(s.rep)
		"ruang":
			return 1 if "ruang" in s.upgrades else 0
		"story":
			var n = 0
			for id in m().reg:
				if int(m().reg[id].get("stage", 0)) >= 3:
					n += 1
			return n
	return float(m().stats.get(k, 0))

func add(k, n = 1):
	if Game.s.is_empty():
		return
	m().stats[k] = float(m().stats.get(k, 0)) + n
	_check_ach()

func _check_ach():
	for id in Data.ACHIEVEMENTS:
		if m().ach.has(id):
			continue
		var a = Data.ACHIEVEMENTS[id]
		if stat(a[2]) >= a[3]:
			m().ach[id] = int(Game.s.day)
			Game.notify.emit("Pencapaian: %s!" % a[0])
			Sfx.play("notif")
	for oid in Data.OUTFITS:
		var ou = Data.OUTFITS[oid]
		if oid in m().outfits or ou[2] == "":
			continue
		if stat(ou[2]) >= ou[3]:
			m().outfits.append(oid)
			Game.notify.emit("Aksesori baru terbuka: %s" % ou[0])

# ---------- pembayaran ----------
func pick_pay(type):
	var w = Data.PAY_WEIGHTS.get(type, Data.PAY_WEIGHTS["default"])
	var total = 0
	for k in w:
		total += w[k]
	var r = randi() % total
	for k in w:
		if r < w[k]:
			return k
		r -= w[k]
	return "tunai"

func has_pay(method):
	match method:
		"qris":
			return Game.stock("qris") > 0
		"debit":
			return Game.stock("mesin_edc") > 0
	return true

# ---------- event musiman ----------
func day_of_year():
	return (int(Game.s.day) - 1) % Data.YEAR_DAYS + 1

func event():
	var d = day_of_year()
	for e in Data.EVENTS:
		if d >= e.from and d <= e.to:
			return e
	return null

func next_event():
	var d = day_of_year()
	var best = null
	var bd = 999
	for e in Data.EVENTS:
		var dd = (e.from - d + Data.YEAR_DAYS) % Data.YEAR_DAYS
		if dd < bd and not (d >= e.from and d <= e.to):
			bd = dd
			best = e
	return [best, bd]

# ---------- saingan ----------
func rival_active():
	return int(Game.s.level) >= 2 and int(Game.s.day) >= 8

func promo_active():
	return int(m().promo_day) == int(Game.s.day)

func buy_promo():
	if Game.s.money < 150000 or promo_active():
		return false
	Game.money(-150000, "Promosi", "Promo & iklan IG")
	m().promo_day = int(Game.s.day)
	Game.notify.emit("Promo hari ini aktif: pelanggan lebih banyak.")
	Game.changed.emit()
	return true

func trained_count():
	var n = 0
	for e in Game.s.employees:
		if str(e.get("spec", "")) != "":
			n += 1
	return n

func rival_pressure():
	if not rival_active():
		return 0.0
	var r = m().rival
	var power = float(r.get("power", 0.2))
	var counter = 0.0
	if float(Game.s.rep) >= float(r.get("rep", 3.5)) + 0.3:
		counter += 0.35
	if promo_active():
		counter += 0.3
	if trained_count() > 0:
		counter += 0.15
	if "interior" in Game.s.upgrades:
		counter += 0.1
	return power * (1.0 - minf(counter, 0.9))

# pengali jarak antar pelanggan (lebih besar = lebih sepi)
func gap_mult():
	var f = 1.0
	var ev = event()
	if ev != null:
		f /= float(ev.spawn)
	if promo_active():
		f /= 1.25
	f *= 1.0 + rival_pressure()
	return f

func budget_mult():
	var ev = event()
	return float(ev.budget) if ev != null else 1.0

# ---------- pelanggan langganan ----------
func npc_active(id):
	for o in Game.s.orders:
		if o.get("npc", "") == id and o.status not in ["Sudah diambil", "Dibatalkan"]:
			return true
	return false

func on_spawn(o):
	o["pay"] = pick_pay(o.type)
	var lvl = int(Game.s.level)
	var ev = event()
	if ev != null and randf() < 0.45:
		var cand = ev.bias.filter(func(k): return Data.JOBS.has(k) and Data.JOBS[k][2] <= lvl and Data.JOBS[k].size() <= 7)
		if Game.has_machine("mesin_obras") == false:
			cand = cand.filter(func(k): return "obras" not in Data.JOBS[k][5])
		if not cand.is_empty():
			var job = cand.pick_random()
			o.job = job
			o.hours = (6 if o.type == "Pelanggan Terburu-buru" else 12) + Data.JOBS[job][4] * 4
	if int(Game.s.day) < 2 or randf() > 0.3:
		return
	var ids = []
	for id in Data.NPCS:
		var n = Data.NPCS[id]
		if lvl >= int(n.get("min_level", 1)) and not npc_active(id) and int(m().reg.get(id, {}).get("stage", 0)) < 3:
			ids.append(id)
	if ids.is_empty():
		return
	var id = ids.pick_random()
	var n = Data.NPCS[id]
	var reg = m().reg.get(id, {"stage": 0, "love": 0, "visits": 0})
	var stage = n.stages[int(reg.stage)]
	var jobs = stage[0].filter(func(k): return Data.JOBS[k][2] <= lvl and Data.JOBS[k].size() <= 7)
	if not Game.has_machine("mesin_obras"):
		jobs = jobs.filter(func(k): return "obras" not in Data.JOBS[k][5])
	if jobs.is_empty():
		return
	o.npc = id
	o.name = n.name
	o.type = n.type
	o.job = jobs[0]
	o.hours = 12 + Data.JOBS[o.job][4] * 4
	o.story = stage[1]
	o.budget = int(o.budget * (1.0 + 0.08 * int(reg.love)) / 500) * 500
	o.patience = float(o.patience) * (1.0 + 0.1 * int(reg.love))
	o.pay = pick_pay(o.type)
	Game.notify.emit("%s datang ke toko." % n.name)

# ---------- setelah pembayaran ----------
func on_paid(o, amount, stars, method):
	add("done")
	add("earned", amount)
	add(method)
	if stars >= 5:
		add("stars5")
	if Game.quality(o) >= 98:
		add("perfect")
	if Game.price(o, 2) <= amount and amount > Game.price(o, 1):
		add("mahal")
	var id = str(o.get("npc", ""))
	if id != "":
		_story_step(id, o, stars, amount)
	if str(o.get("npc", "")) == "" and stars >= 4 and randf() < 0.18:
		var tip = [5000, 10000, 20000].pick_random()
		Game.money(tip, "Tip", "Tip dari %s" % o.name)
		m().tips += tip
		Game.notify.emit("%s memberi tip %s." % [o.name, Game.rp(tip)])

func _story_step(id, o, stars, amount):
	var reg = m().reg.get(id, {"stage": 0, "love": 0, "visits": 0})
	reg.visits = int(reg.visits) + 1
	if stars >= 4:
		var n = Data.NPCS[id]
		var st = int(reg.stage)
		reg.love = mini(5, int(reg.love) + 1)
		Game.notify.emit(n.stages[st][2])
		match st:
			1:
				var tip = [0, 50000, 75000, 25000, 30000, 100000, 200000][["", "rini", "budi", "siti", "raka", "joko", "laras"].find(id)]
				if tip > 0:
					Game.money(tip, "Tip", "Tip dari " + n.name)
					m().tips += tip
			2:
				match id:
					"siti", "raka":
						Game.s.followers = int(Game.s.get("followers", 50)) + 40
					_:
						Game.rate(0.1)
		reg.stage = st + 1
		if int(reg.stage) >= 3:
			add("story", 0)
	else:
		reg.love = maxi(0, int(reg.love) - 1)
	m().reg[id] = reg
	_check_ach()

# ---------- hari ----------
func on_day_start():
	var s = Game.s
	var d = m()
	# misi harian
	var list = []
	var pool = Data.MISSION_POOL.duplicate()
	pool.shuffle()
	var lvl = int(s.level)
	for mi in pool:
		if list.size() >= 3:
			break
		if mi[1] in ["online"] and lvl < 2:
			continue
		if mi[1] == "debit" and Game.stock("mesin_edc") < 1:
			continue
		if mi[1] == "qris" and Game.stock("qris") < 1:
			continue
		if mi[1] == "bulk" and lvl < 2:
			continue
		var goal = mi[2].pick_random()
		list.append({"text": mi[0] % goal, "key": mi[1], "goal": goal, "base": stat(mi[1]), "reward": mi[3], "done": false, "claimed": false})
	d.missions = list
	d.mday = int(s.day)
	# event
	var ev = event()
	if ev != null and d.event_seen != ev.name:
		d.event_seen = ev.name
		Game.notify.emit("Event: %s! %s" % [ev.name, ev.tip])
	# saingan
	if rival_active():
		var r = d.rival
		if r.is_empty():
			d.rival = {"name": "Konveksi Maju Jaya", "power": 0.25, "rep": 3.6, "news": "Konveksi Maju Jaya baru buka di dekat tokomu.", "since": int(s.day)}
			Game.notify.emit(d.rival.news)
		elif (int(s.day) - int(r.since)) % 7 == 0:
			r.power = clampf(float(r.power) + randf_range(-0.05, 0.1), 0.1, 0.45)
			r.rep = clampf(float(r.rep) + randf_range(-0.05, 0.12), 3.4, 4.7)
			var news = ["%s memasang diskon besar-besaran." % r.name, "%s menambah mesin baru." % r.name, "%s merekrut penjahit berpengalaman." % r.name]
			r.news = news.pick_random()
			Game.notify.emit(r.news)
		add("rival_days", 1 if rival_pressure() < float(d.rival.power) * 0.6 else 0)
	# suasana pegawai
	for e in s.employees.duplicate():
		e.mood = int(e.get("mood", 80)) - 4
		if int(e.mood) < 35 and int(e.mood) >= 15:
			Game.notify.emit("%s mulai tidak betah. Beri bonus atau latih." % e.name)
		if int(e.mood) < 15:
			s.employees.erase(e)
			for o in s.orders:
				if str(o.who).begins_with(e.name + "#"):
					o.who = ""
			Game.notify.emit("%s mengundurkan diri." % e.name)
	_check_ach()

func on_day_end():
	save_record()

func update_missions():
	for mi in m().missions:
		if not mi.done and stat(mi.key) - float(mi.base) >= float(mi.goal):
			mi.done = true
			Game.notify.emit("Misi selesai: %s. Klaim di HP." % mi.text)
			Sfx.play("notif")

func claim_mission(i):
	var mi = m().missions[i]
	if not mi.done or mi.claimed:
		return
	mi.claimed = true
	Game.money(int(mi.reward), "Misi", mi.text)
	add("missions")
	Game.changed.emit()

func chapter_progress(i):
	var c = Data.CHAPTERS[i]
	return minf(1.0, stat(c[2]) / float(c[3]))

func chapter_done(i):
	return chapter_progress(i) >= 1.0

func claim_chapter(i):
	var c = Data.CHAPTERS[i]
	if m().chapters.has(str(i)) or not chapter_done(i):
		return
	m().chapters[str(i)] = true
	Game.money(int(c[4]), "Misi Cerita", c[0])
	Game.s.rep = minf(5.0, float(Game.s.rep) + float(c[5]))
	Game.changed.emit()

func current_chapter():
	for i in Data.CHAPTERS.size():
		if not m().chapters.has(str(i)):
			return i
	return -1

# ---------- pegawai ----------
func train(e, spec):
	var sp = Data.SPECS[spec]
	if str(e.get("spec", "")) != "" or Game.s.money < sp[2] or e.role != sp[3]:
		return false
	Game.money(-int(sp[2]), "Pelatihan", "%s: %s" % [e.name, sp[0]])
	e.spec = spec
	e.skill = mini(100, int(e.skill) + 5)
	e.mood = mini(100, int(e.get("mood", 80)) + 20)
	Game.changed.emit()
	return true

func bonus(e):
	if Game.s.money < 50000:
		return false
	Game.money(-50000, "Bonus", "Bonus untuk %s" % e.name)
	e.mood = mini(100, int(e.get("mood", 80)) + 25)
	Game.changed.emit()
	return true

func spec_of(e):
	return str(e.get("spec", ""))

# ---------- rekor ----------
func score():
	var s = Game.s
	return int(s.money) + int(m().bank.savings) - int(m().bank.loan) + (int(Data.BRANCH_PRICE * 0.6) if branch_open() else 0) + int(s.done) * 1500 + int(float(s.rep) * 10000) + int(s.level) * 20000 + int(s.day) * 500

func save_record():
	var cf = ConfigFile.new()
	cf.load(REKOR_FILE)
	var list = cf.get_value("rekor", "list", [])
	var diff = str(Game.s.diff)
	var nm = str(Game.s.get("pname", "Pemain"))
	var found = false
	for r in list:
		if r.name == nm and r.diff == diff:
			if score() > int(r.score):
				r.score = score()
				r.day = int(Game.s.day)
				r.level = int(Game.s.level)
			found = true
	if not found:
		list.append({"name": nm, "diff": diff, "score": score(), "day": int(Game.s.day), "level": int(Game.s.level)})
	list.sort_custom(func(a, b): return int(a.score) > int(b.score))
	cf.set_value("rekor", "list", list.slice(0, 10))
	cf.save(REKOR_FILE)

func records():
	var cf = ConfigFile.new()
	cf.load(REKOR_FILE)
	return cf.get_value("rekor", "list", [])

func share_text():
	return "Aku main GASS JAHIT! Skor %s, level %d, %d hari. Ayo main juga, follow %s" % [Game.rp(score()).replace("Rp", ""), int(Game.s.level), int(Game.s.day), "@baniproject.co"]


# =====================================================
# v0.9: grosir kain, bank, asuransi, kejadian, magang, cabang, foto
# =====================================================

# ---------- pemasok grosir (harga naik-turun) ----------
func mkt_mult(id):
	return float(m().mkt.get(id, 1.0))

func bulk_price(id):
	return int(Data.ITEMS[id][2] * 0.78 * mkt_mult(id) / 50.0) * 50

func mkt_trend(id):
	var a = mkt_mult(id)
	var b = float(m().mkt_prev.get(id, a))
	if a > b + 0.01:
		return 1
	if a < b - 0.01:
		return -1
	return 0

func mkt_tick():
	var d = m()
	d.news = ""
	for id in Data.FABRICS:
		var old = mkt_mult(id)
		d.mkt_prev[id] = old
		d.mkt[id] = clampf(old + randf_range(-0.09, 0.09) + (1.0 - old) * 0.2, 0.7, 1.6)
	if randf() < 0.09:
		var id2 = Data.FABRICS.pick_random()
		if randf() < 0.5:
			d.mkt[id2] = 1.6
			d.news = "%s langka di pasaran, harga melonjak." % Data.ITEMS[id2][0]
		else:
			d.mkt[id2] = 0.7
			d.news = "Obral gudang! %s sedang murah." % Data.ITEMS[id2][0]
		Game.notify.emit(d.news)

func buy_bulk(id, qty):
	if qty < Data.BULK_MIN:
		return "Minimal beli %d lembar." % Data.BULK_MIN
	var total = bulk_price(id) * qty
	if int(Game.s.money) < total:
		return "Uang tidak cukup."
	Game.money(-total, "Bahan", "Grosir %s x%d" % [Data.ITEMS[id][0], qty])
	Game.s.inv[id] = Game.stock(id) + qty
	add("bulk", qty)
	Game.changed.emit()
	Game.save_game()
	return ""

# ---------- bank ----------
func bank():
	return m().bank

func loan_options():
	var out = []
	for i in Data.LOAN_TERMS.size():
		out.append({"i": i, "amount": Data.LOAN_TERMS[i][0], "days": Data.LOAN_TERMS[i][1], "need": i + 2})
	return out

func take_loan(i):
	var b = bank()
	if int(b.loan) > 0:
		return "Lunasi pinjaman yang ada dulu."
	if int(Game.s.level) < i + 2:
		return "Butuh level %d." % (i + 2)
	var t = Data.LOAN_TERMS[i]
	var total = int(t[0] * (1.0 + Data.LOAN_RATE))
	b.loan = total
	b.left = t[1]
	b.late = 0
	b.daily = int(ceil(float(total) / t[1] / 100.0)) * 100
	Game.money(int(t[0]), "Pinjaman", "Pinjaman bank")
	Game.save_game()
	return ""

func repay(amount):
	var b = bank()
	var pay = mini(mini(int(amount), int(b.loan)), int(Game.s.money))
	if pay <= 0:
		return "Tidak ada yang dibayar."
	Game.money(-pay, "Cicilan", "Pelunasan pinjaman")
	b.loan = int(b.loan) - pay
	if int(b.loan) <= 0:
		b.loan = 0
		b.daily = 0
		b.left = 0
		add("loan_paid", 1)
		Game.notify.emit("Pinjaman lunas!")
	Game.save_game()
	return ""

func deposit(amount):
	var a = mini(int(amount), int(Game.s.money))
	if a <= 0:
		return "Uang tidak cukup."
	Game.money(-a, "Tabungan", "Setor tabungan")
	bank().savings = int(bank().savings) + a
	Game.save_game()
	return ""

func withdraw(amount):
	var a = mini(int(amount), int(bank().savings))
	if a <= 0:
		return "Saldo kosong."
	bank().savings = int(bank().savings) - a
	Game.money(a, "Tabungan", "Tarik tabungan")
	Game.save_game()
	return ""

func insured():
	return int(Game.s.day) <= int(bank().ins_until)

func buy_ins():
	if int(Game.s.money) < Data.INSURANCE_PRICE:
		return "Uang tidak cukup."
	Game.money(-Data.INSURANCE_PRICE, "Asuransi", "Premi asuransi toko")
	bank().ins_until = maxi(int(bank().ins_until), int(Game.s.day)) + Data.INSURANCE_DAYS
	Game.save_game()
	return ""

# ---------- kejadian tak terduga ----------
func _fabric_loss(frac, names):
	var value = 0
	var lost = []
	for id in Data.FABRICS:
		var n = Game.stock(id)
		var l = int(floor(n * frac))
		if l > 0:
			Game.s.inv[id] = n - l
			value += l * Data.ITEMS[id][2]
			lost.append("%s x%d" % [Data.ITEMS[id][0].replace(" 1m", ""), l])
	return {"value": value, "lost": lost}

func incident(pick):
	var s = Game.s
	var lvl = int(s.level)
	add("incident", 1)
	match pick:
		5, 6:
			var r = _fabric_loss(0.3 if pick == 5 else 0.2, [])
			var why = "Banjir kecil merendam gudang kain!" if pick == 5 else "Tikus merusak gulungan kain!"
			if r.value <= 0:
				Game.notify.emit(why + " Untung gudang sedang kosong.")
				return
			var msg = "%s Kain rusak senilai %s." % [why, Game.rp(r.value)]
			if insured():
				var back = int(r.value * 0.8)
				Game.money(back, "Asuransi", "Klaim asuransi")
				msg += " Asuransi mengganti %s." % Game.rp(back)
			Game.notify.emit(msg)
			Sfx.play("notif")
		7:
			if int(s.day) < 3:
				return
			var loss = mini(int(randi_range(100000, 250000) * (0.6 + lvl * 0.4)), int(int(s.money) * 0.25))
			loss = int(loss / 1000) * 1000
			if loss <= 0:
				return
			Game.money(-loss, "Kerugian", "Pencurian di toko")
			var msg2 = "Pencuri menggasak laci kasir: %s hilang." % Game.rp(loss)
			if insured():
				var back2 = int(loss * 0.7)
				Game.money(back2, "Asuransi", "Klaim asuransi")
				msg2 += " Asuransi mengganti %s." % Game.rp(back2)
			Game.notify.emit(msg2)
			Sfx.play("notif")
		8:
			if lvl < 3:
				Game.s.rush = 100
				Game.notify.emit("Ada keramaian di dekat toko. Pelanggan berdatangan!")
				return
			var fine = clampi(int(int(s.money) * 0.03 / 1000) * 1000, 50000, 500000)
			var msg3 = "Petugas pajak datang. Bayar iuran %s." % Game.rp(fine)
			if int(s.money) >= fine:
				Game.money(-fine, "Pajak", "Iuran pajak usaha")
			elif int(bank().savings) >= fine:
				bank().savings = int(bank().savings) - fine
				Game.money(-fine, "Pajak", "Iuran pajak (dari tabungan)")
				msg3 += " Dana tabungan dipakai."
			else:
				Game.rate(-0.1)
				msg3 = "Petugas pajak datang tapi uangmu kurang. Reputasi turun."
			Game.notify.emit(msg3)
			Sfx.play("notif")
		9:
			s.rush = 150
			s.followers = int(s.get("followers", 50)) + 30
			Game.notify.emit("Postingan tokomu viral! Toko ramai dan pengikut bertambah.")

# ---------- magang ----------
func intern():
	return m().intern

func intern_start(role):
	if not intern().is_empty():
		return "Masih ada magang yang dibimbing."
	m().intern = {"name": Data.NAMES.pick_random(), "role": role, "skill": randi_range(30, 45), "days": Data.INTERN_DAYS, "taught": false, "lessons": 0}
	Game.notify.emit("%s mulai magang sebagai %s." % [m().intern.name, role])
	Game.save_game()
	return ""

func intern_teach(score):
	var it = intern()
	if it.is_empty() or it.taught:
		return 0
	var gain = int(2 + clampf(score, 0, 100) / 100.0 * 7)
	it.skill = mini(int(it.skill) + gain, 85)
	it.taught = true
	it.lessons = int(it.lessons) + 1
	add("teach", 1)
	Game.save_game()
	return gain

func intern_graduate():
	var it = intern()
	if it.is_empty() or int(it.days) > 0:
		return "Magang belum selesai."
	if Game.s.employees.size() >= Game.max_employees():
		return "Batas pegawai penuh. Tambah kapasitas dulu."
	var sk = int(it.skill)
	Game.s.employees.append({"name": it.name, "role": it.role, "skill": sk, "speed": snappedf(0.8 + sk / 200.0, 0.01), "xp": int(it.lessons) * 6,
		"salary": int(Data.ROLES[it.role] * sk / 65.0 / 1000) * 1000, "color": [randf(), randf(), randf()], "spec": "", "mood": 90})
	m().intern = {}
	add("hired", 1)
	Game.changed.emit()
	Game.save_game()
	return ""

func intern_drop():
	m().intern = {}

# ---------- cabang ----------
func branch_open():
	return not m().branch.is_empty() and int(m().branch.get("level", 0)) > 0

func _candidates():
	var out = []
	for i in 3:
		var sk = randi_range(50, 82)
		out.append({"name": Data.NAMES.pick_random(), "skill": sk, "wage": int((60000 + sk * 1000) / 1000) * 1000})
	return out

func branch_buy():
	if int(Game.s.level) < 4:
		return "Cabang terbuka di level 4."
	if branch_open():
		return "Cabang sudah dibuka."
	if int(Game.s.money) < Data.BRANCH_PRICE:
		return "Uang tidak cukup."
	Game.money(-Data.BRANCH_PRICE, "Investasi", "Buka cabang toko")
	m().branch = {"level": 1, "manager": {}, "strategy": "normal", "total": 0, "days": 0, "cand": _candidates(), "last": 0, "note": "Cabang baru dibuka. Angkat manajer."}
	Game.save_game()
	return ""

func branch_hire(i):
	var b = m().branch
	if not b.manager.is_empty():
		return "Sudah ada manajer."
	b.manager = b.cand[i]
	b.note = "%s menjadi manajer cabang." % b.manager.name
	Game.save_game()
	return ""

func branch_fire():
	var b = m().branch
	b.manager = {}
	b.cand = _candidates()

func branch_upgrade():
	var b = m().branch
	var nl = int(b.level) + 1
	if nl > 3:
		return "Cabang sudah level maksimal."
	var cost = Data.BRANCH_UPGRADE[nl]
	if int(Game.s.money) < cost:
		return "Uang tidak cukup."
	Game.money(-cost, "Investasi", "Upgrade cabang")
	b.level = nl
	Game.save_game()
	return ""

func branch_set(st):
	m().branch.strategy = st

func branch_rent():
	return 40000 + 20000 * int(m().branch.level)

func branch_gross(mult = 1.0):
	var b = m().branch
	if b.manager.is_empty():
		return 0
	var st = Data.BRANCH_STRATEGY[b.strategy]
	var repf = clampf(float(Game.s.rep) / 4.0, 0.6, 1.3)
	return int(420000 * (0.6 + 0.4 * int(b.level)) * (float(b.manager.skill) / 65.0) * repf * st[1] * mult / 1000.0) * 1000

func branch_cost():
	var b = m().branch
	var c = branch_rent() + (int(b.manager.wage) if not b.manager.is_empty() else 0)
	if b.strategy == "promo":
		c += 20000
	return c

func branch_day(notes):
	var b = m().branch
	if b.is_empty():
		return
	if b.manager.is_empty():
		var rent = branch_rent()
		Game.money(-rent, "Cabang", "Sewa cabang (belum ada manajer)")
		b.last = -rent
		notes.append("Cabang tutup tanpa manajer. Sewa %s tetap dibayar." % Game.rp(rent))
		return
	var mult = 1.0
	var st = Data.BRANCH_STRATEGY[b.strategy]
	var roll = randf()
	var ev = ""
	if roll < 0.15:
		mult = 1.4
		ev = "Cabang ramai pengunjung."
	elif roll < 0.15 + 0.15 + float(st[2]):
		mult = 0.5
		ev = "Ada keluhan pelanggan di cabang."
		Game.rate(-0.02)
	var gross = branch_gross(mult)
	var cost = branch_cost()
	Game.money(gross, "Cabang", "Pendapatan cabang")
	Game.money(-cost, "Cabang", "Sewa dan gaji cabang")
	b.last = gross - cost
	b.total = int(b.total) + gross - cost
	b.days = int(b.days) + 1
	b.note = ev if ev != "" else "Cabang berjalan lancar."
	add("branch_days", 1)
	notes.append("Cabang: pemasukan %s, biaya %s. %s" % [Game.rp(gross), Game.rp(cost), ev])

# ---------- foto studio ----------
func photo_taken():
	var d = m()
	add("foto", 1)
	if int(d.photo_day) != int(Game.s.day):
		d.photo_day = int(Game.s.day)
		Game.s.followers = int(Game.s.get("followers", 50)) + 20
		Game.rate(0.02)
		return true
	return false

# ---------- keuangan harian ----------
func finance_day():
	var notes = []
	var s = Game.s
	var b = bank()
	if int(b.loan) > 0:
		var pay = mini(int(b.daily), int(b.loan))
		if int(s.money) >= pay:
			Game.money(-pay, "Cicilan", "Cicilan bank")
			b.loan = int(b.loan) - pay
			b.left = int(b.left) - 1
			if int(b.loan) <= 0:
				b.loan = 0
				b.daily = 0
				add("loan_paid", 1)
				notes.append("Pinjaman bank lunas. Selamat!")
			else:
				notes.append("Cicilan bank %s dibayar. Sisa %s." % [Game.rp(pay), Game.rp(b.loan)])
		else:
			b.late = int(b.late) + 1
			b.loan = int(int(b.loan) * 1.03)
			Game.rate(-0.1)
			notes.append("Cicilan bank %s telat! Utang bertambah 3%% dan reputasi turun." % Game.rp(pay))
			if int(b.late) >= 5:
				b.late = 0
				var seize = int(int(s.money) * 0.2)
				if seize > 0:
					Game.money(-seize, "Cicilan", "Denda penagihan bank")
				notes.append("Bank menagih paksa. Denda %s." % Game.rp(seize))
	if int(b.savings) > 0:
		var gain = int(minf(float(b.savings), 5000000.0) * 0.004)
		if gain > 0:
			b.savings = int(b.savings) + gain
			notes.append("Bunga tabungan %s." % Game.rp(gain))
	branch_day(notes)
	var it = intern()
	if not it.is_empty():
		if int(s.money) >= 15000:
			Game.money(-15000, "Gaji", "Uang saku magang")
		if int(it.days) > 0:
			it.days = int(it.days) - 1
			if int(it.days) == 0:
				notes.append("%s selesai magang (skill %d). Angkat jadi pegawai di menu Pegawai." % [it.name, it.skill])
		it.taught = false
	mkt_tick()
	if m().news != "":
		notes.append(m().news)
	return notes
