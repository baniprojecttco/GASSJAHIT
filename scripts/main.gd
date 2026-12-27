extends Node
# HUD dan semua panel.

const Shop = preload("res://scripts/shop.gd")
const MiniGame = preload("res://scripts/fp_minigame.gd")
const UI = preload("res://scripts/ui_kit.gd")
const DP = preload("res://scripts/design_preview.gd")
const Cfg = preload("res://scripts/config.gd")
const Models = preload("res://scripts/models.gd")
const INK = UI.INK

var shop
var ui
var hud = {}
var dock = {}
var orders_box
var modal
var fs
var saved_speed = 1.0
var body
var scroll
var toast_box
var current = Callable()
var category = "Semua"
var search = ""
var sort_mode = 0
var min_rating = 0.0
var max_price = 0
var refresh_t = 0.0
var last_orders = ""
var last_money = -1
var last_title = ""

func _ready():
	shop = Shop.new()
	add_child(shop)
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = UI.make_theme()
	layer.add_child(ui)
	build_hud()
	shop.picked.connect(on_station)
	Game.notify.connect(toast)
	_build_subtitle()
	Voice.line.connect(_subtitle)
	Game.day_ended.connect(func(r): show_day_report(r))
	Photos.request(Data.ITEMS.keys())
	if Engine.has_meta("skip_intro"):
		show_start()
	else:
		show_intro()

# ------------------------------------------------------------ pembantu

func btn(parent, text, action, kind = "primary", ic = "", enabled = true, h = 48):
	return UI.btn(parent, text, action, kind, ic, enabled, h)

func row(parent):
	var h = HFlowContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(h)
	return h

func text(t, size = 18, col = INK, bold = false):
	return UI.label(body, t, size, col, bold)

func photo(id, px):
	var r = TextureRect.new()
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	Photos.attach(id, r)
	return r

func dur(m):
	if m >= 120:
		return "%.1f jam" % (m / 60.0)
	return "%d menit" % m

func fabric_color(o):
	if o.get("design"):
		return Color(o.design.color)
	for k in Data.JOBS[o.job][6]:
		if Data.FABRIC_COL.has(k):
			return Color(Data.FABRIC_COL[k])
	return Color("c9b48a")

func fabric_kind(o):
	for k in Data.JOBS[o.job][6]:
		if Data.FABRIC_COL.has(k):
			return k
	return "kain"

func vbox(parent, sep = 8):
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(v)
	return v

func hbox(parent, sep = 8):
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(h)
	return h

func grid(parent, cols):
	var g = GridContainer.new()
	g.columns = cols
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(g)
	return g

func cols():
	return 3 if ui.get_viewport().get_visible_rect().size.x > 1100 else 2

# ------------------------------------------------------------ HUD

func build_hud():
	var bar = HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 10
	bar.offset_right = -10
	bar.offset_top = 8
	bar.add_theme_constant_override("separation", 10)
	ui.add_child(bar)
	var status = PanelContainer.new()
	bar.add_child(status)
	var v = vbox(status, 4)
	var r1 = hbox(v, 20)
	hud.money = UI.chip(r1, "uang", "Rp0", Color("efc86e"), 21)
	hud.rep = UI.chip(r1, "bintang", "3.0", Color("f2b52e"))
	hud.lvl = UI.chip(r1, "level", "Lv 1", Color("8fd0d4"))
	var r2 = hbox(v, 18)
	hud.time = UI.chip(r2, "jam", "Hari 1  08:00", Color.WHITE, 16)
	hud.orders = UI.chip(r2, "pesanan", "0", Color("f6ecd2"), 16)
	hud.power = UI.chip(r2, "listrik", "OK", Color("8fc99a"), 16)
	hud.event = UI.chip(r2, "bintang", "", Color("ffd966"), 16)
	var ctrl = PanelContainer.new()
	bar.add_child(ctrl)
	var ch = hbox(ctrl, 6)
	hud.speed = {}
	for s in [["pause", 0.0], ["lambat", 0.5], ["play", 1.0], ["cepat", 3.0]]:
		var b = btn(ch, "", func(): Game.speed = s[1], "ghost", s[0], true, 46)
		b.custom_minimum_size = Vector2(50, 46)
		hud.speed[s[1]] = b
	hud.open = btn(ch, "Buka Toko", toggle_open, "success", "toko", true, 46)
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(sp)
	var fin = PanelContainer.new()
	bar.add_child(fin)
	fin.mouse_filter = Control.MOUSE_FILTER_STOP
	fin.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("klik")
			open(show_finance))
	var fv = vbox(fin, 2)
	hud.in_l = UI.chip(fv, "laporan", "Masuk Rp0", Color("8fc99a"), 15)
	hud.out_l = UI.chip(fv, "laporan", "Keluar Rp0", Color("e59a84"), 15)
	hud.net_l = UI.chip(fv, "uang", "Laba Rp0", Color("efc86e"), 15)
	# panel pesanan
	var side = PanelContainer.new()
	ui.add_child(side)
	side.anchor_bottom = 1.0
	side.offset_left = 10
	side.offset_top = 124
	side.offset_right = 282
	side.offset_bottom = -96
	var sv = vbox(side, 6)
	var head = hbox(sv, 6)
	UI.chip(head, "pesanan", "PESANAN", UI.CREAM, 18)
	hud.order_n = UI.pill(head, "0", UI.RED, 13)
	var sc = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(sc)
	orders_box = vbox(sc, 8)
	# dock bawah
	var wrap = HBoxContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_top = -92
	wrap.offset_bottom = -8
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	ui.add_child(wrap)
	var dp = PanelContainer.new()
	wrap.add_child(dp)
	var dh = hbox(dp, 8)
	for m in [["Pelanggan", "pelanggan", show_customers], ["Meja Kerja", "meja", show_bench], ["HP", "pesanan", show_phone_home], ["GASS MART", "mart", show_mart], ["Inventaris", "inventaris", show_inventory], ["Pegawai", "pegawai", show_staff], ["Upgrade", "upgrade", show_upgrades], ["Pengaturan", "pengaturan", show_settings]]:
		var fn = m[2]
		dock[m[0]] = UI.dock_button(dh, m[0], m[1], func(): open(fn))
	toast_box = VBoxContainer.new()
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(toast_box)
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.offset_left = -250
	toast_box.offset_right = 250
	toast_box.offset_top = 112

var sub_panel
var sub_name
var sub_text
var sub_tween

func _build_subtitle():
	sub_panel = PanelContainer.new()
	sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_panel.add_theme_stylebox_override("panel", UI.sb(Color(0.1, 0.08, 0.06, 0.88), 14, 2, UI.GOLD, 8, 12))
	sub_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sub_panel.anchor_left = 0.5
	sub_panel.anchor_right = 0.5
	sub_panel.anchor_top = 1.0
	sub_panel.anchor_bottom = 1.0
	sub_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sub_panel.offset_top = -170
	sub_panel.offset_bottom = -170
	sub_panel.custom_minimum_size = Vector2(420, 0)
	sub_panel.modulate.a = 0.0
	ui.add_child(sub_panel)
	var v = vbox(sub_panel, 2)
	sub_name = UI.label(v, "", 15, UI.GOLD, true)
	sub_text = UI.label(v, "", 19, Color("fff6dc"))

func _subtitle(who, text):
	if sub_panel == null or Game.s.is_empty() or modal != null:
		return
	sub_name.text = who
	sub_text.text = text
	sub_panel.modulate.a = 1.0
	if sub_tween:
		sub_tween.kill()
	sub_tween = sub_panel.create_tween()
	sub_tween.tween_interval(2.6 + text.length() * 0.03)
	sub_tween.tween_property(sub_panel, "modulate:a", 0.0, 0.4)

func toast(msg):
	Sfx.play("notif")
	var good = msg.contains("sampai") or msg.contains("naik") or msg.contains("menyala") or msg.contains("Tersimpan")
	var bad = msg.contains("padam") or msg.contains("rusak") or msg.contains("menipis") or msg.contains("patah") or msg.contains("mengeluh") or msg.contains("pergi") or msg.contains("batal") or msg.contains("terlambat")
	var col = UI.GREEN if good else UI.RED if bad else UI.GOLD
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.sb(Color(0.1, 0.12, 0.16, 0.95), 12, 0, col, 8, 12))
	var h = hbox(p, 10)
	var bar = ColorRect.new()
	bar.color = col
	bar.custom_minimum_size = Vector2(6, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var l = UI.label(h, msg, 16)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.add_child(p)
	while toast_box.get_child_count() > 4:
		var old = toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	p.modulate.a = 0.0
	var tw = p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

func money_pop(delta):
	var l = Label.new()
	l.text = ("+" if delta > 0 else "-") + Game.rp(absf(delta))
	l.add_theme_font_override("font", UI.font("Bold"))
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color("8fc99a") if delta > 0 else Color("e59a84"))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	l.position = Vector2(60, 70)
	var tw = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", 30.0, 1.2)
	tw.tween_property(l, "modulate:a", 0.0, 1.2)
	tw.chain().tween_callback(l.queue_free)

func toggle_open():
	if Game.s.is_empty():
		return
	Game.s.open = not Game.s.open
	Sfx.play("pintu")

func _process(delta):
	refresh_t -= delta
	if refresh_t > 0 or Game.s.is_empty():
		return
	refresh_t = 0.25
	var s = Game.s
	if last_money >= 0 and int(s.money) != last_money and int(s.day) >= 1:
		var d = int(s.money) - last_money
		if absi(d) >= 1000:
			money_pop(d)
	last_money = int(s.money)
	hud.money.text = Game.rp(s.money)
	hud.rep.text = "%.1f" % s.rep
	hud.lvl.text = "Lv %d  %s" % [s.level, Data.LEVELS[int(s.level) - 1]]
	var date = Time.get_date_dict_from_unix_time(1767225600 + (int(s.day) - 1) * 86400)
	hud.time.text = "Hari %d  %02d/%02d  %02d:%02d" % [s.day, date.day, date.month, int(s.minute) / 60, int(s.minute) % 60]
	var n = Game.active_orders().size()
	hud.orders.text = "%d pesanan" % n
	hud.power.text = "PADAM" if s.blackout > 0 else "Listrik OK"
	hud.power.add_theme_color_override("font_color", Color("e59a84") if s.blackout > 0 else Color("8fc99a"))
	var evn = Extra.event()
	hud.event.text = ("Event: " + evn.name) if evn != null else ""
	hud.event.get_parent().visible = evn != null
	hud.open.text = "Tutup Toko" if s.open else "Buka Toko"
	UI.restyle(hud.open, "danger" if s.open else "success")
	for k in hud.speed:
		UI.restyle(hud.speed[k], "gold" if absf(Game.speed - k) < 0.01 else "ghost")
	var today = Game.summary(s.day, s.day)
	hud.in_l.text = "Masuk " + Game.rp(today.income)
	hud.out_l.text = "Keluar " + Game.rp(today.expense)
	hud.net_l.text = "Laba " + Game.rp(today.income - today.expense)
	hud.order_n.text = str(n)
	dock["Pelanggan"].text = "Pelanggan" if n == 0 else "Pelanggan (%d)" % n
	var pdm = phone_badges()
	dock["HP"].text = "HP" if pdm == 0 else "HP (%d)" % pdm
	dock["GASS MART"].text = "GASS MART" if s.deliveries.is_empty() else "MART (%d)" % s.deliveries.size()
	var key = ""
	for o in Game.active_orders():
		key += str(o.id) + o.status
	if key != last_orders:
		last_orders = key
		for c in orders_box.get_children():
			c.queue_free()
		if Game.active_orders().is_empty():
			var e = UI.label(orders_box, "Belum ada pesanan.\nBuka toko agar pelanggan datang.", 15, Color(1, 1, 1, 0.6))
			e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for o in Game.active_orders():
			var id = o.id
			var st = UI.status_color(o.status)
			var b = Button.new()
			b.text = "#%03d  %s\n%s\n%s" % [o.id, o.name, Data.JOBS[o.job][0], o.status]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 84)
			for sname in ["normal", "hover", "pressed"]:
				var sbx = UI.sb(Color("f3e7c6") if sname != "hover" else Color("fff4d4"), 10, 0, st, 4, 10)
				sbx.border_width_left = 8
				sbx.border_color = st
				b.add_theme_stylebox_override(sname, sbx)
			for c in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(c, INK)
			b.add_theme_font_size_override("font_size", 15)
			b.pressed.connect(func():
				Sfx.play("klik")
				open(show_ticket.bind(id)))
			orders_box.add_child(b)

# ------------------------------------------------------------ jendela

func close():
	if modal:
		modal.queue_free()
		modal = null
		body = null
	current = Callable()

func window(title, ic = "", closable = true, accent = UI.TEAL):
	var keep = 0
	var same = modal != null and last_title == title and scroll != null
	if same:
		keep = scroll.scroll_vertical
	if modal:
		modal.queue_free()
	last_title = title
	modal = ColorRect.new()
	modal.color = Color(0.02, 0.04, 0.07, 0.62)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(modal)
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.sb(UI.PAPER, 22, 3, Color("b89a5a"), 20, 0))
	modal.add_child(p)
	p.anchor_left = 0.035
	p.anchor_right = 0.965
	p.anchor_top = 0.03
	p.anchor_bottom = 0.97
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var head = PanelContainer.new()
	var hs = UI.sb(accent, 19, 0, Color.TRANSPARENT, 0, 12)
	hs.corner_radius_bottom_left = 0
	hs.corner_radius_bottom_right = 0
	hs.border_width_bottom = 4
	hs.border_color = accent.darkened(0.3)
	head.add_theme_stylebox_override("panel", hs)
	v.add_child(head)
	var hh = hbox(head, 10)
	if ic != "":
		var t = TextureRect.new()
		t.texture = UI.icon(ic)
		t.custom_minimum_size = Vector2(36, 36)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hh.add_child(t)
	var tl = UI.label(hh, title, 26, Color.WHITE, true)
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if closable:
		var cb = btn(hh, "", close, "danger", "tutup", true, 44)
		cb.custom_minimum_size = Vector2(48, 44)
	var mg = MarginContainer.new()
	mg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + side, 16)
	v.add_child(mg)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mg.add_child(scroll)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	if same:
		var sc = scroll
		get_tree().process_frame.connect(func():
			if is_instance_valid(sc):
				sc.scroll_vertical = keep, CONNECT_ONE_SHOT)
	else:
		p.pivot_offset = p.size / 2.0
		p.modulate.a = 0.0
		p.scale = Vector2(0.96, 0.96)
		var tw = p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "modulate:a", 1.0, 0.15)
		tw.tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return body

func open(view):
	if Game.s.is_empty():
		return
	current = view
	view.call()

func redraw():
	if current.is_valid():
		current.call()

func on_station(what):
	if modal:
		return
	var map = {"kasir": show_customers, "ambil": show_customers, "tunggu": show_customers, "meja": show_bench, "potong": show_bench,
		"rak": show_inventory, "lemari": show_inventory, "perlengkapan": show_inventory, "gudang": show_inventory, "pegawai": show_staff}
	open(map[what])

# ------------------------------------------------------------ layar judul

func _title_bg():
	if modal:
		modal.queue_free()
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(modal)
	var gt = GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.colors = PackedColorArray([Color("221a14"), Color("3f6f6a"), Color("d49a3a")])
	gt.gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gt.fill_from = Vector2(0.5, 0)
	gt.fill_to = Vector2(0.5, 1)
	var bg = TextureRect.new()
	bg.texture = gt
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	modal.add_child(bg)
	for i in 14:
		var c = Panel.new()
		var d = randf_range(30, 90)
		c.custom_minimum_size = Vector2(d, d)
		c.size = Vector2(d, d)
		c.add_theme_stylebox_override("panel", UI.sb(Color(1, 1, 1, randf_range(0.04, 0.1)), int(d / 2), 0, Color.TRANSPARENT, 0, 0))
		c.position = Vector2(randf_range(0, 1200), randf_range(0, 650))
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		modal.add_child(c)
		var tw = c.create_tween().set_loops()
		tw.tween_property(c, "position:y", c.position.y - randf_range(30, 80), randf_range(3, 6)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(c, "position:y", c.position.y, randf_range(3, 6)).set_trans(Tween.TRANS_SINE)
	var cc = CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(cc)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)
	return v

func _title_head(v, text):
	var h = UI.label(v, text, 36, Color("f6ecd2"), true)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# ---------- intro dan kunci akses ----------
const ACCESS_FILE = "user://akses.cfg"

func _code_hash(code):
	return code.strip_edges().to_upper().sha256_text()

func is_unlocked():
	var cf = ConfigFile.new()
	if cf.load(ACCESS_FILE) != OK:
		return false
	if bool(cf.get_value("akses", "auto", false)) and str(cf.get_value("akses", "ig", "")).length() >= 3:
		return true
	return str(cf.get_value("akses", "kode", "")) == _code_hash(Cfg.ACCESS_CODE)

