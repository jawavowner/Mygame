extends Node3D

# Главы: название, цвет света, записи, код, где подсказка в памяти, рация, два ответа
const CH = [
	["Жилой сектор", Color(1,0.75,0.5), ["Экран: «Если ты читаешь это сообщение, значит, эксперимент повторился. Не выходи на поверхность».", "Записка: «Код двери — номер моей каюты. Я написала его там, где помнят только стены»."], "0417", "Каюта 0417", "«Илья... ты меня слышишь? Поднимайся. Я жду».", "Откуда ты знаешь моё имя?", "Молчать"],
	["Медицинский блок", Color(0.7,0.9,1), ["Карта пациента: «Субъект И. Цикл 6. Память стирается не полностью».", "Аудиозапись, расшифровка: «Шкаф открывается годом начала минус десять. Сейчас 2049-й»."], "2039", "Начало: 2039", "«Врачи лгали тебе. Ты ведь это чувствуешь?»", "Да, расскажи", "Я тебе не верю"],
	["Лаборатория", Color(0.6,1,0.7), ["Журнал: «Мы записываем сознание и возвращаем его в тело. Цикл за циклом».", "Пометка: «Код — число участников, затем число выживших»."], "1201", "12 вошли. 01 остался", "«Остался один. Как думаешь, кто?»", "Это я?", "Замолчи"],
	["Серверная", Color(0.4,0.6,1), ["Восстановленный файл: ваш голос. «Если я снова всё забуду, не доверяй сигналу сразу».", "Индекс архива повреждён. Ключ остался только в памяти."], "7734", "Архив 7734", "«Та запись — подделка. Сотри её».", "Стереть запись", "Сохранить запись"],
	["Технический этаж", Color(1,0.4,0.2), ["Инструкция: «Отключать контуры строго так: воздух (3), вода (1), свет (4), замки (2)».", "Граффити: «Система безопасности держит не нас. Она держит то, что снаружи»."], "3142", "3 - 1 - 4 - 2", "«Отключай всё. Так мы наконец встретимся».", "Хорошо", "Что будет со станцией?"],
	["Сектор наблюдения", Color(0.6,0.7,0.9), ["За стеклом пепельное небо. На холме стоит человек с рацией. У него ваша походка.", "Отчёт: «Код бункера — год, в котором вы себя обнаружили»."], "2049", "Сейчас 2049", "«Видишь меня? Помаши».", "Помахать", "Отойти от стекла"],
	["Бункер управления", Color(1,0.2,0.2), ["Протокол: «Голос на поверхности — это копия субъекта из первого цикла. Ей нужно тело».", "Ваша подпись под протоколом. Эксперимент придумали вы.", "Последняя строка: «Шлюз: номер цикла, дважды»."], "0707", "Цикл 07", "«Да, я — это ты. Первый. Разве я не заслужил солнце?»", "Заслужил", "Нет"],
]

var chapter = 0
var trust = 0
var seen_truth = 0
var body : CharacterBody3D
var cam : Camera3D
var room : Node3D
var memory_nodes = []
var memory_on = false
var ui : CanvasLayer
var hint : Label
var panel : PanelContainer
var box : VBoxContainer
var env : Environment
var lamps = []
var t = 0.0

func _ready():
	var we = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.15,0.17,0.22)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.03
	we.environment = env
	add_child(we)
	body = CharacterBody3D.new()
	var col = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	col.shape = cap
	col.position.y = 0.85
	body.add_child(col)
	cam = Camera3D.new()
	cam.position.y = 1.6
	body.add_child(cam)
	var torch = SpotLight3D.new()
	torch.spot_range = 12
	torch.light_energy = 1.5
	torch.shadow_enabled = true
	cam.add_child(torch)
	add_child(body)
	_make_ui()
	_sound(55.0, 0.02, -14, true)
	_build()

func _make_ui():
	ui = CanvasLayer.new()
	add_child(ui)
	hint = Label.new()
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -60
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(hint)
	var dot = Label.new()
	dot.text = "·"
	dot.set_anchors_preset(Control.PRESET_CENTER)
	ui.add_child(dot)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(center)
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	panel.hide()

