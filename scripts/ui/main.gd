extends Node
const World = preload("res://scripts/systems/world.gd")
const Player = preload("res://scripts/systems/player.gd")
const LEASE := "【E00 房屋租賃契約】\n出租人：陳國明　承租人：林予安\n標的：永安公寓 301 室\n房東附註（口述）：「302 空了三年，301 也空了半年，很安靜。」"
const SHOTS := {"table": "桌面", "wardrobe": "衣櫃", "curtain": "窗簾"}
var world: Node3D
var player: CharacterBody3D
var ui := CanvasLayer.new()
var hud := Control.new()
var task: Label
var floorl: Label
const UPMSG := ["今天太晚了，改天再拜訪鄰居吧。", "剛搬來就四處亂逛不太好，先回房休息吧。", "樓上很安靜……明天再說。"]
const DOORS := {"door101": "101 管理室：門鎖著，窗口後面的燈是暗的。", "door102": "102 雜物間：上了鎖，門縫裡飄出一股霉味。", "door201": "201：房東的住所。燈是暗的，現在不方便打擾。", "door202": "202 的門鎖著，門把上積了一層灰。", "door401": "401：門後隱約有電視聲，不好意思打擾。", "door402": "402：門被封住了。", "door501": "501：鎖著。", "door502": "502：鎖著。", "doorb1": "檔案室的門上了鎖。"}
const DOWNMSG := ["地下室的鐵柵門鎖著，等天亮再說吧。", "下面太暗了，今天還是算了。"]
var prompt: Label
var sub: Label
var panel: Control
var busy := false
var font := SystemFont.new()
var insp := {}
var in_book := false
var veil: ColorRect
var intro_ready := false
var zoom: Control
var kai := SystemFont.new()
var spread := 0
const CLUES := {"E00": ["E00 租賃契約", "房東口述：302 空置三年、301 空置半年。"], "O00": ["O00 租約背面備註", "備註欄手寫「限本人入住」，聯絡方式由房東代填。"]}
const BASE := {"table": "白色杯子放在桌面左側。", "wardrobe": "衣櫃門完全關閉。", "curtain": "窗簾是拉上的。"}
var hint := 0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	var vg := ColorRect.new()
	vg.set_anchors_preset(Control.PRESET_FULL_RECT)
	vg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; void fragment(){ float v = smoothstep(0.35, 0.95, length((UV - 0.5) * vec2(1.0, 0.8))) * 0.7; float g = fract(sin(dot(FRAGCOORD.xy + floor(TIME * 12.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5; float ga = abs(g) * 0.08; COLOR = vec4(vec3(step(0.0, g)) * ga / (v + ga + 0.0001), v + ga * (1.0 - v)); }"
	vg.material = ShaderMaterial.new()
	vg.material.shader = sh
	ui.add_child(vg)
	var theme := Theme.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC", "PingFang TC"])
	theme.default_font = font
	kai.font_names = PackedStringArray(["DFKai-SB", "標楷體", "BiauKai", "Kaiti TC", "AR PL UKai TW MBE", "Noto Serif CJK TC"])
	theme.default_font_size = 28
	hud.theme = theme
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	task = label(Control.PRESET_TOP_LEFT)
	prompt = label(Control.PRESET_CENTER)
	sub = label(Control.PRESET_CENTER_BOTTOM)
	floorl = label(Control.PRESET_TOP_RIGHT)
	floorl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var top := CanvasLayer.new()
	top.layer = 10
	add_child(top)
	veil = ColorRect.new()
	veil.color = Color(0, 0, 0, 0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.gui_input.connect(func(e):
		if intro_ready and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: enter_game())
	top.add_child(veil)
	Game.changed.connect(refresh)
	menu()

func label(preset: int) -> Label:
	var l := Label.new()
	hud.add_child(l)
	l.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 40)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH if preset != Control.PRESET_TOP_LEFT else Control.GROW_DIRECTION_END
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_END
	return l

func open(title: String, buttons: Array, text := "") -> VBoxContainer:
	close()
	panel = ColorRect.new()
	panel.color = Color(0.05, 0.06, 0.07, 0.94)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(panel)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 80)
	panel.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	for t in [title, text]:
		var l := Label.new()
		l.text = t
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	for b in buttons: button(v, b[0], b[1])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player: get_tree().paused = true
	return v

func button(v: Node, t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(f)
	v.add_child(b)
	return b

func close():
	in_book = false
	if panel:
		panel.queue_free()
		panel = null
	get_tree().paused = false
	if player: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func menu():
	unload()
	close()
	panel = ColorRect.new()
	panel.color = Color("070909")
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(panel)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	vb.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vb.grow_vertical = Control.GROW_DIRECTION_BOTH
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)
	var t := head("隔壁住戶")
	t.add_theme_font_size_override("font_size", 110)
	t.add_theme_color_override("font_color", Color("cfc8b4"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var st := tl("The Neighbor Next Door")
	st.add_theme_color_override("font_color", Color("7d8582"))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(st)
	var gap := Control.new()
	gap.custom_minimum_size.y = 50
	vb.add_child(gap)
	var has_save := Game._read(Game.SAVE) != null or Game._read(Game.SAVE + ".bak") != null
	for b in [["新遊戲", ask_new, false], ["繼續", resume, not has_save], ["設定", settings.bind(menu), false], ["結束遊戲", get_tree().quit, false]]:
		var bt := button(vb, b[0], b[1])
		bt.custom_minimum_size = Vector2(380, 64)
		bt.disabled = b[2]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func ask_new():
	if FileAccess.file_exists(Game.SAVE):
		open("覆寫現有存檔？", [["確定開始新遊戲", new_game], ["返回", menu]])
	else: new_game()

func new_game():
	Game.reset()
	Game.save_game()
	intro()

func intro():
	close()
	unload()
	veil.color.a = 1.0
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	var vb := VBoxContainer.new()
	vb.name = "IntroText"
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 60)
	vb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	vb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	veil.add_child(vb)
	var ls := []
	for x in [["序章 - 入住", 26], ["Click to Continue", 20]]:
		var l := Label.new()
		l.theme = hud.theme
		l.text = x[0]
		l.add_theme_font_size_override("font_size", x[1])
		l.add_theme_color_override("font_color", Color("cfcfcf"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.modulate.a = 0.0
		vb.add_child(l)
		ls.append(l)
	var tw := veil.create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(ls[0], "modulate:a", 1.0, 1.5)
	tw.tween_interval(0.6)
	tw.tween_property(ls[1], "modulate:a", 1.0, 1.2)
	tw.tween_callback(func(): intro_ready = true)

func enter_game():
	intro_ready = false
	start()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := veil.get_node_or_null("IntroText")
	if vb:
		vb.name = "old"
		vb.create_tween().tween_property(vb, "modulate:a", 0.0, 0.5).finished.connect(vb.queue_free)
	veil.create_tween().tween_property(veil, "color:a", 0.0, 2.0)

func resume():
	if not Game.load_game(): return
	if Game.data.chapter >= 1: chapter_end()
	else:
		veil.color.a = 1.0
		start()
		veil.create_tween().tween_property(veil, "color:a", 0.0, 2.0)

func unload():
	get_tree().paused = false
	for n in [world, player]:
		if n:
			remove_child(n)
			n.queue_free()
	world = null
	player = null
	busy = false
	for l in [task, prompt, sub, floorl]: l.text = ""

func start():
	unload()
	world = World.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	if Game.data.checkpoint == "room":
		player.position = Vector3(3.2, 5.65, -10.5)
		player.rotation.y = -PI / 2
	else: player.position = Vector3(0, 0.05, 7.5)
	for id in world.items: world.items[id].action = use.bind(id)
	if Game.done("door"): world.items.door301.rotation.y = PI / 2
	if Game.done("light"): world.lamp.light_energy = 2.0
	close()
	refresh()
	if Game.data.checkpoint == "entrance": say("簡訊｜房東 陳國明：「歡迎入住永安公寓，請直接入住 301 號房，三樓，上樓就到了。」", 8.0)

func goals() -> Array:
	var g := [["前往三樓的 301 號房", Game.done("reach3f")], ["開啟 301 房門", Game.done("door")], ["打開房間電燈", Game.done("light")], ["閱讀桌上的租約", Game.done("lease")]]
	for k in SHOTS: g.append(["按 P 拍攝" + SHOTS[k], Game.done("shot_" + k)])
	g.append(["按 Tab 查看筆記", Game.done("notes")])
	return g

func ready_to_sleep() -> bool:
	return goals().all(func(g): return g[1])

func refresh():
	if not player: return
	task.text = "目標：回床上休息"
	for g in goals():
		if not g[1]:
			task.text = "目標：" + g[0]
			break

func say(t: String, secs := 4.0):
	sub.text = t
	get_tree().create_timer(secs, false).timeout.connect(func():
		if sub.text == t: sub.text = "")

func use(id: String):
	if busy: return
	if id.begins_with("block_"):
		gate(id)
		return
	if DOORS.has(id):
		say(DOORS[id])
		return
	match id:
		"door301":
			var d = world.items.door301
			var opening: bool = d.rotation.y < 0.5
			d.create_tween().tween_property(d, "rotation:y", PI / 2 if opening else 0.0, 0.8)
			beep(90, 0.25)
			Game.mark("door")
		"door302": say("門鎖著。房東說這間已經空了三年。")
		"switch":
			world.lamp.light_energy = 0.0 if world.lamp.light_energy > 0 else 2.0
			beep(900, 0.04)
			Game.mark("light")
		"lease":
			Game.add_evidence("E00")
			Game.data.checkpoint = "room"
			Game.mark("lease")
			inspect_lease()
		"bed":
			if ready_to_sleep(): sleep()
			else: say("還有事情沒做完。")
		_: say("你看了看" + SHOTS[id] + "。（按 P 拍照）")

func gate(id: String):
	say((DOWNMSG if id == "block_b1" else UPMSG).pick_random())

func cur_floor() -> int:
	return clampi(int(floor((player.position.y + 0.8) / 2.8)) + 1, 0, 5)

func photo():
	var t = player.target(4.0)
	if t == null or not SHOTS.has(t.id): 
		say("這裡沒有需要記錄的東西。")
		return
	if Game.done("shot_" + t.id): 
		say("已經拍過了。")
		return
	hud.visible = false
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://photo_%s.png" % t.id)
	hud.visible = true
	beep(1500, 0.05)
	Game.mark("shot_" + t.id)
	say("已保存基準照片：" + SHOTS[t.id])

func notebook():
	Game.mark("notes")
	hint = 0
	spread = 0
	book()

func turn(d: int):
	var n := clampi(spread + d, 0, 3)
	if n == spread: return
	spread = n
	book(d)

func tl(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", Color("2b2620"))
	return l

func head(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", kai)
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", Color("4a2f1f"))
	return l

func page_sections(i: int) -> Array:
	var fin := ""
	var cur := "回到床上休息"
	var cur_set := false
	for g in goals():
		if g[1]: fin += "----" + g[0] + "----\n"
		elif not cur_set:
			cur = g[0]
			cur_set = true
	match i:
		0: return [["目前章節", "序章「入住」"], ["目前任務", cur], ["已完成任務", fin if fin != "" else "（無）"]]
		1:
			var c := ""
			for id in Game.data.evidence_ids:
				if CLUES.has(id): c += CLUES[id][0] + "\n　" + CLUES[id][1] + "\n\n"
			for k in SHOTS:
				if Game.done("shot_" + k): c += "基準照片：" + SHOTS[k] + "\n　" + BASE[k] + "\n\n"
			return [["線索", c if c != "" else "（尚無）"]]
		2:
			var st := "你搬進永安公寓 301，房東說隔壁 302 空了三年。"
			for x in [["door", "你打開了 301 的房門。"], ["light", "房間亮了，看起來很普通。"], ["lease", "你仔細讀了租約。"]]:
				if Game.done(x[0]): st += "\n" + x[1]
			return [["故事進展", st]]
		3: return [["人物關係", ["林予安：你。自由影像剪輯師。", "陳國明：房東，態度親切。" if Game.done("lease") else "???", "???", "???", "???", "???"]]]
		4:
			var fl := ""
			for f in [[5, "5F", "501、502"], [4, "4F", "401、402"], [3, "3F", "301（你的房間）、302"], [2, "2F", "201、202"], [1, "1F", "大廳、101、102"], [0, "B1", "檔案室"]]:
				var ok: bool = Game.reach(f[0] if f[0] > 0 else -1)
				fl += f[1] + "　" + (f[2] if ok else "???") + ("　◀ 目前位置" if player and f[0] == cur_floor() else "") + "\n\n"
			return [["地圖", fl]]
		5: return [["照片", ""]]
		6: return [["工具", ""]]
	return []

var zpic: TextureRect
var zclosing := false

func zoom_photo(tex: Texture2D, from := Rect2()):
	var vs: Vector2 = hud.size
	if from.size == Vector2.ZERO: from = Rect2(vs / 2 - Vector2(40, 22), Vector2(80, 45))
	var ts := tex.get_size()
	var sz := ts * minf((vs.x - 160) / ts.x, (vs.y - 160) / ts.y)
	var target := Rect2((vs - sz) / 2, sz)
	var z := ColorRect.new()
	z.color = Color(0, 0, 0, 0)
	z.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(z)
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = from.position
	r.size = from.size
	z.add_child(r)
	var xb := Button.new()
	xb.text = "X"
	xb.visible = false
	xb.size = Vector2(56, 56)
	xb.position = Vector2(target.end.x - 66, target.position.y + 10)
	xb.pressed.connect(close_zoom)
	z.add_child(xb)
	z.set_meta("from", from)
	z.set_meta("xb", xb)
	zoom = z
	zpic = r
	zclosing = false
	var tw := z.create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(r, "position", target.position, 0.3)
	tw.tween_property(r, "size", target.size, 0.3)
	tw.tween_property(z, "color:a", 0.93, 0.3)
	tw.finished.connect(func(): xb.visible = true)

func close_zoom():
	if zoom == null or not is_instance_valid(zoom) or zclosing: return
	zclosing = true
	var z := zoom
	var from: Rect2 = z.get_meta("from")
	z.get_meta("xb").visible = false
	var tw := z.create_tween().set_parallel(true).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(zpic, "position", from.position, 0.25)
	tw.tween_property(zpic, "size", from.size, 0.25)
	tw.tween_property(z, "color:a", 0.0, 0.25)
	tw.finished.connect(func():
		z.queue_free()
		if zoom == z: zoom = null)

func make_page(i: int) -> Control:
	var pg := ColorRect.new()
	pg.color = Color("e8dfc8")
	pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var mg := MarginContainer.new()
	mg.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]: mg.add_theme_constant_override("margin_" + k, 30)
	pg.add_child(mg)
	var sc := ScrollContainer.new()
	mg.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	sc.add_child(v)
	for sec in page_sections(i):
		v.add_child(head(sec[0]))
		var lines: Array = sec[1] if sec[1] is Array else ([sec[1]] if sec[1] != "" else [])
		for t in lines:
			var l := tl(t)
			l.add_theme_constant_override("line_spacing", 8)
			v.add_child(l)
			if sec[1] is Array:
				var g := Control.new()
				g.custom_minimum_size.y = 10
				v.add_child(g)
	if i == 5:
		for k in SHOTS:
			var f: String = "user://photo_%s.png" % k
			if Game.done("shot_" + k) and FileAccess.file_exists(f):
				v.add_child(tl(SHOTS[k] + "（點擊放大）"))
				var r := TextureRect.new()
				r.texture = ImageTexture.create_from_image(Image.load_from_file(f))
				r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
				r.custom_minimum_size = Vector2(380, 214)
				r.mouse_filter = Control.MOUSE_FILTER_STOP
				r.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				r.gui_input.connect(func(e):
					if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: zoom_photo(r.texture, r.get_global_rect()))
				v.add_child(r)
			else: v.add_child(tl(SHOTS[k] + "：尚未拍攝"))
	if i == 6:
		if "E00" in Game.data.evidence_ids: button(v, "360° 檢視租約", inspect_lease)
		var h := button(v, "顯示提示", func(): pass)
		h.pressed.connect(func():
			var tips := ["方向：先到三樓的 301。", "物件：門、門邊開關、書桌、衣櫃、窗簾、床。", "答案：" + task.text]
			h.text = tips[min(hint, 2)]
			hint += 1)
	return pg

func flip(pg: Control, dir: int):
	await get_tree().process_frame
	if not is_instance_valid(pg): return
	pg.pivot_offset = Vector2(0.0 if dir > 0 else pg.size.x, 0)
	pg.scale.x = 0.05
	pg.create_tween().tween_property(pg, "scale:x", 1.0, 0.25)

func book(dir := 0):
	close()
	in_book = true
	panel = ColorRect.new()
	panel.color = Color(0.03, 0.03, 0.04, 0.95)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(panel)
	var cover := ColorRect.new()
	cover.color = Color("3b2a20")
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 50)
	panel.add_child(cover)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	cover.add_child(vb)
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)
	var pgs := [make_page(spread * 2), make_page(spread * 2 + 1)]
	for p in pgs: hb.add_child(p)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(nav)
	button(nav, "◀ 上一頁 (A)", turn.bind(-1)).disabled = spread == 0
	var l := Label.new()
	l.text = "　第 %d / 4 頁　" % (spread + 1)
	nav.add_child(l)
	button(nav, "下一頁 (D) ▶", turn.bind(1)).disabled = spread == 3
	button(nav, "　關閉　", close)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	if dir != 0: flip(pgs[1 if dir > 0 else 0], dir)

func label3d(t: String, pos: Vector3, back := false) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = font
	l.font_size = 30
	l.pixel_size = 0.0018
	l.width = 420
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate = Color("26231f")
	l.outline_size = 0
	l.double_sided = false
	l.position = pos
	if back: l.rotation.y = PI
	return l

func inspect_lease():
	close()
	panel = ColorRect.new()
	panel.color = Color("0b0d0e")
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(panel)
	var sc := SubViewportContainer.new()
	sc.stretch = true
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(sc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	sc.add_child(sv)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("0b0d0e")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("8a9490")
	sv.add_child(we)
	for r in [-35, 215]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = Vector3(r, 30, 0)
		sv.add_child(l)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 1.2)
	sv.add_child(cam)
	var obj := Node3D.new()
	sv.add_child(obj)
	var paper := MeshInstance3D.new()
	paper.mesh = BoxMesh.new()
	paper.mesh.size = Vector3(0.8, 1.1, 0.03)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("e6e0cc")
	paper.material_override = pm
	obj.add_child(paper)
	obj.add_child(label3d(LEASE, Vector3(0, 0.1, 0.016)))
	obj.add_child(label3d("承租須知：\n請依約繳納租金。", Vector3(0, 0.35, -0.016), true))
	var hot := MeshInstance3D.new()
	hot.mesh = BoxMesh.new()
	hot.mesh.size = Vector3(0.5, 0.2, 0.006)
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color("d9c98a")
	hot.material_override = hm
	hot.position = Vector3(0.05, -0.38, -0.019)
	obj.add_child(hot)
	hot.add_child(label3d("備註：限本人入住\n聯絡方式由房東代填", Vector3(0, 0, -0.004), true))
	hot.get_child(0).width = 260
	hot.get_child(0).font_size = 24
	var info := Label.new()
	info.theme = hud.theme
	info.text = "拖曳旋轉　滾輪縮放　點擊可疑處　Esc 關閉"
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30)
	info.grow_horizontal = Control.GROW_DIRECTION_BOTH
	info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.add_child(info)
	var x := Button.new()
	x.text = "關閉"
	x.pressed.connect(close)
	x.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 30)
	panel.add_child(x)
	insp = {"cam": cam, "obj": obj, "hot": hot, "info": info}
	var drag := [0.0]
	sc.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & 1:
			obj.rotation.y += e.relative.x * 0.01
			obj.rotation.x += e.relative.y * 0.01
			drag[0] += e.relative.length()
		elif e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: cam.position.z = max(0.6, cam.position.z - 0.1)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam.position.z = min(2.2, cam.position.z + 0.1)
			elif e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed: drag[0] = 0.0
				elif drag[0] < 6.0: try_hotspot(e.position))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func try_hotspot(pos: Vector2) -> bool:
	var c: Camera3D = insp.cam
	var o: Node3D = insp.obj
	if (o.global_basis * Vector3(0, 0, -1)).dot((c.global_position - o.global_position).normalized()) < 0.4: return false
	if c.unproject_position(insp.hot.global_position).distance_to(pos) > 70: return false
	Game.add_evidence("O00")
	Game.mark("insp_back")
	beep(1200, 0.08)
	insp.info.text = "發現新線索：" + CLUES["O00"][0] + "（已記入筆記）"
	return true

func settings(back: Callable):
	var v := open("設定", [["返回", back]])
	for s in [["fov", "視野 FOV", 60, 100, 1], ["sens", "滑鼠靈敏度", 0.2, 3, 0.1], ["volume", "主音量", 0, 1, 0.05]]:
		var l := Label.new()
		l.text = s[1]
		v.add_child(l)
		var sl := HSlider.new()
		sl.min_value = s[2]
		sl.max_value = s[3]
		sl.step = s[4]
		sl.value = Game.cfg[s[0]]
		sl.value_changed.connect(func(x):
			Game.cfg[s[0]] = x
			Game.apply_cfg()
			if player: player.cam.fov = Game.cfg.fov)
		v.add_child(sl)

func pause_menu():
	open("暫停", [["繼續", close], ["設定", settings.bind(pause_menu)], ["回主選單", menu]])

func beep(freq: float, secs: float):
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	var n := int(22050 * secs)
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(sin(TAU * freq * i / 22050.0) * 12000 * pow(1.0 - float(i) / n, 3)))
	w.data = b
	var p := AudioStreamPlayer.new()
	p.stream = w
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()

func sleep():
	busy = true
	var me := player
	for i in 6:
		await get_tree().create_timer(1.8 if i == 3 else 0.7, false).timeout
		if player != me: return
		beep(70, 0.3)
		sub.text = "［牆後傳來敲擊聲］" + "叩".repeat(i % 3 + 1)
	await get_tree().create_timer(2.0, false).timeout
	if player != me: return
	Game.data.chapter = 1
	Game.mark("prologue_done")
	chapter_end()

func chapter_end():
	unload()
	open("隔壁住戶", [["回主選單", menu]], "序章「入住」完。\n第一章尚在開發中，你的進度已保存。")

func _process(_dt):
	if player:
		floorl.text = "B1" if cur_floor() == 0 else "%dF" % cur_floor()
		if player.position.y > 5.0 and not Game.done("reach3f"): Game.mark("reach3f")
	if not player or panel: return
	var t = player.target()
	prompt.text = "·" if t == null else "·\n[E] " + t.prompt

func _unhandled_input(e):
	if not player or not (e is InputEventKey and e.pressed and not e.echo): return
	if panel:
		if zoom != null and is_instance_valid(zoom):
			close_zoom()
			return
		if in_book and e.physical_keycode in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
			turn(-1 if e.physical_keycode in [KEY_A, KEY_LEFT] else 1)
			return
		if e.physical_keycode in [KEY_ESCAPE, KEY_TAB, KEY_Q]: close()
		return
	match e.physical_keycode:
		KEY_E:
			var t = player.target()
			if t: t.interact()
		KEY_P:
			if not busy: photo()
		KEY_TAB: notebook()
		KEY_Q: open("手機", [["收起", close]], "房東 陳國明：「歡迎入住，有事隨時找我。」")
		KEY_ESCAPE: pause_menu()
