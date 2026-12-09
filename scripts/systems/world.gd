extends Node3D
const Item = preload("res://scripts/interactions/interactable.gd")
const WALL := Color("d2c8ae")
const TILE := Color("7c7e7a")
const CONC := Color("8a8c88")
const PAST := Color("b9b09c")
const RED := Color("8e2f27")
const WOOD := Color("655044")
var items := {}
var lamp: OmniLight3D

const SH := preload("res://scripts/systems/old.gdshader")
var slope := 0.0
var fl := []
var rem := StandardMaterial3D.new()

func plate(t: String, parent: Node, pos: Vector3, ry: float, w := 0.26):
	var hd := Node3D.new()
	hd.position = pos
	hd.rotation.y = ry
	box(Vector3.ZERO, Vector3(w, 0.14, 0.008), Color("e8e8e0"), false, hd)
	var l := Label3D.new()
	l.text = t
	l.font = SystemFont.new()
	l.font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC"])
	l.font_size = 64
	l.pixel_size = 0.0018
	l.modulate = Color("1a1a1a")
	l.outline_size = 0
	l.position.z = 0.006
	hd.add_child(l)
	parent.add_child(hd)

func mat(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH
	m.set_shader_parameter("col", c)
	m.set_shader_parameter("slope", slope)
	m.set_shader_parameter("kind", 0 if c == WALL else 4 if (c == TILE or c == CONC) else 2 if c == WOOD else 5 if c == PAST else 3)
	return m

func box(pos: Vector3, size: Vector3, c: Color, solid := true, parent: Node = self) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.position = pos
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.mesh.size = size
	mi.material_override = mat(c)
	root.add_child(mi)
	if solid: _shape(root, size)
	parent.add_child(root)
	return root

func _shape(body: Node, size: Vector3, off := Vector3.ZERO):
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	cs.position = off
	body.add_child(cs)

func item(id: String, prompt: String, pos: Vector3, size: Vector3, c: Color) -> Node3D:
	var b = Item.new()
	b.id = id
	b.prompt = prompt
	b.position = pos
	box(Vector3.ZERO, size, c, false, b)
	_shape(b, size)
	add_child(b)
	items[id] = b
	return b

func flight(x: float, z0: float, y0: float, z1: float, y1: float):
	var run := absf(z1 - z0)
	var rise := y1 - y0
	var ang := atan(rise / (z0 - z1))
	var body := StaticBody3D.new()
	body.position = Vector3(x, (y0 + y1) * 0.5 - 0.08 / cos(absf(ang)), (z0 + z1) * 0.5)
	body.rotation.x = ang
	_shape(body, Vector3(1.22, 0.16, Vector2(run, absf(rise)).length() + 0.5))
	add_child(body)
	var n := maxi(int(round(absf(rise) / 0.18)), 4)
	for i in n:
		var t := (float(i) + 0.5) / float(n)
		box(Vector3(x, lerpf(y0, y1, t) - 0.08, lerpf(z0, z1, t)), Vector3(1.22, 0.16, run / n * 0.88), TILE, false)

func landing(floor_n: int, south: bool, open_east: bool, open_north: bool) -> float :
	var y := float(floor_n - 1) * 2.8
	var z0 := -7.2 if south else -1.55
	var z1 := -5.65 if south else (0.2 if open_north else -0.2)
	var zc := (z0 + z1) * 0.5
	var zd := z1 - z0
	box(Vector3(0, y - 0.1, zc), Vector3(3.3, 0.2, zd), TILE)
	var cz0 := z0 + (0.08 if south else 0.5)
	var cz1 := z1 - (0.5 if south else 0.08)
	box(Vector3(0, y + 2.55, (cz0 + cz1) * 0.5), Vector3(3.3, 0.1, cz1 - cz0), CONC)
	box(Vector3(-1.72, y + 1.25, zc), Vector3(0.12, 2.5, zd), CONC)
	if not open_east: box(Vector3(1.72, y + 1.25, zc), Vector3(0.12, 2.5, zd), CONC)
	if south: box(Vector3(0, y + 1.25, z0), Vector3(3.3, 2.5, 0.12), CONC)
	elif not open_north: box(Vector3(0, y + 1.25, z1), Vector3(3.3, 2.5, 0.12), CONC)
	plate("B1" if floor_n <= 0 else "%dF" % floor_n, self, Vector3(-1.58, y + 1.5, zc), PI / 2)
	light(Vector3(-0.2, y + 2.25, zc), Color("ffe3b0"), 0.85, 4.5)
	return zc

func hall(floor_n: int, zc: float, doors: Array):
	var y := float(floor_n - 1) * 2.8
	var x0 := 1.4
	var x1 := 4.15
	var xc := (x0 + x1) * 0.5
	box(Vector3(xc, y - 0.1, zc), Vector3(x1 - x0 + 0.35, 0.2, 1.55), TILE)
	box(Vector3(xc, y + 2.55, zc), Vector3(x1 - x0, 0.1, 1.55), CONC)
	box(Vector3(xc, y + 1.25, zc - 0.82), Vector3(x1 - x0, 2.5, 0.1), CONC)
	box(Vector3(xc, y + 1.25, zc + 0.82), Vector3(x1 - x0, 2.5, 0.1), CONC)
	box(Vector3(x1, y + 1.25, zc), Vector3(0.12, 2.5, 1.55), CONC)
	light(Vector3(xc, y + 2.25, zc), Color("ffe3b0"), 0.7, 3.5)
	var i := 0
	for d in doors:
		var zz := zc if doors.size() == 1 else zc + (-0.38 if i == 0 else 0.38)
		item(d[0], d[1], Vector3(x1 - 0.16, y + 1.0, zz), Vector3(0.1, 1.9, 0.62), WOOD)
		plate(d[2], self, Vector3(x1 - 0.22, y + 1.7, zz), -PI / 2)
		i += 1

func chain(id: String, prompt: String, x: float, z: float, y: float):
	item(id, prompt, Vector3(x, y, z), Vector3(1.2, 1.25, 0.55), Color("5a2a22"))

func tower():
	var zn := -1.55
	var zs := -5.65
	landing(1, false, false, true)
	var z3 := landing(3, false, true, false)
	var z5 := landing(5, false, true, false)
	var zb := landing(0, true, true, false)
	var z2 := landing(2, true, true, false)
	var z4 := landing(4, true, true, false)
	flight(-0.72, zn, 0.0, zs, 2.8)
	flight(0.72, zs, 2.8, zn, 5.6)
	flight(-0.72, zn, 5.6, zs, 8.4)
	flight(0.72, zs, 8.4, zn, 11.2)
	flight(0.72, zn, 0.0, zs, -2.8)
	box(Vector3(-1.62, 4.4, -3.7), Vector3(0.12, 16.2, 3.5), CONC)
	box(Vector3(1.62, 4.4, -3.7), Vector3(0.12, 16.2, 3.5), CONC)
	box(Vector3(0, 4.4, -3.7), Vector3(0.1, 16.2, 3.5), CONC)
	hall(2, z2, [["door201", "查看 201", "201"], ["door202", "查看 202", "202"]])
	hall(4, z4, [["door401", "查看 401", "401"], ["door402", "查看 402", "402"]])
	hall(5, z5, [["door501", "查看 501", "501"], ["door502", "查看 502", "502"]])
	hall(0, zb, [["doorb1", "查看檔案室", "B1"]])
	link_301(z3)
	if not Game.reach(4): chain("block_up", "查看往上的樓梯", -0.72, -2.15, 6.35)
	if not Game.reach(5): chain("block_5", "查看往五樓的樓梯", 0.72, -5.15, 9.15)
	if not Game.reach(-1): chain("block_b1", "查看往下的樓梯", 0.72, -2.15, 0.15)

func link_301(z_landing: float):
	var y := 5.6
	box(Vector3(2.05, y - 0.1, z_landing), Vector3(1.4, 0.2, 1.25), TILE)
	box(Vector3(2.35, y - 0.1, -4.15), Vector3(1.05, 0.2, 6.2), TILE)
	box(Vector3(1.55, y - 0.1, -7.0), Vector3(2.7, 0.2, 0.9), TILE)
	box(Vector3(1.55, y + 2.45, -7.0), Vector3(2.7, 0.1, 0.9), CONC)
	box(Vector3(1.95, y + 1.2, -7.5), Vector3(2.0, 2.4, 0.1), CONC)
	box(Vector3(0.05, y + 1.2, -8.5), Vector3(0.1, 2.4, 2.5), CONC)
	box(Vector3(0.5, y - 0.1, -8.25), Vector3(0.75, 0.2, 2.15), TILE)
	box(Vector3(2.35, y + 2.45, -4.15), Vector3(1.05, 0.1, 6.2), CONC)
	box(Vector3(2.92, y + 1.2, -4.15), Vector3(0.1, 2.4, 6.2), CONC)
	box(Vector3(1.78, y + 1.2, -4.0), Vector3(0.1, 2.4, 4.3), CONC)
	box(Vector3(0.95, y + 1.2, -8.3), Vector3(0.08, 2.4, 2.0), CONC)
	light(Vector3(2.35, y + 2.15, -4.2), Color("ffe3b0"), 0.75, 6.0)

func light(pos: Vector3, c: Color, e: float, r := 6.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.shadow_enabled = true
	if e >= 0.6: fl.append([l, e, fl.size() * 2.1])
	add_child(l)
	return l

func _ready():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("0b0e10")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("3a4846")
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.ambient_light_energy = 0.14
	env.environment.adjustment_enabled = true
	env.environment.adjustment_contrast = 1.18
	env.environment.adjustment_brightness = 0.95
	env.environment.adjustment_saturation = 0.85
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color("101618")
	env.environment.fog_density = 0.04
	add_child(env)
	var wc := CONC
	# 公寓大門與 1F 玄關
	box(Vector3(0, -0.1, 2), Vector3(4, 0.2, 4), TILE)
	box(Vector3(0, -0.1, 6.6), Vector3(6.4, 0.2, 5.2), TILE)
	box(Vector3(-1.55, 1.4, 4.1), Vector3(0.9, 2.8, 0.2), wc)
	box(Vector3(1.55, 1.4, 4.1), Vector3(0.9, 2.8, 0.2), wc)
	box(Vector3(0, 2.55, 4.1), Vector3(2.2, 0.5, 0.2), wc)
	box(Vector3(0.95, 1.1, 4.35), Vector3(0.08, 2.15, 0.85), Color("2f3d38"), false)
	plate("永安公寓", self, Vector3(0, 3.15, 4.32), 0, 0.62)
	light(Vector3(0, 2.8, 5.4), Color("ffe3b0"), 1.0, 6.0)
	for s in [-1, 1]:
		box(Vector3(s * 2.1, 1.4, 2), Vector3(0.2, 2.8, 4), wc)
		box(Vector3(s * 1.45, 1.4, -0.05), Vector3(1.3, 2.8, 0.1), wc)
		box(Vector3(s * 3.3, 1.3, 6.6), Vector3(0.2, 2.6, 5.2), wc)
	box(Vector3(0, 1.3, 9.25), Vector3(6.8, 2.6, 0.2), wc)
	box(Vector3(0, 2.9, 2), Vector3(4, 0.2, 4), wc)
	for i in 6:
		box(Vector3(-1.98, 1.4 + (i % 2) * 0.25, 1.0 + (i / 2) * 0.35), Vector3(0.08, 0.2, 0.3), Color("6d7478"), false)
	item("door101", "查看 101 管理室", Vector3(-1.95, 1.05, 2.4), Vector3(0.12, 1.9, 0.8), WOOD)
	item("door102", "查看 102 雜物間", Vector3(1.95, 1.05, 2.4), Vector3(0.12, 1.9, 0.8), WOOD)
	plate("101", self, Vector3(-1.82, 1.75, 2.4), PI / 2)
	plate("102", self, Vector3(1.82, 1.75, 2.4), -PI / 2)
	tower()
	# 3F 走廊
	box(Vector3(0.6, 5.5, -11), Vector3(2.8, 0.2, 4), TILE)
	box(Vector3(-0.9, 7, -11), Vector3(0.2, 2.8, 4), wc)
	box(Vector3(0.6, 7, -13.1), Vector3(2.8, 2.8, 0.2), wc)
	box(Vector3(1.45, 7, -8.95), Vector3(1.1, 2.8, 0.1), wc)
	box(Vector3(-0.78, 6.65, -11), Vector3(0.05, 2.1, 1), RED, false)
	item("door302", "查看 302", Vector3(-0.72, 6.65, -11), Vector3(0.06, 0.2, 0.2), Color("8a8f90"))
	wc = WALL
	# 301
	box(Vector3(5, 5.5, -10.75), Vector3(6, 0.2, 5.5), PAST)
	box(Vector3(4.55, 8.5, -10.75), Vector3(7.1, 0.2, 5.7), wc)
	box(Vector3(5, 7, -7.9), Vector3(6, 2.8, 0.2), wc)
	box(Vector3(5, 7, -13.6), Vector3(6, 2.8, 0.2), wc)
	box(Vector3(8.1, 7, -10.75), Vector3(0.2, 2.8, 5.5), wc)
	box(Vector3(2, 7, -12.25), Vector3(0.15, 2.8, 2.5), wc)
	box(Vector3(2, 7, -9), Vector3(0.15, 2.8, 2), wc)
	box(Vector3(2, 8.05, -10.5), Vector3(0.15, 0.7, 1), wc)
	var door := item("door301", "開 / 關 301 房門", Vector3(2, 5.6, -11), Vector3.ONE * 0.01, WOOD)
	door.get_child(1).shape.size = Vector3(0.08, 2.1, 1)
	door.get_child(1).position = Vector3(0, 1.05, 0.5)
	box(Vector3(0, 1.05, 0.5), Vector3(0.08, 2.1, 1), RED, false, door)
	box(Vector3(-0.07, 1.0, 0.85), Vector3(0.06, 0.06, 0.15), Color("d7b477"), false, door)
	item("switch", "電燈開關", Vector3(2.11, 6.9, -9.75), Vector3(0.05, 0.14, 0.1), Color("e8e4d4"))
	# 家具
	box(Vector3(4.5, 6.35, -12.9), Vector3(1.6, 0.08, 0.8), WOOD)
	for x in [3.8, 5.2]:
		for z in [-13.2, -12.6]: box(Vector3(x, 5.95, z), Vector3(0.08, 0.7, 0.08), WOOD)
	item("table", "桌面", Vector3(4.5, 6.4, -12.9), Vector3(1.4, 0.02, 0.7), Color("7a6252"))
	item("lease", "閱讀租約", Vector3(4.7, 6.43, -12.75), Vector3(0.25, 0.02, 0.35), Color("e6e0cc"))
	box(Vector3(4.1, 6.48, -12.85), Vector3(0.1, 0.14, 0.1), Color.WHITE, false)
	box(Vector3(4.5, 6.05, -12.2), Vector3(0.45, 0.08, 0.45), WOOD)
	box(Vector3(4.5, 6.35, -12.0), Vector3(0.45, 0.55, 0.06), WOOD)
	item("wardrobe", "衣櫃", Vector3(6.8, 6.6, -13.2), Vector3(1.4, 2, 0.6), Color("4d3c33"))
	box(Vector3(6.8, 6.6, -12.89), Vector3(0.02, 1.9, 0.01), Color("22282a"), false)
	item("bed", "上床休息", Vector3(6.9, 5.85, -8.8), Vector3(2, 0.5, 1.4), Color("6c7886"))
	box(Vector3(7.6, 6.18, -8.8), Vector3(0.4, 0.15, 0.9), Color("d9d6ca"), false)
	box(Vector3(7.96, 7.1, -11), Vector3(0.02, 1.2, 1.6), Color("1c2b3a"), false)
	var curtain := item("curtain", "窗簾", Vector3(7.9, 7.05, -11), Vector3(0.08, 1.5, 1.8), Color("cdbf9f"))
	for i in 9: box(Vector3(-0.05, 0, -0.8 + i * 0.2), Vector3(0.04, 1.5, 0.09), Color("b9aa88"), false, curtain)
	light(Vector3(0, 2.5, 5.6), Color("ffe3b0"), 1.15, 6.5)
	light(Vector3(0, 2.5, 2), Color("ffe3b0"), 1.2, 5.5)
	light(Vector3(0.5, 8.0, -11), Color("ffe3b0"), 1.0, 5.0)
	light(Vector3(7.4, 7.2, -11), Color("5d7fae"), 0.5, 4)
	lamp = light(Vector3(4.8, 8.0, -10.8), Color("d7b477"), 0.0, 7)
	# 日光燈管、扶手、天花板水管
	var em := StandardMaterial3D.new()
	em.albedo_color = Color("dfeee4")
	em.emission_enabled = true
	em.emission = Color("ffd9a0")
	em.emission_energy_multiplier = 3.0
	for p in [Vector3(0, 2.62, 2), Vector3(0.5, 8.12, -11), Vector3(0, 2.62, 5.6)]:
		var t := MeshInstance3D.new()
		t.mesh = SphereMesh.new()
		t.mesh.radius = 0.06
		t.mesh.height = 0.12
		t.material_override = em
		t.position = p
		add_child(t)
	box(Vector3(0.6, 8.2, -12.85), Vector3(2.8, 0.1, 0.1), Color("6b7275"), false)
	box(Vector3(-0.2, 8.2, -11.5), Vector3(0.1, 0.1, 3), Color("6b7275"), false)
	# 細節：踢腳板、門框、門牌、公佈欄、電表、滅火器、房間燈管
	for b in [[Vector3(5, 5.66, -13.485), Vector3(5.9, 0.12, 0.03)], [Vector3(5, 5.66, -8.015), Vector3(5.9, 0.12, 0.03)], [Vector3(7.985, 5.66, -10.75), Vector3(0.03, 0.12, 5.4)], [Vector3(2.09, 5.66, -12.25), Vector3(0.03, 0.12, 2.5)], [Vector3(2.09, 5.66, -9), Vector3(0.03, 0.12, 2)]]:
		box(b[0], b[1], Color("3f342d"), false)
	for z in [-11.03, -9.97]: box(Vector3(2, 6.65, z), Vector3(0.22, 2.1, 0.06), Color("6f231d"), false)
	box(Vector3(2, 7.7, -10.5), Vector3(0.22, 0.06, 1.1), Color("6f231d"), false)
	plate("301", door, Vector3(-0.06, 1.6, 0.5), -PI / 2)
	plate("302", self, Vector3(-0.75, 7.15, -11), PI / 2)
	box(Vector3(-1.98, 1.5, 3.1), Vector3(0.04, 0.9, 1.2), Color("6b4f36"), false)
	for i in 4: box(Vector3(-1.955, 1.38 + (i % 2) * 0.25, 2.65 + i * 0.28), Vector3(0.01, 0.3, 0.22), Color("d8d2bf"), false)
	box(Vector3(1.95, 1.9, 1.5), Vector3(0.1, 0.6, 0.5), Color("5b6063"), false)
	box(Vector3(1.88, 0.5, 0.4), Vector3(0.2, 0.5, 0.2), Color("a54b42"), false)
	rem.albedo_color = Color("dfeee4")
	rem.emission_enabled = true
	rem.emission = Color("f0d9a8")
	var rt := MeshInstance3D.new()
	rt.mesh = CylinderMesh.new()
	rt.mesh.top_radius = 0.22
	rt.mesh.bottom_radius = 0.22
	rt.mesh.height = 0.06
	rt.material_override = rem
	rt.position = Vector3(4.8, 8.38, -10.8)
	add_child(rt)
	# 夜光開關：發光面板 + 指示燈 + 微弱綠光
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("9fe8b0")
	gm.emission_enabled = true
	gm.emission = Color("7dff9a")
	gm.emission_energy_multiplier = 0.7
	for g in [[Vector3(2.14, 6.9, -9.75), Vector3(0.008, 0.11, 0.07)], [Vector3(2.145, 7.0, -9.75), Vector3(0.01, 0.025, 0.025)]]:
		var gi := MeshInstance3D.new()
		gi.mesh = BoxMesh.new()
		gi.mesh.size = g[1]
		gi.material_override = gm
		gi.position = g[0]
		add_child(gi)
	var gl := OmniLight3D.new()
	gl.position = Vector3(2.4, 6.9, -9.75)
	gl.light_color = Color("7dff9a")
	gl.light_energy = 0.12
	gl.omni_range = 1.8
	add_child(gl)
	var fill := OmniLight3D.new()
	fill.position = Vector3(4.8, 7.6, -10.8)
	fill.light_color = Color("6f8fb8")
	fill.light_energy = 0.3
	fill.omni_range = 7.0
	add_child(fill)
	# 紅色塑膠袋、天花板電線、家具細節
	var bag := MeshInstance3D.new()
	bag.mesh = SphereMesh.new()
	bag.mesh.radius = 0.1
	bag.mesh.height = 0.3
	bag.material_override = StandardMaterial3D.new()
	bag.material_override.albedo_color = Color("b8322a")
	bag.material_override.roughness = 0.2
	bag.position = Vector3(1.35, 0.22, 1.15)
	bag.scale = Vector3(1, 1, 0.7)
	add_child(bag)
	for w in [[Vector3(0.6, 8.35, -12.2), Vector3(2.6, 0.015, 0.015)], [Vector3(0.6, 8.3, -9.6), Vector3(2.6, 0.015, 0.015)], [Vector3(0.9, 2.7, 3.0), Vector3(1.8, 0.015, 0.015)]]:
		box(w[0], w[1], Color("111111"), false)
	box(Vector3(6.6, 6.13, -8.8), Vector3(1.3, 0.06, 1.38), Color("8a6f64"), false)
	box(Vector3(7.95, 6.5, -8.8), Vector3(0.08, 0.8, 1.5), WOOD, false)
	for x in [6.65, 6.95]: box(Vector3(x, 6.6, -12.86), Vector3(0.03, 0.2, 0.03), Color("b8a77a"), false)
	box(Vector3(4.5, 6.2, -12.52), Vector3(0.5, 0.12, 0.02), Color("4d3c33"), false)
	box(Vector3(5.6, 7.3, -13.48), Vector3(0.22, 0.22, 0.01), RED, false).rotation.z = PI / 4

func _process(_d):
	rem.emission_energy_multiplier = 1.8 if lamp.light_energy > 0.1 else 0.0
	var t := Time.get_ticks_msec() / 1000.0
	for f in fl: f[0].light_energy = f[1] * (0.9 + 0.1 * sin(t * 0.7 + f[2]) * sin(t * 0.23 + f[2]))