func _unlock_auto(user):
	var cf = ConfigFile.new()
	cf.set_value("akses", "auto", true)
	cf.set_value("akses", "ig", user)
	_register(user)
	cf.save(ACCESS_FILE)

func _register(user):
	if Cfg.REGISTER_URL == "":
		return
	var rq = HTTPRequest.new()
	add_child(rq)
	rq.request_completed.connect(func(_r, _c, _h, _b): rq.queue_free())
	rq.request(Cfg.REGISTER_URL, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify({"ig": user, "kode": _user_code(user), "t": Time.get_unix_time_from_system()}))

func _unlock(code, user = "pemain"):
	if _code_hash(code) != _code_hash(Cfg.ACCESS_CODE):
		return false
	var cf = ConfigFile.new()
	cf.set_value("akses", "kode", _code_hash(code))
	cf.set_value("akses", "ig", user)
	_register(user)
	cf.save(ACCESS_FILE)
	return true

var intro_done = false

func show_intro():
	var cr = ColorRect.new()
	cr.color = Color("f7f5f0")
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(cr)
	var cc = CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.add_child(cc)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	cc.add_child(vb)
	var lg = TextureRect.new()
	lg.texture = load("res://assets/baniproject_logo.png")
	lg.custom_minimum_size = Vector2(640, 150)
	lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(lg)
	var pr = UI.label(vb, "mempersembahkan", 20, Color("5a5448"))
	pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gl = TextureRect.new()
	gl.texture = load("res://assets/logo.png")
	gl.custom_minimum_size = Vector2(520, 150)
	gl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(gl)
	var tap = UI.label(vb, "Ketuk untuk lanjut", 15, Color("8a8274"))
	tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cc.modulate.a = 0.0
	var go = func():
		if intro_done:
			return
		intro_done = true
		cr.queue_free()
		if is_unlocked():
			show_start()
		else:
			show_gate()
	cr.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed) or (e is InputEventKey and e.pressed):
			go.call())
	var tw = create_tween()
	tw.tween_property(cc, "modulate:a", 1.0, 0.9)
	tw.tween_interval(2.4)
	tw.tween_callback(go)

var gate_state = {"active": false, "dm": false, "follow": false}

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and gate_state.get("active", false) and gate_state.get("dm", false) and gate_state.has("go"):
		var go = gate_state.go
		get_tree().create_timer(0.6).timeout.connect(func(): go.call())

func _user_code(un):
	return "GJ-" + (un.strip_edges().to_lower() + "|gassjahit").sha256_text().substr(0, 6).to_upper()

func show_gate():
	var v = _title_bg()
	_title_head(v, "Akses Pemain")
	gate_state = {"active": true, "dm": false, "follow": false}
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	card.add_theme_stylebox_override("panel", UI.sb(UI.PAPER, 20, 3, Color("b89a5a"), 20, 20))
	v.add_child(card)
	var cv = vbox(card, 9)
	var dark = Color(0.25, 0.22, 0.17)
	UI.label(cv, "Masuk ke GASS JAHIT dalam 3 langkah", 20, INK, true)
	var msg = UI.label(cv, "", 15, UI.RED, true)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.label(cv, "1. Follow %s dulu" % Cfg.IG_NAME, 17, dark, true)
	var fb = btn(cv, "Follow di Instagram", func():
		gate_state.follow = true
		msg.text = ""
		OS.shell_open(Cfg.IG_URL), "blue", "pesanan", true, 46)
	UI.label(cv, "2. Isi username Instagram kamu", 17, dark, true)
	var uname = LineEdit.new()
	uname.placeholder_text = "@usernamekamu"
	uname.max_length = 30
	uname.custom_minimum_size = Vector2(0, 50)
	uname.add_theme_font_size_override("font_size", 21)
	cv.add_child(uname)
	UI.label(cv, "3. Kode akses kamu (sudah disediakan), tinggal kirim ke %s" % Cfg.IG_NAME, 17, dark, true)
	var codebox = PanelContainer.new()
	codebox.add_theme_stylebox_override("panel", UI.sb(Color("fff4cf"), 12, 2, Color("d8b24a"), 0, 10))
	cv.add_child(codebox)
	var codel = UI.label(codebox, "Isi username dulu", 28, Color("8a5a00"), true)
	codel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	uname.text_changed.connect(func(t):
		var un = t.strip_edges().trim_prefix("@")
		codel.text = _user_code(un) if un.length() >= 3 else "Isi username dulu")
	var user_ok = func():
		if not gate_state.follow:
			msg.text = "Follow %s dulu di langkah 1." % Cfg.IG_NAME
			Sfx.play("notif")
			return ""
		var un = uname.text.strip_edges().trim_prefix("@")
		if un.length() < 3:
			msg.text = "Isi dulu username Instagram kamu (minimal 3 huruf)."
			Sfx.play("notif")
			return ""
		msg.text = ""
		return un
	var finish = func():
		var un = user_ok.call()
		if un == "" or not gate_state.get("active", false):
			return
		gate_state.active = false
		_unlock_auto(un)
		show_start()
	gate_state.go = finish
	var dmb = btn(cv, "Kirim kode ke @baniproject.co", func():
		var un = user_ok.call()
		if un == "":
			return
		DisplayServer.clipboard_set("Halo %s, saya @%s. Kode akses saya: %s. Sudah follow ya, mau main GASS JAHIT!" % [Cfg.IG_NAME, un, _user_code(un)])
		gate_state.dm = true
		msg.text = "Pesan berisi kodemu sudah disalin. Tempel dan kirim di DM, lalu kembali ke game."
		OS.shell_open(Cfg.IG_DM_URL), "mart", "pesanan", true, 50)
	dmb.add_theme_font_size_override("font_size", 19)
	var okb = btn(cv, "Saya sudah kirim, masuk", func():
		if not gate_state.dm:
			msg.text = "Tekan dulu tombol kirim kode di atas."
			Sfx.play("notif")
			return
		finish.call(), "success", "centang", true, 50)
	okb.add_theme_font_size_override("font_size", 18)
	var foot = UI.label(v, "Setelah kamu kirim kode lalu kembali ke game, kamu langsung masuk. Username dan kode dicatat pembuat game.", 13, Color(1, 1, 1, 0.6))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func show_start():
	current = Callable()
	var v = _title_bg()
	var logo = TextureRect.new()
	logo.texture = load("res://assets/logo.png")
	logo.custom_minimum_size = Vector2(560, 162)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	v.add_child(logo)
	var lt = logo.create_tween().set_loops()
	lt.tween_property(logo, "position:y", -6.0, 1.6).as_relative().set_trans(Tween.TRANS_SINE)
	lt.tween_property(logo, "position:y", 6.0, 1.6).as_relative().set_trans(Tween.TRANS_SINE)
	var tag = UI.label(v, "Jahit. Jual. Kembangkan!", 20, Color("f6ecd2"))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bx = VBoxContainer.new()
	bx.add_theme_constant_override("separation", 12)
	bx.custom_minimum_size = Vector2(380, 0)
	var holder = CenterContainer.new()
	holder.add_child(bx)
	v.add_child(holder)
	btn(bx, "Main", show_mode, "gold", "play", true, 60).add_theme_font_size_override("font_size", 24)
	var cont = btn(bx, "Lanjutkan Permainan", func():
		if Game.load_game():
			close()
			shop.refresh_player()
			Sfx.start_music()
		else:
			toast("Data simpanan rusak."), "primary", "toko", Game.has_save(), 54)
	cont.add_theme_font_size_override("font_size", 20)
	btn(bx, "Pengaturan", show_title_settings, "blue", "pengaturan", true, 54).add_theme_font_size_override("font_size", 20)
	btn(bx, "Donasi", func(): OS.shell_open(Cfg.DONATE_URL), "success", "uang", true, 54).add_theme_font_size_override("font_size", 20)
	btn(bx, "Tutorial", show_tutorial, "ghost", "laporan", true, 54).add_theme_font_size_override("font_size", 20)
	var foot = UI.label(v, "Versi 0.9   |   PC: mouse + WASD   |   Android: sentuh", 14, Color(1, 1, 1, 0.55))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func show_mode():
	var v = _title_bg()
	_title_head(v, "Pilih Mode")
	var cards = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(cards)
	var info = {
		"Mudah": [UI.GREEN, ["Modal besar", "Pelanggan sangat sabar", "Mini-game ringan + petunjuk", "Biaya & ongkir murah"]],
		"Normal": [UI.BLUE, ["Modal standar", "Kesabaran normal", "Butuh ketelitian + petunjuk", "Biaya standar"]],
		"Hard": [UI.RED, ["Modal terbatas", "Pelanggan cepat pergi", "Tanpa petunjuk, salah mahal", "Biaya tinggi"]],
	}
	for d in Data.DIFF:
		var dd = d
		var cd = PanelContainer.new()
		cd.custom_minimum_size = Vector2(270, 0)
		cd.add_theme_stylebox_override("panel", UI.sb(UI.PAPER, 18, 3, info[d][0], 12, 14, 0))
		cards.add_child(cd)
		var cv = vbox(cd, 6)
		UI.pill(cv, d.to_upper(), info[d][0], 18)
		UI.label(cv, "Modal " + Game.rp(Data.DIFF[d].capital), 22, INK, true)
		for line in info[d][1]:
			UI.label(cv, "• " + line, 15, Color(0.25, 0.22, 0.17))
		btn(cv, "Pilih " + d, func():
			show_character(dd), "success" if d == "Mudah" else "blue" if d == "Normal" else "danger", "play", true, 50)
	var bk = CenterContainer.new()
	v.add_child(bk)
	btn(bk, "Kembali", show_start, "ghost", "", true, 46).custom_minimum_size = Vector2(200, 46)

func char_preview(female):
	var c = SubViewportContainer.new()
	c.custom_minimum_size = Vector2(190, 250)
	c.stretch = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(190, 250)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	c.add_child(vp)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("f0dcc0")
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_color = Color("ffe0b8")
	sun.light_energy = 0.8
	vp.add_child(sun)
	var ch = Models.character({"type": "Pemain", "skin": "e0ac84", "hair": "1b1512", "female": female})
	ch.rotation_degrees.y = 20
	vp.add_child(ch)
	var cam = Camera3D.new()
	cam.position = Vector3(0, 0.95, 3.1)
	cam.look_at_from_position(cam.position, Vector3(0, 0.85, 0))
	cam.fov = 32
	vp.add_child(cam)
	var tw = ch.create_tween().set_loops()
	tw.tween_property(ch, "rotation_degrees:y", 40.0, 2.5).from(-40.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ch, "rotation_degrees:y", -40.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return c

func show_character(diff):
	var v = _title_bg()
	_title_head(v, "Pilih Karakter Utama")
	var choice = {"female": false}
	var row_c = HBoxContainer.new()
	row_c.add_theme_constant_override("separation", 20)
	row_c.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row_c)
	var panels = []
	var name_edit = LineEdit.new()
	for fem in [false, true]:
		var isf = fem
		var pn = PanelContainer.new()
		pn.mouse_filter = Control.MOUSE_FILTER_STOP
		row_c.add_child(pn)
		panels.append(pn)
		var cv = vbox(pn, 4)
		cv.add_child(char_preview(fem))
		var nm = UI.label(cv, "Cewek" if fem else "Cowok", 22, INK, true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pn.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				choice.female = isf
				_mark_choice(panels, isf)
				if name_edit.text == "" or name_edit.text in ["Raka", "Rani"]:
					name_edit.text = "Rani" if isf else "Raka")
	_mark_choice(panels, false)
	var nr = HBoxContainer.new()
	nr.alignment = BoxContainer.ALIGNMENT_CENTER
	nr.add_theme_constant_override("separation", 10)
	v.add_child(nr)
	UI.label(nr, "Nama:", 22, Color("f6ecd2"), true)
	name_edit.text = "Raka"
	name_edit.max_length = 14
	name_edit.placeholder_text = "Nama kamu"
	name_edit.custom_minimum_size = Vector2(300, 48)
	name_edit.add_theme_font_size_override("font_size", 22)
	nr.add_child(name_edit)
	var br = HBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	br.add_theme_constant_override("separation", 12)
	v.add_child(br)
	btn(br, "Kembali", show_mode, "ghost", "", true, 52).custom_minimum_size = Vector2(160, 52)
	btn(br, "Mulai Main (%s)" % diff, func():
		var nm = name_edit.text.strip_edges()
		if nm == "":
			nm = "Rani" if choice.female else "Raka"
		Game.new_game(diff, nm, choice.female)
		close()
		shop.refresh_player()
		Sfx.start_music()
		toast("Halo %s! Tekan 'Buka Toko' agar pelanggan mulai datang. Klik lantai atau peralatan untuk berjalan." % nm), "success", "play", true, 52).custom_minimum_size = Vector2(320, 52)

func _mark_choice(panels, fem):
	for i in panels.size():
		var on = (i == 1) == fem
		panels[i].add_theme_stylebox_override("panel", UI.sb(UI.PAPER if on else Color(0.85, 0.8, 0.7, 0.55), 18, 4 if on else 1, UI.GOLD if on else Color("b89a5a"), 12 if on else 0, 12))

func show_title_settings():
	var v = _title_bg()
	_title_head(v, "Pengaturan")
	var bx = VBoxContainer.new()
	bx.add_theme_constant_override("separation", 12)
	bx.custom_minimum_size = Vector2(420, 0)
	var holder = CenterContainer.new()
	holder.add_child(bx)
	v.add_child(holder)
	btn(bx, "Efek suara: " + ("MATI" if Sfx.muted else "NYALA"), func():
		Sfx.muted = not Sfx.muted
		show_title_settings(), "blue", "pengaturan", true, 54)
	btn(bx, "Musik: " + ("NYALA" if Sfx.music_on else "MATI"), func():
		Sfx.set_music(not Sfx.music_on)
		show_title_settings(), "blue", "pengaturan", true, 54)
	btn(bx, "Suara ucapan: " + ("NYALA" if Voice.enabled else "MATI"), func():
		Voice.enabled = not Voice.enabled
		show_title_settings(), "blue", "pengaturan", true, 54)
	btn(bx, "Model karakter: " + ("Detail tinggi" if Models.use_glb else "Ringan (blok)"), func():
		Models.use_glb = not Models.use_glb
		show_title_settings(), "blue", "pengaturan", true, 54)
	btn(bx, "Kembali", show_start, "ghost", "", true, 52)

const TUTORIAL = [
	["Tujuan", "Kamu pemilik toko jahit. Terima pesanan, jahit dengan teliti, pilih harga yang pas, belanja bahan, dan besarkan tokomu sampai level 6."],
	["1. Pesanan masuk", "Pelanggan datang setelah toko dibuka (tombol Buka Toko). Ketuk tiket di panel kiri. Pilih Kerjakan Sekarang, Kerjakan Besok (pelanggan kembali besok pagi), Tanya Budget, atau Tolak."],
	["2. Mengerjakan jahitan", "Buka Meja Kerja, pilih pesanan, lalu kerjakan langkahnya satu per satu. Tiap langkah adalah mini-game first-person layar penuh. Makin teliti, makin tinggi persen hasilnya dan reputasi bertambah."],
	["3. Kontrol mini-game", "Mouse atau sentuh untuk menggerakkan tangan dan alat. Menjahit: tahan pedal di kanan, geser kain kiri/kanan agar jarum tepat di garis. Keyboard: A/D geser, W atau Spasi pedal, S berhenti."],
	["4. Laporan dan harga", "Setelah semua langkah selesai, baca Laporan Jahit, lalu pilih harga Murah, Normal, atau Mahal. Harga mahal untung besar tapi pelanggan bisa menawar atau pergi. Kualitas bagus membuat pelanggan lebih mau membayar."],
	["5. Bahan dan GASS MART", "Bahan habis? Belanja di GASS MART. Pilih penjual dan pengiriman (Reguler, Express, Instant). Barang yang dibeli masuk ke Inventaris setelah tiba."],
	["6. Mesin jahit", "Mesin manual sudah ada dari awal. Mesin bisa rusak setelah uangmu cukup, lalu servis di menu Upgrade. Mesin utama bisa di-upgrade supaya lebih teliti dan jarang rusak."],
	["7. Pegawai dan upgrade", "Rekrut kasir, penjahit, pemotong kain, atau petugas toko di menu Pegawai. Upgrade toko lewat menu Upgrade. Naik level butuh jumlah pesanan, reputasi, dan biaya."],
	["8. Waktu dan kejadian", "Waktu berjalan dari pagi sampai malam. Pakai tombol jeda dan percepat. Kadang ada kejadian acak: listrik padam, pesanan mendadak, toko ramai, atau kiriman terlambat."],
	["9. Berjalan di toko", "PC: klik lantai atau peralatan untuk berjalan, atau pakai WASD/panah. Android: ketuk lantai atau peralatan. Game tersimpan otomatis."],
]