# Окно: текст и кнопки [[надпись, действие]]
func _show(text, buttons):
	for c in box.get_children():
		c.queue_free()
	var l = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 620
	box.add_child(l)
	for b in buttons:
		var btn = Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1])
		box.add_child(btn)
	panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _close():
	panel.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _block(pos, size, color, solid = true):
	var mi = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.7
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	room.add_child(mi)
	if solid:
		var sb = StaticBody3D.new()
		var cs = CollisionShape3D.new()
		var sh = BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _prop(slot, pos, rot = 0.0):
	var path = "res://models/%s/model.gltf" % slot
	if ResourceLoader.exists(path):
		var m = load(path).instantiate()
		m.position = pos
		m.rotation.y = rot
		room.add_child(m)
		_block(pos + Vector3(0,0.4,0), Vector3(0.7,0.8,0.7), Color.BLACK).transparency = 1.0
	else:
		_block(pos + Vector3(0,0.4,0), Vector3(0.9,0.8,0.7), Color(0.25,0.27,0.3))

func _use(pos, label, action, color):
	var m = _block(pos, Vector3(0.35,0.25,0.35), color)
	m.mesh.material.emission_enabled = true
	m.mesh.material.emission = color
	var sb = m.get_child(0)
	sb.set_meta("label", label)
	sb.set_meta("action", action)

func _lamp(pos, color):
	var o = OmniLight3D.new()
	o.position = pos
	o.light_color = color
	o.omni_range = 9
	o.shadow_enabled = true
	room.add_child(o)
	lamps.append(o)

func _build():
	if room:
		room.queue_free()
	room = Node3D.new()
	add_child(room)
	lamps.clear()
	memory_nodes.clear()
	memory_on = false
	body.position = Vector3(0, 0.05, 6)
	body.rotation = Vector3.ZERO
	body.velocity = Vector3.ZERO
	cam.rotation = Vector3.ZERO
	if chapter == CH.size():
		_surface()
		return
	var c = CH[chapter]
	var wall = Color(0.22,0.24,0.26)
	_block(Vector3(0,-0.1,0), Vector3(12,0.2,16), Color(0.12,0.12,0.13))
	_block(Vector3(0,3.4,0), Vector3(12,0.2,16), wall)
	for x in [-6, 6]:
		_block(Vector3(x,1.65,0), Vector3(0.2,3.3,16), wall)
	for z in [-8, 8]:
		_block(Vector3(0,1.65,z), Vector3(12,3.3,0.2), wall)
	# перегородки: у каждой главы своя планировка
	var side = 1 if chapter % 2 == 0 else -1
	_block(Vector3(-2.5 * side,1.65,1.5), Vector3(7,3.3,0.2), wall)
	_block(Vector3(2.5 * side,1.65,-3), Vector3(7,3.3,0.2), wall)
	_lamp(Vector3(0,3,5), c[1])
	_lamp(Vector3(-3,3,-1), c[1])
	_lamp(Vector3(2,3,-6), c[1])
	var sets = [["bed","chair","shelf"],["bed","shelf","chair"],["desk","barrel","shelf"],["shelf","shelf","desk"],["barrel","crate","barrel"],["chair","desk","radio"],["desk","radio","crate"]]
	for i in 3:
		_prop(sets[chapter][i], [Vector3(-4.8,0,5), Vector3(4.8,0,-0.5), Vector3(-4.5,0,-6)][i], i * 1.5)
	var spots = [Vector3(4,1,4), Vector3(-4,1,-1), Vector3(4,1,-6)]
	for i in c[2].size():
		var text = c[2][i]
		_prop("desk", Vector3(spots[i].x,0,spots[i].z))
		_use(spots[i] + Vector3(0,0.25,0), "Прочитать запись", func(): _show(text, [["Закрыть", _close]]), Color(0.9,0.8,0.5))
	var echo = Label3D.new()
	echo.text = c[4]
	echo.font_size = 96
	echo.modulate = Color(0.3,0.8,1)
	echo.position = Vector3(-5.85,2,-5)
	echo.rotation.y = PI / 2
	echo.hide()
	room.add_child(echo)
	memory_nodes.append(echo)
	_block(Vector3(0,1.3,-7.85), Vector3(1.6,2.6,0.1), Color(0.35,0.15,0.1))
	_use(Vector3(1.2,1.3,-7.75), "Ввести код", func(): _keypad(""), Color(1,0.2,0.2))
	_show("Глава %d. %s\n\nWASD: идти. Мышь: смотреть. E: действие. F: воспоминание. Esc: мышь." % [chapter + 1, c[0]], [["Начать", _close]])

func _keypad(entered):
	var buttons = []
	for d in "0123456789":
		buttons.append([d, func(): _digit(entered + d)])
	buttons.append(["Отойти", _close])
	_show("Код: " + entered + "_".repeat(4 - entered.length()), buttons)
	var grid = GridContainer.new()
	grid.columns = 5
	box.add_child(grid)
	for b in box.get_children():
		if b is Button and not b.is_queued_for_deletion() and b.text.length() == 1:
			b.custom_minimum_size.x = 110
			b.reparent(grid)

