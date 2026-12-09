extends Node
signal changed
const SAVE := "user://save_v1.json"
var data := {}
var cfg := {"fov": 75.0, "sens": 1.0, "volume": 0.8}

func _ready():
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		for k in cfg: cfg[k] = c.get_value("s", k, cfg[k])
	apply_cfg()
	reset()

func apply_cfg():
	AudioServer.set_bus_volume_db(0, linear_to_db(cfg.volume))
	var c := ConfigFile.new()
	for k in cfg: c.set_value("s", k, cfg[k])
	c.save("user://settings.cfg")

func reset():
	data = {"version": 1, "chapter": 0, "checkpoint": "entrance", "evidence_ids": [], "triggered_events": []}

func reach(level: int) -> bool:
	var c := int(data.chapter)
	if level >= 1 and level <= 3: return true
	if level == 4: return c >= 3
	if level == 5: return c >= 6
	if level < 0: return c >= 5
	return false

func done(e: String) -> bool:
	return e in data.triggered_events

func mark(e: String):
	if done(e): return
	data.triggered_events.append(e)
	save_game()
	changed.emit()

func add_evidence(id: String):
	if id in data.evidence_ids: return
	data.evidence_ids.append(id)
	save_game()

func save_game():
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(data))
	f.close()
	if _read(SAVE) != null: DirAccess.copy_absolute(SAVE, SAVE + ".bak")
	DirAccess.rename_absolute(SAVE + ".tmp", SAVE)

func _read(p: String):
	if not FileAccess.file_exists(p): return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary and d.has("triggered_events") else null

func load_game() -> bool:
	var d = _read(SAVE)
	if d == null: d = _read(SAVE + ".bak")
	if d == null: return false
	data = d
	return true