func tutorial_body(parent):
	for sec in TUTORIAL:
		var c = UI.card(parent, Color("fffdf4"), Color("e6d6a8"), 14)
		var cv = vbox(c, 4)
		UI.label(cv, sec[0], 20, UI.TEAL, true)
		UI.label(cv, sec[1], 16, Color(0.25, 0.22, 0.17))

func show_tutorial():
	var v = _title_bg()
	_title_head(v, "Tutorial")
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(760, 440)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var inner = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	inner.custom_minimum_size = Vector2(740, 0)
	sc.add_child(inner)
	tutorial_body(inner)
	var bk = CenterContainer.new()
	v.add_child(bk)
	btn(bk, "Kembali", show_start, "ghost", "", true, 46).custom_minimum_size = Vector2(200, 46)

# ------------------------------------------------------------ pelanggan, tiket

func order_card(o):
	var id = o.id
	var c = UI.card(body, Color("fffdf4"), UI.status_color(o.status))
	var h = hbox(c, 12)
	var v = vbox(h, 4)
	var top = hbox(v, 8)
	UI.label(top, "#%03d  %s" % [o.id, o.name], 20, INK, true)
	UI.pill(top, o.status, UI.status_color(o.status), 13)
	if o.get("later", false):
		UI.pill(top, "BESOK", UI.GOLD, 13)
	if o.get("online", false):
		UI.pill(top, "ONLINE", Color("7a5fc4"), 13)
	UI.label(v, "%s  |  %s" % [Data.JOBS[o.job][0], o.type], 15, Color(0.3, 0.27, 0.2))
	if o.status in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"]:
		var total = float(o.hours) * 60.0
		var left = float(int(o.deadline) - Game.now())
		UI.bar(v, left / total, UI.GREEN if left > total * 0.3 else UI.RED, 10)
	btn(h, "Buka", func(): open(show_ticket.bind(id)), "blue", "pesanan", true, 46)

func design_card(parent, dm_or_order, garment, col, pattern):
	var holder = PanelContainer.new()
	holder.add_theme_stylebox_override("panel", UI.sb(Color("e9dcc0"), 14, 2, Color("c9b48a"), 0, 6))
	holder.add_child(DP.make(garment, col, pattern, 130))
	parent.add_child(holder)
	return holder

var phone_app = "home"
var phone_tab = 0

func show_phone_home():
	phone_app = "home"
	show_phone()

func phone_badges():
	var n = Game.pending_dms().size() if int(Game.s.level) >= 2 else 0
	for mi in Extra.m().missions:
		if mi.done and not mi.claimed:
			n += 1
	var ch = Extra.current_chapter()
	if ch >= 0 and Extra.chapter_done(ch):
		n += 1
	return n

func _app_icon(parent, label, ic, col, action, badge = 0):
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.custom_minimum_size = Vector2(72, 0)
	parent.add_child(v)
	var box = PanelContainer.new()
	box.custom_minimum_size = Vector2(60, 60)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_theme_stylebox_override("panel", UI.sb(col, 16, 0, Color.TRANSPARENT, 4, 10))
	v.add_child(box)
	var t = TextureRect.new()
	t.texture = UI.icon(ic)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(38, 38)
	box.add_child(t)
	var l = UI.label(v, label, 12, Color.WHITE, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if badge > 0:
		var bd = UI.pill(box, str(badge), Color("e0443a"), 11)
		bd.size_flags_horizontal = Control.SIZE_SHRINK_END
		bd.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("klik")
			action.call())
	return v

func _status_bar(parent, dark = false):
	var h = HBoxContainer.new()
	h.custom_minimum_size = Vector2(0, 26)
	parent.add_child(h)
	var fg = Color(0.1, 0.1, 0.12) if dark else Color.WHITE
	var m = int(Game.s.minute)
	var tl = UI.label(h, "%02d:%02d" % [m / 60, m % 60], 14, fg, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sp = Control.new()
	sp.custom_minimum_size = Vector2(34, 0)
	h.add_child(sp)
	var right = HBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 5)
	h.add_child(right)
	UI.label(right, "5G", 12, fg, true)
	var sig = HBoxContainer.new()
	sig.add_theme_constant_override("separation", 2)
	sig.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(sig)
	for i in 4:
		var bar = ColorRect.new()
		bar.color = fg
		bar.custom_minimum_size = Vector2(3, 4 + i * 3)
		bar.size_flags_vertical = Control.SIZE_SHRINK_END
		sig.add_child(bar)
	var bat = PanelContainer.new()
	bat.custom_minimum_size = Vector2(26, 12)
	bat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bat.add_theme_stylebox_override("panel", UI.sb(Color.TRANSPARENT, 3, 1, fg, 0, 1))
	right.add_child(bat)
	var lv = ColorRect.new()
	lv.color = Color("5fd08a")
	lv.custom_minimum_size = Vector2(18, 0)
	lv.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bat.add_child(lv)

func phone_shell(app_title, accent, home = false):
	if modal:
		modal.queue_free()
	last_title = "HP"
	modal = ColorRect.new()
	modal.color = Color(0.02, 0.04, 0.07, 0.66)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.position.x < 250:
			pass)
	ui.add_child(modal)
	var cc = CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(cc)
	var bezel = PanelContainer.new()
	# Tinggi HP menyesuaikan layar nyata (area aman), tidak pernah melewati tepi layar.
	var vs = get_viewport().get_visible_rect().size
	var safe_top = 0.0
	var safe_bottom = 0.0
	if OS.has_feature("mobile"):
		var ws = Vector2(DisplayServer.window_get_size())
		var sa = DisplayServer.get_display_safe_area()
		if ws.y > 0 and sa.size.y > 0:
			safe_top = float(sa.position.y) * vs.y / ws.y
			safe_bottom = (ws.y - float(sa.end.y)) * vs.y / ws.y
	var ph = clampf(vs.y - 84.0 - safe_top - safe_bottom, 460.0, 636.0)
	bezel.custom_minimum_size = Vector2(372, ph)
	bezel.add_theme_stylebox_override("panel", UI.sb(Color("101218"), 46, 4, Color("3a3f4a"), 22, 10))
	cc.add_child(bezel)
	var screen = PanelContainer.new()
	var scol = Color("1a1f33") if home else Color("f4f2ec")
	screen.add_theme_stylebox_override("panel", UI.sb(scol, 36, 0, Color.TRANSPARENT, 0, 0))
	screen.clip_contents = true
	bezel.add_child(screen)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	screen.add_child(v)
	# bilah atas (status + app bar)
	var top = PanelContainer.new()
	var tsb = UI.sb(Color.TRANSPARENT if home else accent, 0, 0, Color.TRANSPARENT, 0, 0)
	tsb.content_margin_left = 18
	tsb.content_margin_right = 18
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 6
	top.add_theme_stylebox_override("panel", tsb)
	v.add_child(top)
	var tv = VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	top.add_child(tv)
	_status_bar(tv, false)
	if not home:
		var bar = HBoxContainer.new()
		bar.add_theme_constant_override("separation", 8)
		tv.add_child(bar)
		var back = Button.new()
		back.text = "<"
		back.flat = true
		back.custom_minimum_size = Vector2(36, 36)
		back.add_theme_font_size_override("font_size", 24)
		back.add_theme_color_override("font_color", Color.WHITE)
		back.pressed.connect(func():
			Sfx.play("klik")
			phone_app = "home"
			show_phone())
		bar.add_child(back)
		var at = UI.label(bar, app_title, 20, Color.WHITE, true)
		at.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var holder = Control.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(holder)
	var mg = MarginContainer.new()
	mg.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		mg.add_theme_constant_override("margin_" + side, 12)
	mg.add_theme_constant_override("margin_top", 10)
	mg.add_theme_constant_override("margin_bottom", 8)
	holder.add_child(mg)
	var fade = TextureRect.new()
	var gr = Gradient.new()
	gr.set_color(0, Color(scol.r, scol.g, scol.b, 0.0))
	gr.set_color(1, Color(scol.r, scol.g, scol.b, 1.0))
	var gt = GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 24
	fade.texture = gt
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	fade.offset_top = -26
	fade.offset_bottom = 0
	holder.add_child(fade)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mg.add_child(scroll)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	# bilah navigasi
	var nav = CenterContainer.new()
	nav.custom_minimum_size = Vector2(0, 30)
	v.add_child(nav)
	var pill = Button.new()
	pill.flat = true
	pill.custom_minimum_size = Vector2(120, 22)
	var psb = UI.sb(Color(0.85, 0.85, 0.9) if home else Color(0.15, 0.15, 0.18), 5, 0, Color.TRANSPARENT, 0, 0)
	psb.content_margin_top = 2
	psb.content_margin_bottom = 2
	for st in ["normal", "hover", "pressed"]:
		pill.add_theme_stylebox_override(st, psb)
	pill.pressed.connect(func():
		Sfx.play("klik")
		if phone_app == "home":
			close()
		else:
			phone_app = "home"
			show_phone())
	var pw = Control.new()
	pw.custom_minimum_size = Vector2(120, 8)
	nav.add_child(pill)
	pill.custom_minimum_size = Vector2(120, 6)
	# lubang kamera depan
	var cam = Panel.new()
	cam.add_theme_stylebox_override("panel", UI.sb(Color.BLACK, 12, 0, Color.TRANSPARENT, 0, 0))
	cam.custom_minimum_size = Vector2(12, 12)
	cam.size = Vector2(12, 12)
	cam.position = Vector2(180, 18)
	cam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ov = Control.new()
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(ov)
	ov.add_child(cam)
	var xb = Button.new()
	xb.icon = UI.icon("tutup")
	xb.expand_icon = true
	xb.custom_minimum_size = Vector2(32, 32)
	xb.size = Vector2(32, 32)
	xb.position = Vector2(308, 62 if home else 51)
	xb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var xsb = UI.sb(Color(0, 0, 0, 0.28) if not home else Color(1, 1, 1, 0.16), 16, 0, Color.TRANSPARENT, 0, 7)
	for st in ["normal", "hover", "pressed", "focus"]:
		xb.add_theme_stylebox_override(st, xsb)
	xb.pressed.connect(func():
		Sfx.play("klik")
		close())
	ov.add_child(xb)
	return body

func phone_card(col = Color.WHITE, border = Color("e3dfd2")):
	return UI.card(body, col, border, 10)

func show_phone():
	var s = Game.s
	if phone_app == "home":
		var b = phone_shell("", Color("1a1f33"), true)
		var h = Time.get_date_dict_from_unix_time(1767225600 + (int(s.day) - 1) * 86400)
		var hm = int(s.minute)
		var ck = UI.label(body, "%02d:%02d" % [hm / 60, hm % 60], 64, Color.WHITE, true)
		ck.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var dl = UI.label(body, "Hari ke-%d  |  %02d/%02d" % [s.day, h.day, h.month], 16, Color(1, 1, 1, 0.75))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var ev = Extra.event()
		if ev != null:
			var ep = UI.pill(body, "Event: " + ev.name, Color(ev.col), 13)
			ep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var sp = Control.new()
		sp.custom_minimum_size = Vector2(0, 14)
		body.add_child(sp)
		var g = GridContainer.new()
		g.columns = 4
		g.add_theme_constant_override("h_separation", 4)
		g.add_theme_constant_override("v_separation", 14)
		body.add_child(g)
		var pdm = Game.pending_dms().size() if int(s.level) >= 2 else 0
		var mis = 0
		for mi in Extra.m().missions:
			if mi.done and not mi.claimed:
				mis += 1
		var ch = Extra.current_chapter()
		if ch >= 0 and Extra.chapter_done(ch):
			mis += 1
		_app_icon(g, "Pesan", "pesanan", Color("d6336c"), func():
			phone_app = "pesan"
			show_phone(), pdm)
		_app_icon(g, "GASS Mart", "mart", Color("ee5a2c"), func(): open(show_mart))
		_app_icon(g, "Dompet", "uang", Color("2a9d8f"), func():
			phone_app = "dompet"
			show_phone())
		_app_icon(g, "Misi", "bintang", Color("e0a100"), func():
			phone_app = "misi"
			show_phone(), mis)
		_app_icon(g, "Kontak", "pelanggan", Color("4f8f5f"), func():
			phone_app = "kontak"
			show_phone())
		_app_icon(g, "Kalender", "jam", Color("c0392b"), func():
			phone_app = "kalender"
			show_phone())
		_app_icon(g, "Prestasi", "level", Color("7a5fc4"), func():
			phone_app = "prestasi"
			show_phone())
		_app_icon(g, "Peringkat", "laporan", Color("3a78b5"), func():
			phone_app = "peringkat"
			show_phone())
		_app_icon(g, "Bank", "uang", Color("1d3b6e"), func():
			phone_app = "bank"
			show_phone())
		_app_icon(g, "Grosir", "truk", Color("8a5a2b"), func():
			phone_app = "grosir"
			show_phone())
		_app_icon(g, "Cabang", "toko", Color("0f8a8a"), func():
			phone_app = "cabang"
			show_phone())
		_app_icon(g, "Studio", "bintang", Color("c2418a"), func():
			phone_app = "foto"
			show_phone())
		current = show_phone
		return
	match phone_app:
		"pesan":
			_app_pesan()
		"dompet":
			_app_dompet()
		"misi":
			_app_misi()
		"kontak":
			_app_kontak()
		"kalender":
			_app_kalender()
		"prestasi":
			_app_prestasi()
		"peringkat":
			_app_peringkat()
		"bank":
			_app_bank()
		"grosir":
			_app_grosir()
		"cabang":
			_app_cabang()
		"foto":
			_app_foto()
	current = show_phone

func _app_pesan():
	var s = Game.s
	phone_shell("Pesan  |  @gassjahit", Color("d6336c"))
	var fc = phone_card(Color("fff0f6"), Color("f0a8c4"))
	var fh = hbox(fc, 8)
	UI.label(fh, "Toko online", 16, INK, true)
	UI.pill(fh, "%d pengikut" % int(s.get("followers", 50)), UI.BLUE, 12)
	if int(s.level) < 2:
		text("Pesan desain dari sosmed mulai masuk di level 2. Naikkan level tokomu dulu.", 15)
		return
	var any = false
	for d in s.dms:
		if d.status != "baru":
			continue
		any = true
		var dm = d
		var c = phone_card(Color.WHITE, Color("d8d2f0"))
		var v = vbox(c, 6)
		var top = hbox(v, 6)
		UI.label(top, dm.handle, 16, INK, true)
		UI.pill(top, dm.platform, Color("7a5fc4"), 11)
		var h = hbox(v, 8)
		design_card(h, dm, dm.garment, dm.color, dm.pattern)
		var tv = vbox(h, 3)
		var bub = PanelContainer.new()
		bub.add_theme_stylebox_override("panel", UI.sb(Color("e9e6f7"), 14, 0, Color.TRANSPARENT, 0, 8))
		tv.add_child(bub)
		var bl = UI.label(bub, "Halo kak! Aku mau bikin %s warna %s motif %s. %s" % [DP.NAMES[dm.garment].to_lower(), dm.color_name.to_lower(), dm.pattern, dm.note], 13, Color(0.2, 0.18, 0.3))
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI.label(tv, "Budget %s  |  %d hari" % [Game.rp(dm.budget), dm.days], 13, INK, true)
		var miss = []
		var need = Data.JOBS[dm.job][6]
		for k in need:
			if Game.stock(k) < need[k]:
				miss.append("%s x%d" % [Data.ITEMS[k][0], need[k] - Game.stock(k)])
		if not miss.is_empty():
			var ml = UI.label(v, "Bahan kurang: " + ", ".join(miss), 12, UI.RED)
			ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var r = hbox(v, 6)
		btn(r, "Terima", func():
			Game.dm_reply(dm, "terima")
			redraw(), "success", "", true, 38)
		btn(r, "Tawar", func():
			Game.dm_reply(dm, "tawar")
			redraw(), "gold", "", not dm.haggled, 38)
		btn(r, "Tolak", func():
			Game.dm_reply(dm, "tolak")
			redraw(), "danger", "", true, 38)
	if not any:
		text("Belum ada pesan baru. Makin banyak pengikut, makin sering ada pesanan desain.", 15)
	var active = Game.active_orders().filter(func(o): return o.get("online", false))
	if not active.is_empty():
		text("Pesanan online berjalan", 17, INK, true)
		for o in active:
			order_card(o)