func _digit(code):
	_sound(600.0, 0.0, -12)
	if code.length() < 4:
		_keypad(code)
	elif code == CH[chapter][3]:
		_radio()
	else:
		_show("Неверный код.", [["Ещё раз", func(): _keypad("")], ["Отойти", _close]])

func _radio():
	var c = CH[chapter]
	_sound(180.0, 0.5, -10)
	_show("Рация: " + c[5], [[c[6], func(): _answer(1)], [c[7], func(): _answer(-1)]])

func _answer(v):
	trust += v
	if chapter == 3 and v < 0:
		seen_truth = 1
	chapter += 1
	_build()

func _surface():
	env.background_color = Color(0.35,0.3,0.3)
	env.volumetric_fog_density = 0.06
	_block(Vector3(0,-0.1,0), Vector3(60,0.2,60), Color(0.2,0.17,0.15))
	var sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.3,0.6,0)
	sun.shadow_enabled = true
	room.add_child(sun)
	for i in 30:
		var p = Vector3(randf_range(-20,20), 0, randf_range(-25,-5))
		_prop(["crate","barrel"][i % 2], p, randf() * TAU)
	_use(Vector3(-3,1,0), "Выйти к человеку", func(): _end("«Повторение»\nОн улыбается вашей улыбкой. Вы открываете глаза на станции. На экране: эксперимент повторился."), Color(1,0.3,0.2))
	_use(Vector3(0,1,-2), "Разбить рацию и вернуться", func(): _end("«Правда»\nБез вашего ответа копия не может войти. Вы спускаетесь вниз помнить всё: двенадцать имён и свою подпись."), Color(0.3,0.8,1))
	if seen_truth == 1 or trust < 0:
		_use(Vector3(3,1,0), "Передать своё имя в эфир всем", func(): _end("«Последний сигнал»\nВы отдаёте имя и память в открытый эфир. Отвечают двенадцать голосов. Станция была не тюрьмой, а их единственной записью."), Color(1,1,0.8))
	_show("Глава 8. Поверхность\n\nЧеловек с рацией ждёт. Решать вам.", [["Идти", _close]])

func _end(text):
	_show(text + "\n\nКонец.", [["Сыграть снова", func():
		chapter = 0
		trust = 0
		seen_truth = 0
		env.background_color = Color.BLACK
		env.volumetric_fog_density = 0.03
		_build()], ["Выйти", func(): get_tree().quit()]])

# Звук генерируется кодом: гул, писк, помехи
func _sound(freq, noise, db, loop = false):
	var rate = 22050
	var n = rate * 2 if loop else rate / 4
	var data = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s = sin(TAU * freq * i / rate) * 0.5 + randf_range(-noise, noise)
		data.encode_s16(i * 2, int(clamp(s, -1, 1) * 12000))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	var p = AudioStreamPlayer.new()
	p.stream = wav
	p.volume_db = db
	add_child(p)
	p.play()
	if not loop:
		p.finished.connect(p.queue_free)

func _target():
	var q = PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 2.5)
	q.exclude = [body.get_rid()]
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider.has_meta("action"):
		return hit.collider
	return null

func _unhandled_input(e):
	if panel.visible:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		body.rotate_y(-e.relative.x * 0.0025)
		cam.rotation.x = clamp(cam.rotation.x - e.relative.y * 0.0025, -1.4, 1.4)
	if e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif e.physical_keycode == KEY_E:
			var target = _target()
			if target:
				target.get_meta("action").call()
		elif e.physical_keycode == KEY_F:
			memory_on = not memory_on
			for m in memory_nodes:
				m.visible = memory_on
			_sound(90.0, 0.1, -12)

func _physics_process(delta):
	t += delta
	for l in lamps:
		l.light_energy = (0.3 if memory_on else 1.2) * (0.2 if randf() < 0.01 else 1.0)
	var v = Vector2.ZERO
	if not panel.visible:
		v.x = int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
		v.y = int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	var dir = body.basis * Vector3(v.x, 0, v.y).normalized()
	body.velocity = Vector3(dir.x * 3.0, body.velocity.y - 9.8 * delta, dir.z * 3.0)
	body.move_and_slide()
	var target = null if panel.visible else _target()
	hint.text = "E — " + target.get_meta("label") if target else ""