func _app_dompet():
	var s = Game.s
	phone_shell("Dompet GASS", Color("2a9d8f"))
	var c = phone_card(Color("e6f7f3"), Color("9fd8cc"))
	var v = vbox(c, 2)
	UI.label(v, "Saldo toko", 14, Color(0.3, 0.3, 0.3))
	UI.label(v, Game.rp(s.money), 32, Color("1f6f66"), true)
	var today = Game.summary(s.day, s.day)
	UI.label(v, "Hari ini: masuk %s | keluar %s" % [Game.rp(today.income), Game.rp(today.expense)], 13, INK)
	var pm = phone_card()
	var pv = vbox(pm, 2)
	UI.label(pv, "Metode pembayaran diterima", 14, INK, true)
	UI.label(pv, "Tunai: selalu   |   QRIS: %s   |   Kartu debit: %s" % ["aktif" if Game.stock("qris") > 0 else "belum ada", "aktif" if Game.stock("mesin_edc") > 0 else "belum ada"], 12, Color(0.3, 0.3, 0.3))
	text("Mutasi terakhir", 16, INK, true)
	var n = 0
	for i in range(s.ledger.size() - 1, -1, -1):
		var t = s.ledger[i]
		var rc = phone_card(Color.WHITE, Color("e6e2d6"))
		var rh = hbox(rc, 6)
		var lv = vbox(rh, 0)
		UI.label(lv, str(t.note), 13, INK, true)
		UI.label(lv, "%s | Hari %d" % [t.cat, t.day], 11, Color(0.4, 0.4, 0.4))
		var al = UI.label(rh, ("+" if t.amount >= 0 else "") + Game.rp(t.amount), 14, UI.GREEN.darkened(0.15) if t.amount >= 0 else UI.RED, true)
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n += 1
		if n >= 14:
			break
	btn(body, "Buka Laporan Keuangan", func(): open(show_finance), "blue", "laporan", true, 44)

func _app_misi():
	phone_shell("Misi", Color("e0a100"))
	var tabs = hbox(body, 6)
	for i in 2:
		var ti = i
		btn(tabs, ["Harian", "Cerita"][i], func():
			phone_tab = ti
			redraw(), "gold" if phone_tab == i else "ghost", "", true, 38)
	if phone_tab == 0:
		var list = Extra.m().missions
		if list.is_empty():
			text("Belum ada misi hari ini.", 15)
		for i in list.size():
			var mi = list[i]
			var idx = i
			var c = phone_card(Color("fff8e0") if not mi.claimed else Color("e8f3ea"), Color("e0c27a"))
			var v = vbox(c, 4)
			var tl = UI.label(v, mi.text, 14, INK, true)
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var prog = minf(float(mi.goal), Extra.stat(mi.key) - float(mi.base))
			UI.bar(v, prog / float(mi.goal), UI.GOLD, 8)
			UI.label(v, "%d/%d   Hadiah %s" % [int(prog), int(mi.goal), Game.rp(mi.reward)], 12, Color(0.3, 0.3, 0.3))
			if mi.claimed:
				UI.pill(v, "SUDAH DIKLAIM", UI.GREEN, 11)
			else:
				btn(v, "Klaim", func():
					Extra.claim_mission(idx)
					redraw(), "success", "centang", mi.done, 38)
	else:
		var cur = Extra.current_chapter()
		for i in Data.CHAPTERS.size():
			var chp = Data.CHAPTERS[i]
			var claimed = Extra.m().chapters.has(str(i))
			if not claimed and i != cur:
				continue
			var idx = i
			var c = phone_card(Color("eef2fb") if not claimed else Color("e8f3ea"), Color("a8b8dc"))
			var v = vbox(c, 4)
			UI.label(v, "Bab %d: %s" % [i + 1, chp[0]], 16, INK, true)
			var dl = UI.label(v, chp[1], 13, Color(0.3, 0.3, 0.3))
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			UI.bar(v, Extra.chapter_progress(i), UI.BLUE, 8)
			UI.label(v, "Hadiah %s%s" % [Game.rp(chp[4]), (" + reputasi %.2f" % chp[5]) if chp[5] > 0 else ""], 12, INK, true)
			if claimed:
				UI.pill(v, "SELESAI", UI.GREEN, 11)
			else:
				btn(v, "Klaim hadiah", func():
					Extra.claim_chapter(idx)
					redraw(), "success", "centang", Extra.chapter_done(i), 38)
		if cur < 0:
			text("Semua bab cerita selesai. Kamu sudah jadi juragan jahit!", 15, UI.GREEN.darkened(0.2), true)

func _app_kontak():
	phone_shell("Kontak Langganan", Color("4f8f5f"))
	var reg = Extra.m().reg
	for id in Data.NPCS:
		var n = Data.NPCS[id]
		var r = reg.get(id, {"stage": 0, "love": 0, "visits": 0})
		var locked = int(Game.s.level) < int(n.get("min_level", 1))
		var c = phone_card(Color.WHITE if not locked else Color("ececec"), Color("c9dccb"))
		var v = vbox(c, 3)
		var top = hbox(v, 6)
		UI.label(top, n.name, 17, INK, true)
		UI.pill(top, n.type, UI.TEAL, 11)
		var bl = UI.label(v, n.bio, 12, Color(0.3, 0.3, 0.3))
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if locked:
			UI.label(v, "Terbuka di level %d" % n.min_level, 12, UI.RED)
			continue
		var hearts = ""
		for i in 5:
			hearts += "♥" if i < int(r.love) else "♡"
		UI.label(v, "Kedekatan  " + hearts, 15, Color("d6336c"), true)
		var stg = int(r.stage)
		if stg >= 3:
			UI.pill(v, "CERITA TAMAT", UI.GREEN, 11)
		else:
			var tl = UI.label(v, "Cerita %d/3: \"%s\"" % [stg + 1, n.stages[stg][1]], 12, INK)
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			UI.label(v, "Sedang di toko" if Extra.npc_active(id) else "Belum datang", 12, UI.BLUE if Extra.npc_active(id) else Color(0.4, 0.4, 0.4), true)

func _app_kalender():
	var s = Game.s
	phone_shell("Kalender dan Saingan", Color("c0392b"))
	var c = phone_card(Color("fff0ee"), Color("e8b0a8"))
	var v = vbox(c, 3)
	UI.label(v, "Hari ke-%d  |  hari %d dari %d dalam setahun" % [s.day, Extra.day_of_year(), Data.YEAR_DAYS], 14, INK, true)
	var ev = Extra.event()
	if ev != null:
		UI.pill(v, "EVENT: " + ev.name, Color(ev.col), 13)
		var tl = UI.label(v, "%s Pesanan x%.2f, budget pelanggan x%.2f. Berakhir hari %d." % [ev.tip, ev.spawn, ev.budget, ev.to], 12, INK)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		UI.label(v, "Tidak ada event hari ini.", 13, Color(0.3, 0.3, 0.3))
	var nx = Extra.next_event()
	if nx[0] != null:
		UI.label(v, "Berikutnya: %s dalam %d hari" % [nx[0].name, nx[1]], 13, INK, true)
	var rc = phone_card(Color("fff8e0"), Color("e0c27a"))
	var rv = vbox(rc, 4)
	UI.label(rv, "Saingan", 17, INK, true)
	if not Extra.rival_active():
		var l = UI.label(rv, "Saingan baru muncul setelah level 2 dan hari ke-8.", 13, Color(0.3, 0.3, 0.3))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		var r = Extra.m().rival
		UI.label(rv, str(r.get("name", "")), 16, UI.RED, true)
		var nl = UI.label(rv, str(r.get("news", "")), 13, INK)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var press = Extra.rival_pressure()
		UI.label(rv, "Tekanan saingan: pelanggan %d%% lebih sepi" % int(press * 100), 13, INK, true)
		UI.bar(rv, press / 0.45, UI.RED, 8)
		var tips = []
		tips.append("Reputasi %.1f (lawan %.1f)" % [s.rep, float(r.rep)])
		tips.append("Pegawai terlatih: %d" % Extra.trained_count())
		tips.append("Dekorasi interior: %s" % ("ya" if "interior" in s.upgrades else "belum"))
		var tl2 = UI.label(rv, "Cara menang: reputasi lebih tinggi, latih pegawai, dekorasi interior, atau promo.  " + "  |  ".join(tips), 12, Color(0.3, 0.3, 0.3))
		tl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var pb = btn(rv, "Promo dan Iklan IG (%s)" % ("aktif hari ini" if Extra.promo_active() else Game.rp(150000)), func():
			if not Extra.buy_promo():
				toast("Tidak bisa: uang kurang atau promo sudah aktif.")
			redraw(), "gold", "uang", not Extra.promo_active(), 42)

func _app_prestasi():
	phone_shell("Prestasi", Color("7a5fc4"))
	var got = Extra.m().ach.size()
	text("Terbuka %d dari %d" % [got, Data.ACHIEVEMENTS.size()], 15, INK, true)
	for id in Data.ACHIEVEMENTS:
		var a = Data.ACHIEVEMENTS[id]
		var done = Extra.m().ach.has(id)
		var c = phone_card(Color("efe9ff") if done else Color.WHITE, Color("c4b8e8"))
		var v = vbox(c, 3)
		var t = hbox(v, 6)
		UI.label(t, a[0], 15, INK, true)
		if done:
			UI.pill(t, "TERBUKA", UI.GREEN, 11)
		var dl = UI.label(v, a[1], 12, Color(0.3, 0.3, 0.3))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not done:
			UI.bar(v, minf(1.0, Extra.stat(a[2]) / float(a[3])), Color("7a5fc4"), 6)

func _app_peringkat():
	phone_shell("Peringkat", Color("3a78b5"))
	var c = phone_card(Color("eaf2fb"), Color("a8c2e0"))
	var v = vbox(c, 3)
	UI.label(v, "Skor kamu sekarang", 13, Color(0.3, 0.3, 0.3))
	UI.label(v, str(Extra.score()), 30, Color("2a5a8a"), true)
	UI.label(v, "Uang + pesanan + reputasi + level + lamanya bertahan", 11, Color(0.4, 0.4, 0.4))
	btn(body, "Bagikan ke Instagram", func():
		DisplayServer.clipboard_set(Extra.share_text())
		toast("Teks skor disalin. Tempel di story atau DM IG.")
		OS.shell_open(Cfg.IG_URL), "mart", "pesanan", true, 42)
	text("Papan rekor perangkat ini", 16, INK, true)
	var recs = Extra.records()
	if recs.is_empty():
		text("Belum ada rekor. Rekor tersimpan saat hari berganti.", 13)
	var i = 1
	for r in recs:
		var rc = phone_card(Color.WHITE, Color("e0e0e0"))
		var rh = hbox(rc, 6)
		var rk = UI.label(rh, "%d." % i, 16, Color("2a5a8a"), true)
		rk.custom_minimum_size = Vector2(22, 0)
		var rv = vbox(rh, 0)
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.label(rv, str(r.name), 14, INK, true)
		UI.label(rv, "%s, level %d, hari %d" % [r.diff, int(r.level), int(r.day)], 11, Color(0.4, 0.4, 0.4))
		var sc = UI.label(rh, Game.rp(int(r.score)).replace("Rp", ""), 14, Color("2a5a8a"), true)
		sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		i += 1

# ---------- aplikasi HP v0.9 ----------
func _kv(parent, k, v, vcol = Color("1d3b6e")):
	var h = HBoxContainer.new()
	parent.add_child(h)
	var kl = UI.label(h, k, 13, Color(0.35, 0.35, 0.35))
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vl = UI.label(h, v, 14, vcol, true)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _app_bank():
	var s = Game.s
	var b = Extra.bank()
	phone_shell("Bank GASS", Color("1d3b6e"))
	var c = phone_card(Color("e8eef8"), Color("a9bbd8"))
	var v = vbox(c, 3)
	UI.label(v, "Tabungan", 13, Color(0.3, 0.3, 0.3))
	UI.label(v, Game.rp(b.savings), 28, Color("1d3b6e"), true)
	UI.label(v, "Bunga 0,4% per hari, maksimal dihitung dari Rp5.000.000.", 11, Color(0.4, 0.4, 0.4))
	var r1 = hbox(v, 6)
	for amt in [200000, 1000000]:
		var a = amt
		var bt = btn(r1, "Setor %s" % Game.rp(a).replace("Rp", ""), func():
			var e = Extra.deposit(a)
			toast(e if e != "" else "Tabungan bertambah.")
			show_phone(), "success", "", s.money >= a, 38)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.add_theme_font_size_override("font_size", 13)
	var r2 = hbox(v, 6)
	for amt2 in [200000, 1000000]:
		var a2 = amt2
		var bt2 = btn(r2, "Tarik %s" % Game.rp(a2).replace("Rp", ""), func():
			var e = Extra.withdraw(a2)
			toast(e if e != "" else "Uang ditarik.")
			show_phone(), "blue", "", int(b.savings) >= a2, 38)
		bt2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt2.add_theme_font_size_override("font_size", 13)
	# pinjaman
	var lc = phone_card(Color("fff4e0"), Color("e6c98a"))
	var lv = vbox(lc, 4)
	UI.label(lv, "Pinjaman modal", 16, INK, true)
	if int(b.loan) > 0:
		_kv(lv, "Sisa utang", Game.rp(b.loan), UI.RED)
		_kv(lv, "Cicilan per hari", Game.rp(b.daily))
		_kv(lv, "Sisa waktu", "%d hari" % int(b.left))
		if int(b.late) > 0:
			UI.label(lv, "Telat bayar %d kali. Utang bertambah dan reputasi turun." % int(b.late), 12, UI.RED, true)
		var lr = hbox(lv, 6)
		var p1 = btn(lr, "Bayar 500rb", func():
			var e = Extra.repay(500000)
			toast(e if e != "" else "Pembayaran diterima.")
			show_phone(), "gold", "", s.money >= 100000, 38)
		p1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p1.add_theme_font_size_override("font_size", 13)
		var p2 = btn(lr, "Lunasi", func():
			var e2 = Extra.repay(int(b.loan))
			toast(e2 if e2 != "" else "Lunas!")
			show_phone(), "success", "", s.money >= int(b.loan), 38)
		p2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p2.add_theme_font_size_override("font_size", 13)
	else:
		UI.label(lv, "Bunga flat 12%. Cicilan dipotong otomatis tiap tutup toko. Telat bayar mengurangi reputasi.", 12, Color(0.35, 0.3, 0.2))
		for o in Extra.loan_options():
			var oi = o
			var ok = int(s.level) >= int(oi.need)
			var lb = btn(lv, "Pinjam %s (%d hari)%s" % [Game.rp(oi.amount), oi.days, "" if ok else "  Lv %d" % oi.need], func():
				var e = Extra.take_loan(oi.i)
				toast(e if e != "" else "Pinjaman cair.")
				show_phone(), "primary", "", ok, 38)
			lb.add_theme_font_size_override("font_size", 13)
	# asuransi
	var ic = phone_card(Color("eaf6ea"), Color("9fcf9f"))
	var iv = vbox(ic, 4)
	UI.label(iv, "Asuransi toko", 16, INK, true)
	if Extra.insured():
		UI.label(iv, "Aktif sampai hari ke-%d. Mengganti 80%% kain rusak dan 70%% kerugian pencurian." % int(b.ins_until), 12, Color("2a6a2a"), true)
	else:
		UI.label(iv, "Belum aktif. Banjir, tikus, dan pencuri bisa membuat rugi besar.", 12, Color(0.35, 0.35, 0.35))
	var ib = btn(iv, "%s %d hari (%s)" % ["Perpanjang" if Extra.insured() else "Beli", Data.INSURANCE_DAYS, Game.rp(Data.INSURANCE_PRICE)], func():
		var e = Extra.buy_ins()
		toast(e if e != "" else "Asuransi aktif.")
		show_phone(), "success", "", s.money >= Data.INSURANCE_PRICE, 38)
	ib.add_theme_font_size_override("font_size", 13)

func _app_grosir():
	var s = Game.s
	phone_shell("Pemasok Grosir", Color("8a5a2b"))
	var nc = phone_card(Color("fff4e0"), Color("e6c98a"))
	var nv = vbox(nc, 2)
	UI.label(nv, "Harga kain naik-turun tiap hari", 14, INK, true)
	var nw = Extra.m().news
	UI.label(nv, nw if nw != "" else "Beli saat murah, simpan untuk pesanan besar. Minimal %d lembar." % Data.BULK_MIN, 12, Color(0.35, 0.3, 0.2))
	for id in Data.FABRICS:
		var fid = id
		var c = phone_card()
		var h = hbox(c, 8)
		var ph = TextureRect.new()
		ph.custom_minimum_size = Vector2(54, 54)
		ph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.add_child(ph)
		Photos.attach(fid, ph)
		var vv = vbox(h, 1)
		vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.label(vv, Data.ITEMS[fid][0].replace(" 1m", ""), 14, INK, true)
		var tr = Extra.mkt_trend(fid)
		var ptxt = "%s / lembar" % Game.rp(Extra.bulk_price(fid))
		UI.label(vv, ptxt, 12, Color(0.35, 0.35, 0.35))
		var mm = Extra.mkt_mult(fid)
		var tcol = UI.RED if tr > 0 else (UI.GREEN.darkened(0.2) if tr < 0 else Color(0.4, 0.4, 0.4))
		UI.label(vv, "%s  |  stok %d" % [("Naik" if tr > 0 else ("Turun" if tr < 0 else "Stabil")) + " (%d%%)" % int(round(mm * 100)), Game.stock(fid)], 11, tcol, true)
		var bq = VBoxContainer.new()
		bq.add_theme_constant_override("separation", 3)
		h.add_child(bq)
		for q in [10, 25]:
			var qq = q
			var bb = btn(bq, "x%d" % qq, func():
				var e = Extra.buy_bulk(fid, qq)
				toast(e if e != "" else "Kain masuk gudang (x%d)." % qq)
				show_phone(), "success", "", s.money >= Extra.bulk_price(fid) * qq, 30)
			bb.custom_minimum_size = Vector2(58, 30)
			bb.add_theme_font_size_override("font_size", 13)

func _app_cabang():
	var s = Game.s
	phone_shell("Cabang Toko", Color("0f8a8a"))
	var b = Extra.m().branch
	if not Extra.branch_open():
		var c = phone_card(Color("e4f5f5"), Color("98d0d0"))
		var v = vbox(c, 4)
		UI.label(v, "Buka cabang kedua", 18, INK, true)
		UI.label(v, "Toko di kota lain yang dijalankan manajer. Menghasilkan uang tiap hari tanpa kamu kerjakan sendiri. Hasil tergantung skill manajer, reputasi, dan strategi.", 12, Color(0.3, 0.3, 0.3))
		_kv(v, "Harga", Game.rp(Data.BRANCH_PRICE))
		_kv(v, "Syarat", "Level 4")
		var bb = btn(v, "Buka Cabang", func():
			var e = Extra.branch_buy()
			toast(e if e != "" else "Cabang dibuka!")
			show_phone(), "success", "toko", int(s.level) >= 4 and s.money >= Data.BRANCH_PRICE, 42)
		bb.add_theme_font_size_override("font_size", 15)
		return
	var c2 = phone_card(Color("e4f5f5"), Color("98d0d0"))
	var v2 = vbox(c2, 3)
	var th = hbox(v2, 6)
	UI.label(th, "Cabang level %d" % int(b.level), 17, INK, true)
	UI.pill(th, "Total %s" % Game.rp(b.total), Color("0f8a8a"), 11)
	UI.label(v2, str(b.note), 12, Color(0.3, 0.3, 0.3))
	if b.manager.is_empty():
		UI.label(v2, "Belum ada manajer. Pilih salah satu:", 13, UI.RED, true)
		for i in b.cand.size():
			var ci = i
			var cd = b.cand[i]
			var cb = btn(v2, "%s  |  skill %d  |  %s/hari" % [cd.name, int(cd.skill), Game.rp(cd.wage)], func():
				var e = Extra.branch_hire(ci)
				toast(e if e != "" else "Manajer diangkat.")
				show_phone(), "blue", "pegawai", true, 38)
			cb.add_theme_font_size_override("font_size", 12)
	else:
		_kv(v2, "Manajer", "%s (skill %d)" % [b.manager.name, int(b.manager.skill)])
		_kv(v2, "Perkiraan pemasukan", Game.rp(Extra.branch_gross()))
		_kv(v2, "Biaya harian", Game.rp(Extra.branch_cost()))
		_kv(v2, "Hari lalu", ("+" if int(b.last) >= 0 else "") + Game.rp(b.last), UI.GREEN.darkened(0.2) if int(b.last) >= 0 else UI.RED)
		var sc = phone_card()
		var sv = vbox(sc, 4)
		UI.label(sv, "Strategi", 15, INK, true)
		var sr = hbox(sv, 4)
		for stid in Data.BRANCH_STRATEGY:
			var sid = stid
			var on = b.strategy == sid
			var sb2 = btn(sr, Data.BRANCH_STRATEGY[sid][0], func():
				Extra.branch_set(sid)
				show_phone(), "gold" if on else "ghost", "", true, 36)
			sb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sb2.add_theme_font_size_override("font_size", 12)
		UI.label(sv, Data.BRANCH_STRATEGY[b.strategy][3], 11, Color(0.4, 0.4, 0.4))
		if int(b.level) < 3:
			var cost = Data.BRANCH_UPGRADE[int(b.level) + 1]
			var ub = btn(body, "Upgrade cabang (%s)" % Game.rp(cost), func():
				var e = Extra.branch_upgrade()
				toast(e if e != "" else "Cabang di-upgrade.")
				show_phone(), "success", "upgrade", s.money >= cost, 40)
			ub.add_theme_font_size_override("font_size", 14)
		btn(body, "Ganti manajer", func():
			Extra.branch_fire()
			show_phone(), "danger", "", true, 36)

func _photo_scene(w, h, bgcol, prop, rot):
	var c = SubViewportContainer.new()
	c.custom_minimum_size = Vector2(w, h)
	c.stretch = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(w, h)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	c.add_child(vp)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = bgcol
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff0dc")
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 0.9
	vp.add_child(sun)
	var fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, -140, 0)
	fill.light_energy = 0.35
	vp.add_child(fill)
	var fem = bool(Game.s.get("female", false))
	var ch = Models.character({"type": "Pemain", "skin": "e0ac84", "hair": "1b1512", "female": fem})
	Models.accessorize(ch, str(Extra.m().outfit))
	ch.position = Vector3(-0.32, 0, 0)
	ch.rotation_degrees.y = rot
	vp.add_child(ch)
	Models.cyl(vp, Vector3(0, -0.02, 0), 1.2, 0.04, "d9d0bd")
	if prop != "":
		var pm = Models.product(prop)
		Models.fit(pm, 0.55)
		pm.position += Vector3(0.55, 0.3, 0.15)
		pm.rotation_degrees.y = -20
		vp.add_child(pm)
	var cam = Camera3D.new()
	cam.fov = 30
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, 3.4), Vector3(0.05, 0.9, 0))
	c.set_meta("vp", vp)
	return c

func _app_foto():
	var s = Game.s
	phone_shell("Studio Foto", Color("c2418a"))
	var ps = photo_state
	var bgcol = Color(Data.BACKDROPS[ps.bg][1])
	var frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.sb(Color("ffffff"), 12, 0, Color.TRANSPARENT, 4, 5))
	body.add_child(frame)
	var scn = _photo_scene(310, 290, bgcol, ps.prop, ps.rot)
	frame.add_child(scn)
	var vp = scn.get_meta("vp")
	var rr = hbox(body, 6)
	var l1 = btn(rr, "< Putar", func():
		ps.rot -= 25.0
		show_phone(), "blue", "", true, 38)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l2 = btn(rr, "Putar >", func():
		ps.rot += 25.0
		show_phone(), "blue", "", true, 38)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var shot = btn(body, "Jepret Foto", func():
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img = vp.get_texture().get_image()
		if img == null or img.is_empty():
			toast("Foto gagal diambil.")
			return
		var n = int(Extra.m().stats.get("foto", 0)) + 1
		img.save_png("user://foto_%d.png" % n)
		Sfx.play("notif")
		var first = Extra.photo_taken()
		toast("Foto tersimpan. %s" % ("Pengikut +20 dan reputasi naik." if first else "Bonus harian sudah diambil."))
		show_phone(), "success", "bintang", true, 46)
	shot.add_theme_font_size_override("font_size", 16)
	text("Latar", 13, INK, true)
	var bgr = HFlowContainer.new()
	bgr.add_theme_constant_override("h_separation", 5)
	bgr.add_theme_constant_override("v_separation", 5)
	body.add_child(bgr)
	for k in Data.BACKDROPS:
		var kk = k
		var on = ps.bg == kk
		var bt = btn(bgr, Data.BACKDROPS[kk][0], func():
			ps.bg = kk
			show_phone(), "gold" if on else "ghost", "", true, 32)
		bt.add_theme_font_size_override("font_size", 11)
	text("Properti", 13, INK, true)
	var pr = HFlowContainer.new()
	pr.add_theme_constant_override("h_separation", 5)
	pr.add_theme_constant_override("v_separation", 5)
	body.add_child(pr)
	var props = [["", "Tanpa"], ["katun", "Katun"], ["denim", "Denim"], ["satin", "Satin"], ["linen", "Linen"], ["mesin_bordir", "Bordir"], ["mesin_sablon", "Sablon"]]
	for pp in props:
		var pid = pp[0]
		var on2 = ps.prop == pid
		var pb = btn(pr, pp[1], func():
			ps.prop = pid
			show_phone(), "gold" if on2 else "ghost", "", true, 32)
		pb.add_theme_font_size_override("font_size", 11)
	btn(body, "Bagikan ke Instagram", func():
		DisplayServer.clipboard_set("Suasana di toko jahit aku di GASS JAHIT! %s" % Extra.share_text())
		toast("Teks disalin. Unggah fotomu dari galeri.")
		OS.shell_open(Cfg.IG_URL), "mart", "pesanan", true, 40)
	UI.label(body, "Foto tersimpan di folder data game (user://foto_N.png).", 10, Color(0.45, 0.45, 0.45))

var photo_state = {"bg": "krem", "prop": "katun", "rot": 15.0}

func show_customers():
	window("Pelanggan & Ulasan", "pelanggan")
	var waiting = Game.active_orders()
	if waiting.is_empty():
		text("Belum ada pelanggan. Tekan Buka Toko (jam 08:00-20:00) dan tunggu mereka datang lewat pintu.", 18)
	for o in waiting:
		order_card(o)
	text("Ulasan terbaru", 24, INK, true)
	if Game.s.reviews.is_empty():
		text("Belum ada ulasan.", 16)
	for r in Game.s.reviews.slice(0, 10):
		var c = UI.card(body, Color("fffdf4"))
		var v = vbox(c, 3)
		var t = hbox(v, 8)
		UI.label(t, r.who, 17, INK, true)
		UI.stars(t, r.stars, 18)
		UI.label(v, "\"%s\"" % r.text, 16, Color(0.3, 0.27, 0.2))

func show_bench():
	window("Meja Kerja", "meja")
	var list = Game.active_orders().filter(func(o): return o.status in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"])
	if list.is_empty():
		text("Tidak ada pekerjaan. Terima pesanan pelanggan dulu di menu Pelanggan.", 18)
	for o in list:
		order_card(o)

func show_ticket(id):
	var o = Game.get_order(id)
	if o == null:
		close()
		return
	var j = Data.JOBS[o.job]
	window("TICKET #%03d" % o.id, "pesanan")
	var c = UI.card(body, Color("fffdf4"), UI.status_color(o.status))
	var v = vbox(c, 8)
	var top = hbox(v, 10)
	UI.label(top, j[0], 26, INK, true)
	UI.pill(top, o.status, UI.status_color(o.status), 15)
	UI.label(v, "Pelanggan: %s (%s)   |   Kesulitan %d/5   |   Estimasi %s - %s" % [o.name, o.type, j[4], Game.rp(Game.price(o, 0)), Game.rp(Game.price(o, 2))], 16, Color(0.3, 0.27, 0.2))
	var q = UI.card(v, Color("fff1c9"), Color("e0c27a"))
	if o.get("design"):
		var qh = hbox(q, 14)
		design_card(qh, o, o.design.garment, o.design.color, o.design.pattern)
		var qv = vbox(qh, 4)
		UI.label(qv, "Desain dari %s (%s)" % [o.name, o.get("platform", "")], 18, INK, true)
		UI.label(qv, "Warna %s, motif %s. %s" % [o.design.color_name, o.design.pattern, o.design.note], 16, Color(0.3, 0.27, 0.2))
		UI.label(qv, "Harga disepakati %s" % Game.rp(o.price), 16, INK, true)
	else:
		UI.label(q, "\"%s\"" % j[1], 20, INK)
	if o.status == "Baru":
		UI.label(v, "Waktu pengerjaan yang diminta: %d jam" % o.hours, 17, INK)
		var r = row(body)
		btn(r, "Kerjakan Sekarang", func():
			Game.accept(o)
			redraw(), "success", "centang")
		btn(r, "Kerjakan Besok", func():
			Game.accept(o, true)
			close(), "gold", "jam")
		btn(r, "Tanya Budget", func(): toast("%s: \"Kira-kira budget saya %s, Kak.\"" % [o.name, Game.rp(o.budget)]), "blue", "uang")
		btn(r, "Tolak", func():
			Game.cancel(o, "Pesanan ditolak.", 0.02)
			close(), "danger", "tutup")
		return
	var left = int(o.deadline) - Game.now()
	var total = float(o.hours) * 60.0
	UI.label(v, "Sisa waktu: %s" % ("%d jam %d menit" % [left / 60, left % 60] if left > 0 else "TERLAMBAT"), 16, UI.RED if left <= 0 else INK, true)
	UI.bar(v, left / total, UI.GREEN if left > total * 0.3 else UI.RED, 12)
	text("Bahan", 20, INK, true)
	var mr = HFlowContainer.new()
	mr.add_theme_constant_override("h_separation", 10)
	body.add_child(mr)
	for k in j[6]:
		var ok = Game.stock(k) >= j[6][k] or o.used
		var mc = UI.card(mr, Color("fffdf4") if ok else Color("ffe0d8"), Color("d8c79a") if ok else UI.RED, 6)
		var mh = hbox(mc, 6)
		mh.add_child(photo(k, 40))
		UI.label(mh, "%s x%d\nstok %d" % [Data.ITEMS[k][0], j[6][k], Game.stock(k)], 14, INK)
	text("Langkah pengerjaan", 20, INK, true)
	for i in j[5].size():
		var sc = UI.card(body, Color("fffdf4") if i != int(o.step) else Color("e6f3ee"), Color("d8c79a") if i != int(o.step) else UI.TEAL, 8)
		var sh = hbox(sc, 10)
		var done_i = i < o.scores.size()
		var num = UI.pill(sh, str(i + 1) if not done_i else "OK", UI.GREEN if done_i else UI.TEAL if i == int(o.step) else Color("9a9488"), 14)
		UI.label(sh, Data.STEP_NAMES[j[5][i]], 18, INK, i == int(o.step))
		if done_i:
			var g = Game.grade(o.scores[i])
			UI.pill(sh, "%s %d%%" % [g, o.scores[i]], UI.grade_color(g), 13)
	if o.status in ["Menunggu", "Sedang dikerjakan", "Menunggu bahan"]:
		if o.who != "":
			text("Sedang ditangani " + o.who.get_slice("#", 0), 18, INK, true)
			btn(body, "Ambil alih", func():
				o.who = ""
				redraw(), "gold")
			return
		if not o.get("later", false) and not o.used:
			btn(body, "Tunda sampai besok", func():
				Game.postpone(o)
				close(), "ghost", "jam")
		var why = Game.block_reason(o)
		if why != "":
			var wc = UI.card(body, Color("ffe0d8"), UI.RED)
			UI.label(wc, why, 18, INK, true)
			btn(body, "Buka GASS MART", func(): open(show_mart), "mart", "mart")
		else:
			var kb = btn(body, "Kerjakan: " + Data.STEP_NAMES[j[5][int(o.step)]], func(): start_step(o.id), "gold", "gunting", true, 60)
			kb.add_theme_font_size_override("font_size", 22)
		for i in Game.s.employees.size():
			var e = Game.s.employees[i]
			if e.role == "Penjahit":
				btn(body, "Serahkan ke " + e.name, func():
					Game.assign(o, i)
					redraw(), "blue", "pegawai")
	elif o.get("online", false) and o.status == "Selesai":
		btn(body, "Kirim ke %s" % o.name, func():
			Game.ship_online(o)
			close(), "success", "truk", true, 56)
	elif o.status in ["Selesai", "Menunggu pembayaran"]:
		btn(body, "Lihat Laporan Jahit", func(): open(show_report.bind(o.id)), "gold", "laporan", true, 56)

func start_step(id):
	var o = Game.get_order(id)
	if o == null or Game.block_reason(o) != "" or not Game.consume(o):
		redraw()
		return
	var step = Data.JOBS[o.job][5][int(o.step)]
	close()
	var tool_bonus = 1.0 + 0.05 * Game.stock("lampu") + Game.machine_bonus()
	if (step == "potong" and Game.stock("gunting") > 0) or (step == "ukur" and Game.stock("meteran") > 0) or (step == "jahit" and Game.stock("mesin_listrik") > 0 and Game.s.blackout == 0):
		tool_bonus += 0.25
	var mach = "mesin_listrik" if Game.stock("mesin_listrik") > 0 and Game.s.blackout == 0 else "mesin_manual"
	if fs:
		fs.queue_free()
	# Layar penuh hitam: mini-game first-person mengisi seluruh layar.
	fs = ColorRect.new()
	fs.color = Color("14100c")
	fs.set_anchors_preset(Control.PRESET_FULL_RECT)
	fs.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(fs)
	var game = MiniGame.new()
	# Kesulitan: toleransi diperketat (lebih sulit), makin sulit untuk pekerjaan berkesulitan tinggi.
	var hardness = 0.78 - 0.05 * (int(Data.JOBS[o.job][4]) - 1)
	game.setup(step, Game.diff().tolerance * tool_bonus * hardness, Game.diff().hints, fabric_color(o), mach, fabric_kind(o))
	game.set_anchors_preset(Control.PRESET_FULL_RECT)
	fs.add_child(game)
	var bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.position = Vector2(12, 46)
	fs.add_child(bar)
	var chip = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UI.sb(Color(0.1, 0.08, 0.06, 0.85), 12, 0, Color.TRANSPARENT, 0, 8))
	bar.add_child(chip)
	var cl = UI.label(chip, "%s  #%03d" % [Data.STEP_NAMES[step], o.id], 18, Color("f6ecd2"), true)
	cl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var xb = btn(bar, "Keluar", func():
		game.finished = true
		fs.queue_free()
		fs = null
		toast("Langkah dibatalkan, bahan sudah terpakai."), "danger", "tutup", true, 44)
	xb.custom_minimum_size = Vector2(110, 40)
	game.done.connect(func(score):
		Game.finish_step(o, score, game.t)
		await get_tree().create_timer(0.9).timeout
		if fs == null:
			return
		show_step_result(o, score))

func show_step_result(o, score):
	for c in fs.get_children():
		c.queue_free()
	var g = Game.grade(o.final_q if o.status == "Selesai" else score)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	fs.add_child(center)
	var card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.sb(UI.PAPER, 22, 3, Color("b89a5a"), 26, 24))
	card.custom_minimum_size = Vector2(520, 0)
	center.add_child(card)
	var v = vbox(card, 10)
	var done_all = o.status == "Selesai"
	var head = UI.label(v, "PEKERJAAN SELESAI" if done_all else "LANGKAH SELESAI", 30, INK, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pr = hbox(v, 10)
	pr.alignment = BoxContainer.ALIGNMENT_CENTER
	UI.pill(pr, g, UI.grade_color(g), 26)
	var pc = UI.label(v, "%d%%" % int(score) if not done_all else "Kualitas %d%%" % int(o.final_q), 54, UI.grade_color(g), true)
	pc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.bar(v, (score if not done_all else float(o.final_q)) / 100.0, UI.grade_color(g), 18)
	if done_all:
		var gain = float(o.rep_gain)
		var rl = UI.label(v, "%s%.2f reputasi" % ["+" if gain >= 0 else "", gain], 28, UI.GREEN if gain >= 0 else UI.RED, true)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sl = UI.label(v, "Hasil jahit: %d%%   |   Langkah: %d" % [o.final_q, o.scores.size()], 16, Color(0.3, 0.27, 0.2))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		var nl = UI.label(v, "Berikutnya: " + Data.STEP_NAMES[Data.JOBS[o.job][5][int(o.step)]], 18, Color(0.3, 0.27, 0.2))
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var again = Game.block_reason(o) == ""
		var nb = btn(v, "Langkah Berikutnya", func():
			var id = o.id
			fs.queue_free()
			fs = null
			start_step(id), "gold", "gunting", again, 54)
	var back = btn(v, "Kembali ke Toko", func():
		_leave_fullscreen(), "primary", "toko", true, 54)
	if done_all and o.get("online", false):
		btn(v, "Kirim ke %s" % o.name, func():
			Game.ship_online(o)
			_leave_fullscreen(), "success", "truk", true, 54)
	elif done_all:
		btn(v, "Terima Pembayaran", func():
			_leave_fullscreen()
			open(show_payment.bind(o.id)), "success", "uang", true, 54)

func _leave_fullscreen():
	if fs:
		fs.queue_free()
		fs = null

func show_report(id):
	var o = Game.get_order(id)
	if o == null:
		close()
		return
	var j = Data.JOBS[o.job]
	window("LAPORAN JAHIT", "laporan", true, UI.GOLD.darkened(0.15))
	var c = UI.card(body, Color("fffdf4"), Color("b89a5a"), 16)
	var v = vbox(c, 8)
	var top = hbox(v, 12)
	var tv = vbox(top, 2)
	UI.label(tv, "TICKET #%03d" % o.id, 18, Color(0.4, 0.35, 0.25), true)
	UI.label(tv, j[0], 28, INK, true)
	UI.label(tv, "Keluhan: " + j[1], 15, Color(0.3, 0.27, 0.2))
	var q = Game.quality(o)
	var stamp = PanelContainer.new()
	stamp.add_theme_stylebox_override("panel", UI.sb(Color(0, 0, 0, 0), 10, 4, UI.grade_color(Game.grade(q)), 0, 8))
	stamp.rotation_degrees = -8
	stamp.pivot_offset = Vector2(60, 30)
	top.add_child(stamp)
	var sl = UI.label(stamp, Game.grade(q), 30, UI.grade_color(Game.grade(q)), true)
	sl.autowrap_mode = TextServer.AUTOWRAP_OFF
	sl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in o.scores.size():
		var r = hbox(v, 10)
		UI.label(r, "%d. %s" % [i + 1, Data.STEP_NAMES[j[5][i]]], 18, INK)
		var g = Game.grade(o.scores[i])
		UI.pill(r, g + "!", UI.grade_color(g), 14)
	UI.label(v, "Kualitas Jahitan: %d%%" % q, 26, INK, true)
	UI.bar(v, q / 100.0, UI.grade_color(Game.grade(q)), 16)
	var parts = []
	for k in j[6]:
		parts.append("%s x%d" % [Data.ITEMS[k][0], j[6][k]])
	UI.label(v, "Part terpakai: %s\nWaktu pengerjaan: %02d:%02d\nStatus: SELESAI" % [", ".join(parts), int(o.secs) / 60, int(o.secs) % 60], 16, Color(0.3, 0.27, 0.2))
	if o.status != "Sudah diambil":
		btn(body, "Lanjut ke Pembayaran", func(): open(show_payment.bind(id)), "success", "uang", true, 58)

func chance_text(o, amount):
	var limit = o.budget * (0.6 + Game.quality(o) / 220.0 + (Game.s.rep - 3.0) * 0.05)
	var r = amount / maxf(limit, 1.0)
	return ["Peluang diterima: TINGGI", UI.GREEN] if r < 0.85 else ["Peluang diterima: SEDANG", UI.GOLD] if r <= 1.0 else ["Peluang diterima: RENDAH", UI.RED]

func show_payment(id, asked = 0, limit_text = ""):
	var o = Game.get_order(id)
	if o == null or o.status == "Sudah diambil":
		close()
		return
	window("PEMBAYARAN PELANGGAN", "uang", true, UI.GREEN.darkened(0.1))
	var hc = UI.card(body, Color("fffdf4"), Color("b89a5a"))
	var hv = vbox(hc, 2)
	UI.label(hv, "Ticket #%03d  |  %s" % [o.id, Data.JOBS[o.job][0]], 20, INK, true)
	UI.label(hv, "%s (%s)  |  Kualitas %d%%" % [o.name, o.type, Game.quality(o)], 16, Color(0.3, 0.27, 0.2))
	var offer = func(amount):
		var r = Game.evaluate(o, amount)
		if r.ok:
			open(show_pay_method.bind(id, amount))
		elif o.haggled:
			Game.cancel(o, "%s pergi tanpa sepakat." % o.name, 0.15)
			close()
		else:
			o.haggled = true
			Sfx.play("bicara")
			open(show_payment.bind(id, amount, r.text))
	if asked == 0:
		var names = ["MURAH", "NORMAL", "MAHAL"]
		var descs = [["Mudah diterima", "Kepuasan naik", "Untung kecil"], ["Harga standar", "Peluang seimbang", "Untung normal"], ["Untung besar", "Pelanggan bisa keberatan", "Risiko ditolak"]]
		var kinds = ["success", "blue", "gold"]
		var cols = [UI.GREEN, UI.BLUE, UI.GOLD]
		var cr = HBoxContainer.new()
		cr.add_theme_constant_override("separation", 12)
		cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(cr)
		for i in 3:
			var amount = Game.price(o, i)
			var pc = PanelContainer.new()
			pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pc.add_theme_stylebox_override("panel", UI.sb(Color("fffdf4"), 16, 3, cols[i], 6, 14))
			cr.add_child(pc)
			var pv = vbox(pc, 6)
			UI.pill(pv, names[i], cols[i], 17, Color.WHITE if i != 2 else INK)
			UI.label(pv, Game.rp(amount), 30, INK, true)
			for d in descs[i]:
				UI.label(pv, "• " + d, 14, Color(0.3, 0.27, 0.2))
			if Game.diff().hints:
				var ct = chance_text(o, amount)
				UI.label(pv, ct[0], 14, ct[1], true)
			btn(pv, "Pilih " + names[i], func(): offer.call(amount), kinds[i], "uang", true, 50)
		if o.haggled:
			text("Ini kesempatan terakhir sebelum pelanggan pergi.", 17, UI.RED, true)
	else:
		var discount = int(asked * 0.9 / 500) * 500
		var lower = int(asked * 0.75 / 500) * 500
		var bc = UI.card(body, Color("fff1c9"), Color("e0c27a"), 16)
		UI.label(bc, "%s: %s" % [o.name, limit_text], 24, INK, true)
		btn(body, "Pertahankan harga " + Game.rp(asked), func(): offer.call(asked), "gold", "uang", true, 54)
		btn(body, "Beri diskon 10%: " + Game.rp(discount), func(): offer.call(discount), "blue", "uang", true, 54)
		btn(body, "Turunkan harga: " + Game.rp(lower), func(): offer.call(lower), "success", "uang", true, 54)
		btn(body, "Tolak negosiasi", func():
			Game.cancel(o, "%s membatalkan pesanan." % o.name, 0.15)
			close(), "danger", "tutup", true, 54)

# ------------------------------------------------------------ metode pembayaran

func pay_header(o, amount, title):
	var hc = UI.card(body, Color("fffdf4"), Color("b89a5a"))
	var hv = vbox(hc, 2)
	UI.label(hv, "%s  |  Tiket #%03d" % [Data.JOBS[o.job][0], o.id], 19, INK, true)
	UI.label(hv, "%s ingin membayar %s" % [o.name, Game.rp(amount)], 16, Color(0.3, 0.27, 0.2))
	var mt = UI.pill(hv, title, UI.TEAL, 14)
	return hv

func show_pay_method(id, amount):
	var o = Game.get_order(id)
	if o == null or o.status == "Sudah diambil":
		close()
		return
	var want = str(o.get("pay", "tunai"))
	if not Extra.has_pay(want):
		window("PEMBAYARAN", "uang", true, UI.GREEN.darkened(0.1))
		pay_header(o, amount, "Ingin bayar: " + Data.PAY[want][0])
		var c = UI.card(body, Color("fff1c9"), Color("e0c27a"), 16)
		var v = vbox(c, 8)
		UI.label(v, "%s: \"Bisa bayar pakai %s, Kak?\"" % [o.name, Data.PAY[want][0]], 22, INK, true)
		UI.label(v, "Tokomu belum punya %s. Beli di GASS MART (kategori Pembayaran) supaya pelanggan tidak kecewa." % ("Standing QRIS" if want == "qris" else "Mesin EDC"), 16, Color(0.3, 0.27, 0.2))
		btn(body, "Minta bayar tunai", func():
			o.no_machine = true
			if randf() < 0.35:
				Game.cancel(o, "%s tidak membawa uang tunai dan pergi." % o.name, 0.1)
				close()
			else:
				o.pay = "tunai"
				open(show_cash.bind(id, amount)), "gold", "uang", true, 54)
		return
	match want:
		"qris":
			show_qris(id, amount)
		"debit":
			show_edc(id, amount)
		_:
			show_cash(id, amount)

func _bill_chip(parent, val, action = Callable(), px = 120):
	var pc = PanelContainer.new()
	pc.custom_minimum_size = Vector2(px, 52)
	var sbx = UI.sb(Color(Data.BILL_COL[val]), 8, 2, Color(Data.BILL_COL[val]).darkened(0.35), 2, 6)
	pc.add_theme_stylebox_override("panel", sbx)
	parent.add_child(pc)
	var l = UI.label(pc, Game.rp(val).replace("Rp", ""), 20 if val >= 1000 else 17, Color.WHITE, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if action.is_valid():
		pc.mouse_filter = Control.MOUSE_FILTER_STOP
		pc.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				Sfx.play("klik")
				action.call())
	return pc

func show_cash(id, amount):
	var o = Game.get_order(id)
	if o == null or o.status == "Sudah diambil":
		close()
		return
	window("BAYAR TUNAI", "uang", true, UI.GREEN.darkened(0.1))
	pay_header(o, amount, "Tunai")
	if not o.has("given"):
		var opts = [int(ceil(amount / 5000.0)) * 5000, int(ceil(amount / 50000.0)) * 50000, int(ceil(amount / 100000.0)) * 100000]
		o.given = opts.pick_random()
		o.change_err = 0
	var given = int(o.given)
	var change = given - amount
	var c = UI.card(body, Color("e8f3ea"), UI.GREEN, 14)
	var v = vbox(c, 6)
	UI.label(v, "Uang diterima", 15, Color(0.3, 0.27, 0.2))
	UI.label(v, Game.rp(given), 40, UI.GREEN.darkened(0.2), true)
	UI.label(v, "Total belanja %s  |  Kembalian yang harus diberikan: hitung sendiri" % Game.rp(amount), 16, INK)
	if change <= 0:
		btn(body, "Terima uang pas", func(): finish_payment(o, amount, "tunai", 0), "success", "centang", true, 56)
		return
	if not o.has("giving"):
		o.giving = []
	var total = 0
	for b in o.giving:
		total += int(b)
	var tc = UI.card(body, Color("fffdf4"), Color("b89a5a"), 12)
	var tv = vbox(tc, 6)
	UI.label(tv, "Kembalian yang kamu siapkan: %s" % Game.rp(total), 22, INK, true)
	var given_row = HFlowContainer.new()
	given_row.add_theme_constant_override("h_separation", 6)
	given_row.add_theme_constant_override("v_separation", 6)
	tv.add_child(given_row)
	for b in o.giving:
		_bill_chip(given_row, int(b), Callable(), 100)
	UI.label(body, "Ketuk uang untuk menambahkan ke kembalian:", 16, INK, true)
	var pad = HFlowContainer.new()
	pad.add_theme_constant_override("h_separation", 8)
	pad.add_theme_constant_override("v_separation", 8)
	body.add_child(pad)
	for b in Data.BILLS:
		var bv = b
		_bill_chip(pad, bv, func():
			o.giving.append(bv)
			redraw(), 130)
	var r = row(body)
	btn(r, "Kosongkan", func():
		o.giving = []
		redraw(), "ghost", "tutup", true, 52)
	btn(r, "Berikan Kembalian", func():
		if total == change:
			finish_payment(o, amount, "tunai", change)
		else:
			o.change_err = int(o.change_err) + 1
			o.giving = []
			Sfx.play("bicara")
			if int(o.change_err) >= 3:
				toast("Salah hitung 3 kali, pelanggan kesal. Kepuasan turun.")
				o.no_machine = true
				finish_payment(o, amount, "tunai", change)
			else:
				toast("%s: \"Kembaliannya kurang pas, Kak.\"" % o.name)
				redraw(), "success", "centang", total > 0, 52)
	current = show_cash.bind(id, amount)

func show_qris(id, amount):
	var o = Game.get_order(id)
	if o == null or o.status == "Sudah diambil":
		close()
		return
	window("BAYAR QRIS", "uang", true, Color("c0392b"))
	pay_header(o, amount, "QRIS")
	var wrap = CenterContainer.new()
	body.add_child(wrap)
	var card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.sb(Color.WHITE, 16, 3, Color("c0392b"), 8, 14))
	wrap.add_child(card)
	var v = vbox(card, 6)
	var hd = UI.label(v, "QRIS  |  GASS JAHIT", 22, Color("c0392b"), true)
	hd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var qr = TextureRect.new()
	qr.texture = Models.qr_texture()
	qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	qr.custom_minimum_size = Vector2(250, 250)
	v.add_child(qr)
	var nm = UI.label(v, "NMID: ID1024839201756", 14, Color(0.3, 0.3, 0.3))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var am = UI.label(v, Game.rp(amount), 30, INK, true)
	am.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var st = UI.label(body, "Pelanggan membuka aplikasi dan memindai kode...", 19, UI.BLUE, true)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar = ProgressBar.new()
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	body.add_child(bar)
	var done = btn(body, "Konfirmasi pembayaran masuk", func(): finish_payment(o, amount, "qris", 0), "success", "centang", false, 56)
	var tw = create_tween()
	tw.tween_property(bar, "value", 1.0, 2.6)
	tw.tween_callback(func():
		if is_instance_valid(st) and is_instance_valid(done):
			st.text = "Notifikasi: pembayaran %s diterima" % Game.rp(amount)
			st.add_theme_color_override("font_color", UI.GREEN.darkened(0.15))
			done.disabled = false
			Sfx.play("notif"))
	current = Callable()

func show_edc(id, amount):
	var o = Game.get_order(id)
	if o == null or o.status == "Sudah diambil":
		close()
		return
	window("BAYAR KARTU DEBIT", "uang", true, Color("2f3440"))
	pay_header(o, amount, "Kartu Debit (EDC)")
	var wrap = CenterContainer.new()
	body.add_child(wrap)
	var dev = PanelContainer.new()
	dev.add_theme_stylebox_override("panel", UI.sb(Color("1d2028"), 26, 4, Color("3a404c"), 10, 18))
	wrap.add_child(dev)
	var dv = vbox(dev, 10)
	var scr = PanelContainer.new()
	scr.custom_minimum_size = Vector2(330, 128)
	scr.add_theme_stylebox_override("panel", UI.sb(Color("b8d8b0"), 8, 3, Color("6a8a64"), 0, 10))
	dv.add_child(scr)
	var sv = vbox(scr, 2)
	var l1 = UI.label(sv, "TOTAL  " + Game.rp(amount), 22, Color("1d3a1d"), true)
	var l2 = UI.label(sv, "SIAP. TEKAN MULAI", 18, Color("1d3a1d"), true)
	var l3 = UI.label(sv, "", 24, Color("1d3a1d"), true)
	var kp = GridContainer.new()
	kp.columns = 3
	kp.add_theme_constant_override("h_separation", 6)
	kp.add_theme_constant_override("v_separation", 6)
	dv.add_child(kp)
	var keys = {}
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "OK"]:
		var kb = PanelContainer.new()
		kb.custom_minimum_size = Vector2(98, 40)
		var kc = Color("c0392b") if k == "CLR" else Color("4f9a6a") if k == "OK" else Color("4a505c")
		kb.add_theme_stylebox_override("panel", UI.sb(kc, 8, 0, Color.TRANSPARENT, 0, 4))
		kp.add_child(kb)
		var kl = UI.label(kb, k, 20, Color.WHITE, true)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		keys[k] = kb
	var go = btn(body, "Mulai Transaksi", func(): pass, "gold", "uang", true, 56)
	var flow = func():
		go.disabled = true
		go.text = "Pelanggan memasukkan kartu..."
		l2.text = "MASUKKAN KARTU"
		Sfx.play("klik")
		var tw = create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(func():
			if not is_instance_valid(l2):
				return
			l2.text = "MASUKKAN PIN"
			l3.text = "")
		for i in 6:
			var ki = i
			tw.tween_interval(0.35)
			tw.tween_callback(func():
				if not is_instance_valid(l3):
					return
				l3.text = "* ".repeat(ki + 1)
				var kk = keys[str((ki * 3 + 1) % 10)]
				kk.modulate = Color(1.6, 1.6, 1.6)
				Sfx.play("klik")
				get_tree().create_timer(0.15).timeout.connect(func():
					if is_instance_valid(kk):
						kk.modulate = Color.WHITE))
		tw.tween_interval(0.4)
		tw.tween_callback(func():
			if not is_instance_valid(l2):
				return
			keys["OK"].modulate = Color(1.6, 1.6, 1.6)
			l2.text = "MEMPROSES..."
			l3.text = "")
		tw.tween_interval(1.2)
		tw.tween_callback(func():
			if not is_instance_valid(l2):
				return
			l2.text = "DISETUJUI"
			l3.text = "Rp " + str(int(amount)).replace(",", ".")
			Sfx.play("notif")
			go.disabled = false
			go.text = "Cetak Struk"
			for c in go.pressed.get_connections():
				go.pressed.disconnect(c.callable)
			go.pressed.connect(func(): finish_payment(o, amount, "debit", 0)))
	go.pressed.connect(flow)
	current = Callable()

func finish_payment(o, amount, method, change):
	if o.status == "Sudah diambil":
		close()
		return
	Game.pay(o, amount, method)
	o.erase("given")
	o.erase("giving")
	show_receipt(o, amount, method, change)

func show_receipt(o, amount, method, change):
	window("PEMBAYARAN DITERIMA", "centang", true, UI.GREEN)
	current = Callable()
	var wrap = CenterContainer.new()
	body.add_child(wrap)
	var paper = PanelContainer.new()
	paper.custom_minimum_size = Vector2(340, 0)
	paper.add_theme_stylebox_override("panel", UI.sb(Color("fffefa"), 4, 2, Color("d8d0bc"), 6, 18))
	wrap.add_child(paper)
	var v = vbox(paper, 4)
	var hd = UI.label(v, "GASS JAHIT", 26, INK, true)
	hd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub = UI.label(v, "Tailor Shop  |  Hari %d" % int(Game.s.day), 14, Color(0.4, 0.4, 0.4))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.label(v, "- - - - - - - - - - - - - - - - - -", 16, Color(0.5, 0.5, 0.5))
	UI.label(v, "Tiket #%03d  %s" % [o.id, o.name], 17, INK)
	UI.label(v, Data.JOBS[o.job][0], 17, INK)
	UI.label(v, "Kualitas %d%%" % Game.quality(o), 15, Color(0.4, 0.4, 0.4))
	UI.label(v, "- - - - - - - - - - - - - - - - - -", 16, Color(0.5, 0.5, 0.5))
	UI.label(v, "TOTAL  " + Game.rp(amount), 24, INK, true)
	UI.label(v, "Metode  " + Data.PAY[method][0], 16, INK)
	if int(change) > 0:
		UI.label(v, "Kembalian  " + Game.rp(change), 16, INK)
	var fee = int(amount * Data.PAY[method][1])
	if fee > 0:
		UI.label(v, "Biaya admin  -" + Game.rp(fee), 15, UI.RED)
	if o.get("no_machine", false):
		UI.label(v, "Pelanggan kurang nyaman (metode bayar tidak tersedia).", 14, UI.RED)
	var th = UI.label(v, "Terima kasih!", 18, INK, true)
	th.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Game.s.reviews.size() > 0:
		var rv = Game.s.reviews[0]
		UI.stars(v, rv.stars, 24)
		UI.label(v, "\"%s\"" % rv.text, 15, Color(0.3, 0.27, 0.2))
	paper.modulate.a = 0.0
	paper.position.y += 30
	var tw = paper.create_tween()
	tw.tween_property(paper, "modulate:a", 1.0, 0.4)
	btn(body, "Selesai", close, "success", "centang", true, 54)

# ------------------------------------------------------------ GASS MART

func show_mart():
	window("GASS MART", "mart", true, Color("ee5a2c"))
	var bar = row(body)
	var find = LineEdit.new()
	find.placeholder_text = "Cari produk, lalu Enter"
	find.text = search
	find.custom_minimum_size = Vector2(280, 48)
	find.text_submitted.connect(func(t):
		search = t
		redraw())
	bar.add_child(find)
	btn(bar, "Urut: " + ["Default", "Termurah", "Termahal"][sort_mode], func():
		sort_mode = (sort_mode + 1) % 3
		redraw(), "ghost")
	btn(bar, "Rating: " + ("Semua" if min_rating == 0 else "%.1f+" % min_rating), func():
		min_rating = 4.5 if min_rating == 0 else 4.9 if min_rating == 4.5 else 0.0
		redraw(), "ghost", "bintang")
	var limits = [0, 10000, 50000, 500000]
	btn(bar, "Harga: " + ("Semua" if max_price == 0 else "< " + Game.rp(max_price)), func():
		max_price = limits[(limits.find(max_price) + 1) % limits.size()]
		redraw(), "ghost", "uang")
	btn(bar, "Keranjang (%d)" % Game.s.cart.size(), func(): open(show_cart), "mart", "keranjang")
	btn(bar, "Kiriman", func(): open(show_history), "blue", "truk")
	var cats = row(body)
	for cname in ["Semua", "Benang", "Kain", "Perlengkapan", "Mesin", "Perlengkapan Workshop"]:
		var c = cname
		btn(cats, c, func():
			category = c
			redraw(), "mart" if category == c else "paper", "", true, 42)
	var list = []
	for id in Data.ITEMS:
		var it = Data.ITEMS[id]
		if category != "Semua" and it[1] != category:
			continue
		if search != "" and not it[0].to_lower().contains(search.to_lower()):
			continue
		for k in Data.SELLERS.size():
			if Data.SELLERS[k][2] >= min_rating and (max_price == 0 or Game.unit_price(id, k) < max_price):
				list.append([id, k, Game.unit_price(id, k)])
	if sort_mode > 0:
		list.sort_custom(func(a, b): return a[2] < b[2] if sort_mode == 1 else a[2] > b[2])
	if list.is_empty():
		text("Produk tidak ditemukan.")
	var g = grid(body, cols())
	for p in list:
		var id = p[0]
		var k = p[1]
		var it = Data.ITEMS[id]
		var c = UI.card(g, Color("fffdf4"), Color("e6d6a8"), 10)
		var h = hbox(c, 10)
		h.add_child(photo(id, 104))
		var v = vbox(h, 3)
		UI.label(v, it[0], 17, INK, true)
		var pr = hbox(v, 8)
		UI.label(pr, Game.rp(p[2]), 20, Color("ee5a2c"), true)
		if Game.is_promo(id):
			UI.pill(pr, "PROMO -20%", UI.RED, 11)
		var sr = hbox(v, 6)
		UI.stars(sr, Data.SELLERS[k][2], 13)
		UI.label(sr, "%.1f" % Data.SELLERS[k][2], 13, Color(0.35, 0.3, 0.2))
		UI.label(v, "%s  |  stok %d" % [Data.SELLERS[k][0], Game.seller_stock(id, k)], 13, Color(0.35, 0.3, 0.2))
		var br = hbox(v, 6)
		btn(br, "Detail", func(): open(show_product.bind(id, k)), "paper", "", true, 38)
		var ab = btn(br, "+ Keranjang", func():
			Game.add_cart(id, k, "Standar")
			toast(it[0] + " masuk keranjang."), "mart", "keranjang", true, 38)
		ab.disabled = Game.seller_stock(id, k) <= 0

func show_product(id, seller):
	var it = Data.ITEMS[id]
	window(it[0], "mart", true, Color("ee5a2c"))
	var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 14)
	var h = hbox(c, 16)
	h.add_child(photo(id, 220))
	var v = vbox(h, 6)
	UI.label(v, it[0], 26, INK, true)
	UI.label(v, Game.rp(Game.unit_price(id, seller)), 32, Color("ee5a2c"), true)
	var sr = hbox(v, 6)
	UI.stars(sr, Data.SELLERS[seller][2], 18)
	UI.label(sr, "%.1f  |  %s" % [Data.SELLERS[seller][2], Data.SELLERS[seller][0]], 15, Color(0.35, 0.3, 0.2))
	UI.label(v, it[3], 17, INK)
	UI.label(v, "Stok penjual: %d   |   Di inventaris: %d" % [Game.seller_stock(id, seller), Game.stock(id)], 15, Color(0.35, 0.3, 0.2))
	var variants = ["Standar"]
	if it[1] == "Kain":
		variants = ["Polos", "Gelap", "Terang"]
	elif id in ["kancing", "resleting"]:
		variants = ["Ukuran S", "Ukuran M", "Ukuran L"]
	UI.label(v, "Pilih variasi:", 17, INK, true)
	var r = row(v)
	for vn in variants:
		var vb = btn(r, "+ " + vn, func():
			Game.add_cart(id, seller, vn)
			toast(it[0] + " masuk keranjang."), "mart", "keranjang")
		vb.disabled = Game.seller_stock(id, seller) <= 0
	var r2 = row(body)
	btn(r2, "Kembali", func(): open(show_mart), "paper")
	btn(r2, "Keranjang", func(): open(show_cart), "blue", "keranjang")
	text("Ulasan pembeli", 22, INK, true)
	for i in 3:
		var rc = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 8)
		var rv = hbox(rc, 8)
		UI.stars(rv, 5 - ((abs(hash(id)) + i) % 2), 15)
		UI.label(rv, Data.REVIEWS[(abs(hash(id)) + seller + i) % Data.REVIEWS.size()], 15, INK)

func show_cart():
	window("Keranjang", "keranjang", true, Color("ee5a2c"))
	var total = 0
	for l in Game.cart_lines():
		var key = l.key
		total += l.price * l.qty
		var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 8)
		var h = hbox(c, 10)
		h.add_child(photo(l.id, 64))
		var v = vbox(h, 2)
		UI.label(v, "%s (%s)" % [Data.ITEMS[l.id][0], l.variant], 17, INK, true)
		UI.label(v, "%s x%d = %s  |  %s" % [Game.rp(l.price), l.qty, Game.rp(l.price * l.qty), Data.SELLERS[l.seller][0]], 14, Color(0.35, 0.3, 0.2))
		btn(h, "-", func():
			Game.s.cart[key] -= 1
			if Game.s.cart[key] <= 0:
				Game.s.cart.erase(key)
			redraw(), "paper", "", true, 44)
		btn(h, "+", func():
			Game.add_cart(l.id, l.seller, l.variant)
			redraw(), "mart", "", true, 44)
	if total == 0:
		text("Keranjang masih kosong.", 18)
	text("Total barang: " + Game.rp(total), 24, INK, true)
	text("Pilih pengiriman", 20, INK, true)
	var cr = HBoxContainer.new()
	cr.add_theme_constant_override("separation", 10)
	cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(cr)
	for m in Data.SHIPPING:
		var mm = m
		var pc = PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", UI.sb(Color("fffdf4"), 14, 2, Color("e6d6a8"), 4, 12))
		cr.add_child(pc)
		var pv = vbox(pc, 4)
		UI.chip(pv, "truk", m, Color("ee5a2c"), 18)
		UI.label(pv, "Ongkir " + Game.rp(Game.ship_cost(m)), 16, INK, true)
		UI.label(pv, "Tiba sekitar " + dur(Data.SHIPPING[m][1]), 14, Color(0.35, 0.3, 0.2))
		var co = btn(pv, "Checkout", func():
			var err = Game.checkout(mm)
			if err == "":
				open(show_history)
			else:
				toast(err), "mart", "centang")
		co.disabled = total <= 0
	btn(body, "Lanjut belanja", func(): open(show_mart), "paper")

func show_history():
	window("Riwayat & Status Pengiriman", "truk", true, Color("ee5a2c"))
	btn(body, "Segarkan status", redraw, "blue")
	if Game.s.deliveries.is_empty():
		text("Tidak ada paket yang sedang dikirim.", 17)
	for d in Game.s.deliveries:
		var left = maxi(0, int(d.eta) - Game.now())
		var c = UI.card(body, Color("fffdf4"), Color("ee5a2c"), 12)
		var v = vbox(c, 6)
		UI.label(v, "Pesanan #%d  -  tiba sekitar %s lagi" % [d.po, dur(left)], 18, INK, true)
		var steps = ["Pesanan dibuat", "Sedang dikemas", "Dalam perjalanan", "Sampai di toko"]
		var cur = steps.find(d.status)
		var sr = hbox(v, 6)
		for i in 4:
			UI.pill(sr, steps[i], Color("ee5a2c") if i <= cur else Color("b8b2a2"), 12)
		UI.bar(v, 1.0 - float(left) / maxf(1.0, int(d.eta) - int(d.start)), Color("ee5a2c"), 10)
	text("Riwayat pembelian", 22, INK, true)
	var list = Game.s.history.duplicate()
	list.reverse()
	for h in list:
		var items = []
		for l in h.lines:
			items.append("%s x%d" % [Data.ITEMS[l.id][0], l.qty])
		var live = h.status
		for d in Game.s.deliveries:
			if d.po == h.po:
				live = d.status
		var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 8)
		var hv = vbox(c, 2)
		var t = hbox(hv, 8)
		UI.label(t, "#%d  Hari %d  |  %s" % [h.po, h.day, Game.rp(h.goods + h.ship)], 16, INK, true)
		UI.pill(t, live, UI.GREEN if live == "Sampai di toko" else Color("ee5a2c"), 12)
		UI.label(hv, ", ".join(items), 14, Color(0.35, 0.3, 0.2))

# ------------------------------------------------------------ inventaris, pegawai, upgrade

func show_inventory():
	window("Inventaris", "inventaris")
	for cat in ["Benang", "Kain", "Perlengkapan", "Mesin", "Perlengkapan Workshop"]:
		text(cat, 22, INK, true)
		var g = grid(body, cols())
		for id in Data.ITEMS:
			if Data.ITEMS[id][1] != cat:
				continue
			var n = Game.stock(id)
			var low = n <= 2 and id not in Data.DURABLE
			var c = UI.card(g, Color("ffe0d8") if low else Color("fffdf4"), UI.RED if low else Color("e6d6a8"), 8)
			var h = hbox(c, 10)
			h.add_child(photo(id, 58))
			var v = vbox(h, 3)
			UI.label(v, Data.ITEMS[id][0], 15, INK, true)
			UI.label(v, "%d" % n if id in Data.DURABLE else "%d  %s" % [n, "STOK MENIPIS" if low else ""], 20, UI.RED if low else INK, true)
			if id not in Data.DURABLE:
				UI.bar(v, n / 10.0, UI.RED if low else UI.GREEN, 8)

func show_staff():
	window("Pegawai", "pegawai")
	text("%d / %d pegawai. Gaji dibayar setiap akhir hari." % [Game.s.employees.size(), Game.max_employees()], 17)
	var g = grid(body, cols())
	for e in Game.s.employees:
		var c = UI.card(g, Color("fffdf4"), UI.TEAL, 12)
		var v = vbox(c, 4)
		var t = hbox(v, 8)
		UI.label(t, e.name, 20, INK, true)
		UI.pill(t, e.role, UI.TEAL, 13)
		UI.label(v, "Skill %d  |  Kecepatan %.2f  |  XP %d" % [e.skill, e.speed, e.xp], 14, Color(0.3, 0.27, 0.2))
		UI.bar(v, e.skill / 100.0, UI.BLUE, 8)
		var mood = int(e.get("mood", 80))
		UI.label(v, "Suasana hati %d%%  %s" % [mood, "(hampir resign!)" if mood < 35 else ""], 14, UI.RED if mood < 35 else Color(0.3, 0.27, 0.2), mood < 35)
		UI.bar(v, mood / 100.0, UI.GREEN if mood >= 35 else UI.RED, 8)
		var sp = str(e.get("spec", ""))
		if sp != "":
			UI.pill(v, "Spesialis: %s  -  %s" % [Data.SPECS[sp][0], Data.SPECS[sp][1]], Color("7a5fc4"), 12)
		else:
			for spid in Data.SPECS:
				var spd = Data.SPECS[spid]
				if spd[3] != e.role:
					continue
				var sid = spid
				var tb = btn(v, "Latih: %s (%s)" % [spd[0], Game.rp(spd[2])], func():
					if Extra.train(e, sid):
						toast("%s kini %s." % [e.name, Data.SPECS[sid][0]])
					redraw(), "blue", "upgrade", Game.s.money >= spd[2], 38)
		btn(v, "Beri bonus (Rp50.000)", func():
			if Extra.bonus(e):
				toast("%s senang dengan bonusnya." % e.name)
			redraw(), "gold", "uang", Game.s.money >= 50000, 38)
		UI.label(v, "Gaji %s/hari" % Game.rp(e.salary), 15, INK, true)
		btn(v, "Berhentikan", func():
			for o in Game.s.orders:
				o.who = ""
			Game.s.employees.erase(e)
			redraw(), "danger", "", true, 40)
	text("Rekrut pegawai baru", 22, INK, true)
	var g2 = grid(body, cols())
	for role in Data.ROLES:
		var rl = role
		var c = UI.card(g2, Color("fffdf4"), Color("e6d6a8"), 12)
		var v = vbox(c, 4)
		UI.label(v, rl, 20, INK, true)
		UI.label(v, "Sekitar %s/hari" % Game.rp(Data.ROLES[rl]), 15, Color(0.3, 0.27, 0.2))
		btn(v, "Rekrut", func():
			var err = Game.hire(rl)
			if err != "":
				toast(err)
			redraw(), "success", "pegawai", true, 44)
	# magang
	text("Program magang", 22, INK, true)
	var it = Extra.intern()
	var mc = UI.card(body, Color("f4f0ff"), Color("b8a8e8"), 12)
	var mv = vbox(mc, 6)
	if it.is_empty():
		UI.label(mv, "Terima anak magang selama %d hari. Ajari tiap hari lewat latihan singkat, lalu angkat jadi pegawai tetap dengan skill lebih tinggi. Uang saku Rp15.000/hari." % Data.INTERN_DAYS, 15, Color(0.3, 0.27, 0.2))
		var rr = hbox(mv, 8)
		for role in Data.ROLES:
			var rl2 = role
			var ib = btn(rr, rl2, func():
				var e = Extra.intern_start(rl2)
				toast(e if e != "" else "Magang diterima.")
				redraw(), "blue", "pegawai", true, 40)
			ib.add_theme_font_size_override("font_size", 14)
	else:
		var th = hbox(mv, 8)
		UI.label(th, it.name, 20, INK, true)
		UI.pill(th, "Magang %s" % it.role, Color("7a5fc4"), 13)
		UI.label(mv, "Skill %d  |  Sisa %d hari  |  Pelajaran %d" % [int(it.skill), int(it.days), int(it.lessons)], 15, Color(0.3, 0.27, 0.2))
		UI.bar(mv, float(it.skill) / 100.0, Color("7a5fc4"), 8)
		if int(it.days) > 0:
			btn(mv, "Ajari hari ini" if not it.taught else "Sudah diajari hari ini", func(): show_teach(), "gold", "bintang", not it.taught, 44)
		else:
			btn(mv, "Angkat jadi pegawai", func():
				var e = Extra.intern_graduate()
				toast(e if e != "" else "Resmi jadi pegawai!")
				redraw(), "success", "centang", true, 46)
		btn(mv, "Hentikan magang", func():
			Extra.intern_drop()
			redraw(), "danger", "", true, 36)

func show_teach():
	window("Mengajar Magang", "pegawai")
	current = Callable()
	var it = Extra.intern()
	if it.is_empty():
		close()
		return
	text("Ajari %s: tekan tombol saat penanda tepat di zona hijau. 3 percobaan." % it.name, 18)
	var bw = 640.0
	var bar = Control.new()
	bar.custom_minimum_size = Vector2(bw, 70)
	body.add_child(bar)
	var bgp = ColorRect.new()
	bgp.color = Color("d8cfb8")
	bgp.size = Vector2(bw, 40)
	bgp.position = Vector2(0, 15)
	bar.add_child(bgp)
	var zone = ColorRect.new()
	zone.color = Color("5aa86a")
	bar.add_child(zone)
	var mk = ColorRect.new()
	mk.color = Color("c0392b")
	mk.size = Vector2(8, 70)
	bar.add_child(mk)
	var info = text("Percobaan 1 dari 3", 18, INK, true)
	var st = {"round": 0, "scores": [], "zw": 150.0, "zx": 0.0, "tw": null}
	var setup_round
	setup_round = func():
		st.zw = 150.0 - 30.0 * st.round
		st.zx = randf_range(40.0, bw - st.zw - 40.0)
		zone.size = Vector2(st.zw, 40)
		zone.position = Vector2(st.zx, 15)
		mk.position.x = 0
		if st.tw != null:
			st.tw.kill()
		var tw = mk.create_tween().set_loops()
		var dur_t = 0.95 - 0.18 * st.round
		tw.tween_property(mk, "position:x", bw - 8.0, dur_t).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mk, "position:x", 0.0, dur_t).set_trans(Tween.TRANS_SINE)
		st.tw = tw
		info.text = "Percobaan %d dari 3" % (st.round + 1)
	setup_round.call()
	btn(body, "TEKAN!", func():
		var cx = mk.position.x + 4.0
		var mid = st.zx + st.zw / 2.0
		var d = absf(cx - mid)
		var sc = clampf(100.0 - maxf(0.0, d - st.zw / 2.0 + 20.0) * 0.9, 0.0, 100.0)
		if d <= st.zw / 2.0:
			sc = 100.0 - d / (st.zw / 2.0) * 25.0
		st.scores.append(sc)
		Sfx.play("klik")
		st.round += 1
		if st.round >= 3:
			if st.tw != null:
				st.tw.kill()
			var tot = 0.0
			for x in st.scores:
				tot += x
			var avg = tot / 3.0
			var gain = Extra.intern_teach(avg)
			toast("%s belajar! Skill +%d." % [it.name, gain])
			open(show_staff)
		else:
			setup_round.call(), "gold", "centang", true, 70)
	btn(body, "Batal", func(): open(show_staff), "ghost", "", true, 40)

func show_upgrades():
	window("Upgrade Toko", "upgrade")
	var s = Game.s
	var c = UI.card(body, Color("fffdf4"), UI.GOLD, 14)
	var v = vbox(c, 6)
	var t = hbox(v, 10)
	UI.chip(t, "level", "Level %d: %s" % [s.level, Data.LEVELS[int(s.level) - 1]], UI.TEAL, 22)
	if s.level < 6:
		var r = Data.LEVEL_REQ[int(s.level) - 1]
		UI.label(v, "Pesanan selesai %d/%d" % [s.done, r[0]], 15, INK)
		UI.bar(v, float(s.done) / r[0], UI.BLUE, 10)
		UI.label(v, "Reputasi %.1f/%.1f" % [s.rep, r[1]], 15, INK)
		UI.bar(v, s.rep / r[1], UI.GOLD, 10)
		UI.label(v, "Biaya %s (saldo %s)" % [Game.rp(r[2]), Game.rp(s.money)], 15, INK)
		UI.bar(v, float(s.money) / r[2], UI.GREEN, 10)
		var lb = btn(v, "Naik Level ke %d" % (int(s.level) + 1), func():
			var err = Game.level_up()
			if err != "":
				toast(err)
			redraw(), "gold", "upgrade", true, 54)
		lb.disabled = s.done < r[0] or s.rep < r[1] or s.money < r[2]
	var mc = UI.card(body, Color("fffdf4"), UI.TEAL, 14)
	var mv = vbox(mc, 6)
	var mlv = int(s.get("mesin_lv", 1))
	UI.label(mv, "Mesin Jahit Utama: %s (Lv %d/%d)" % [Data.MACHINE_LV[mlv - 1][0], mlv, Data.MACHINE_LV.size()], 20, INK, true)
	UI.label(mv, "Bonus ketelitian +%d%%. Makin tinggi level, makin jarang rusak." % int(Game.machine_bonus() * 100), 14, Color(0.3, 0.27, 0.2))
	var ucost = Game.machine_upgrade_cost()
	if ucost >= 0:
		var mb = btn(mv, "Upgrade ke %s  (%s)" % [Data.MACHINE_LV[mlv][0], Game.rp(ucost)], func():
			Game.upgrade_machine()
			redraw(), "gold", "upgrade", true, 48)
		mb.disabled = s.money < ucost
	else:
		UI.pill(mv, "LEVEL MAKSIMUM", UI.GREEN, 12)
	if s.broken:
		btn(body, "Servis mesin rusak (%s)" % Game.rp(Game.repair_cost()), func():
			Game.repair()
			redraw(), "danger", "pengaturan", true, 54)
	var g = grid(body, cols())
	for id in Data.UPGRADES:
		var uid = id
		var u = Data.UPGRADES[id]
		var owned = id in s.upgrades
		var uc = UI.card(g, Color("e6f3ee") if owned else Color("fffdf4"), UI.GREEN if owned else Color("e6d6a8"), 12)
		var uv = vbox(uc, 4)
		UI.label(uv, u[0], 19, INK, true)
		UI.label(uv, u[2], 14, Color(0.3, 0.27, 0.2))
		if owned:
			UI.pill(uv, "SUDAH DIMILIKI", UI.GREEN, 12)
		else:
			var ub = btn(uv, "%s  (Lv %d)" % [Game.rp(u[1]), u[3]], func():
				Game.buy_upgrade(uid)
				redraw(), "gold", "upgrade", true, 44)
			ub.disabled = s.level < u[3] or s.money < u[1]
	text("Mesin, meja, kursi, lemari, rak, dan lampu dibeli di GASS MART.", 15, Color(0.35, 0.3, 0.2))

# ------------------------------------------------------------ keuangan, hari, pengaturan

func finance_card(title, r):
	var c = UI.card(body, Color("fffdf4"), Color("b89a5a"), 14)
	var v = vbox(c, 6)
	UI.label(v, title, 22, INK, true)
	var h = hbox(v, 18)
	UI.chip(h, "laporan", "Masuk " + Game.rp(r.income), UI.GREEN.darkened(0.1), 17)
	UI.chip(h, "laporan", "Keluar " + Game.rp(r.expense), UI.RED, 17)
	UI.chip(h, "uang", "Laba " + Game.rp(r.income - r.expense), Color("b8780a"), 17)
	var mx = 1
	for k in r.cats:
		mx = maxi(mx, absi(int(r.cats[k])))
	for k in r.cats:
		var cr = hbox(v, 10)
		var l = UI.label(cr, k, 15, INK)
		l.custom_minimum_size = Vector2(170, 0)
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var b = UI.bar(cr, absf(r.cats[k]) / mx, UI.GREEN if r.cats[k] >= 0 else UI.RED, 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var vl = UI.label(cr, Game.rp(r.cats[k]), 15, INK, true)
		vl.custom_minimum_size = Vector2(150, 0)
		vl.size_flags_horizontal = Control.SIZE_SHRINK_END
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func show_finance():
	window("Laporan Keuangan", "laporan", true, Color("b8780a"))
	var day = int(Game.s.day)
	var month_start = (day - 1) / 30 * 30 + 1
	finance_card("Hari ini", Game.summary(day, day))
	finance_card("Bulan ini", Game.summary(month_start, day))
	text("Transaksi terakhir", 22, INK, true)
	var last = Game.s.ledger.slice(-20)
	last.reverse()
	for t in last:
		var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 6)
		var h = hbox(c, 10)
		UI.label(h, "Hari %d  %s (%s)" % [t.day, t.note, t.cat], 15, INK)
		var l = UI.label(h, Game.rp(t.amount), 16, UI.GREEN.darkened(0.15) if t.amount >= 0 else UI.RED, true)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_horizontal = Control.SIZE_SHRINK_END

func show_day_report(r):
	window("Tutup Buku Hari %d" % r.day, "laporan", true, Color("b8780a"))
	current = Callable()
	finance_card("Ringkasan hari ke-%d" % r.day, r)
	for n in r.get("notes", []):
		text("- " + n, 16, INK)
	text("Toko sudah ditutup. Besok mulai pukul 07:00. Tekan Buka Toko saat siap.", 17)
	btn(body, "Lanjut", close, "success", "centang", true, 54)

func show_settings():
	window("Pengaturan", "pengaturan")
	btn(body, "Efek suara: " + ("MATI" if Sfx.muted else "NYALA"), func():
		Sfx.muted = not Sfx.muted
		redraw(), "blue", "pengaturan")
	btn(body, "Musik: " + ("NYALA" if Sfx.music_on else "MATI"), func():
		Sfx.set_music(not Sfx.music_on)
		redraw(), "blue", "pengaturan")
	btn(body, "Donasi (Saweria)", func(): OS.shell_open(Cfg.DONATE_URL), "success", "uang")
	btn(body, "Suara ucapan: " + ("NYALA" if Voice.enabled else "MATI") + ("" if Voice.has_voice() else " (tidak ada suara Indonesia di perangkat, teks tetap tampil)"), func():
		Voice.enabled = not Voice.enabled
		redraw(), "blue", "pengaturan")
	btn(body, "Model karakter: " + ("Detail tinggi" if Models.use_glb else "Ringan (blok)"), func():
		Models.use_glb = not Models.use_glb
		shop.reload_characters()
		redraw(), "blue", "pengaturan")
	var oc = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 12)
	var ov = vbox(oc, 6)
	UI.label(ov, "Penampilan %s" % str(Game.s.get("pname", "Kamu")), 18, INK, true)
	var orow = HFlowContainer.new()
	orow.add_theme_constant_override("h_separation", 6)
	orow.add_theme_constant_override("v_separation", 6)
	ov.add_child(orow)
	for oid in Data.OUTFITS:
		var od = Data.OUTFITS[oid]
		var have = oid in Extra.m().outfits
		var sel = Extra.m().outfit == oid
		var oidc = oid
		btn(orow, od[0] if have else "%s (%s)" % [od[0], od[1]], func():
			Extra.m().outfit = oidc
			shop.refresh_player()
			redraw(), "gold" if sel else ("blue" if have else "ghost"), "", have, 40)
	btn(body, "Simpan sekarang", func():
		Game.save_game()
		toast("Tersimpan."), "success", "centang")
	btn(body, "Tutorial", func():
		window("Tutorial", "laporan")
		tutorial_body(body), "ghost", "laporan")
	btn(body, "Menu utama", func():
		Game.save_game()
		Game.running = false
		current = Callable()
		show_start(), "danger", "toko")
	var c = UI.card(body, Color("fffdf4"), Color("e6d6a8"), 14)
	var v = vbox(c, 4)
	UI.label(v, "Mode: %s. Game tersimpan otomatis." % Game.s.diff, 17, INK, true)
	UI.label(v, "Kontrol: klik lantai atau peralatan untuk berjalan. PC: WASD/panah. Mini-game: mouse atau sentuh. Mesin jahit: A/D geser kain, W atau Spasi pedal, S berhenti.", 15, Color(0.3, 0.27, 0.2))
