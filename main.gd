extends Node3D
const ROOMS = ["Главный вход НПП", "Лестница А", "ЦМО", "ЦС — Цех сборки", "Офис технологов (F04)", "Бухгалтерия", "Кабинет БОСС.ИИгорь", "Главная ёлка"]
const COUNTS = [10,6,6,10,10,8]
const LINES = ["Кто согласовал новогодние каникулы?", "Мандарины в производственный план не входят!", "Первого января в восемь утра — совещание!", "Хорошее настроение? Не согласовано!", "Так-так... Кто-то решил обойти систему?"]
var room := 0
var player_name := ""
var started := false
var finished := false
var player: Node3D
var cleaner: Node3D
var boss: Node3D
var camera: Camera3D
var world: Node3D
var hud: Label
var speech: Label
var route: Label
var menu: VBoxContainer
var target := Vector3.ZERO
var balls: Array[Dictionary] = []
var collected: Dictionary = {}
var ammo: Array[int] = []
var shots: Array[Dictionary] = []
var score := 0
var hits := 0
var hp := 3
var boss_hp := 100
var elapsed := 0.0
var clock := 0.0
var cooldown := 0.0
var attack_clock := 0.0
var obstacles: Array[Rect2] = []
var waypoints: Array[Vector3] = []
var version_label: Label
var snowshots: Array[Dictionary] = []
var bots: Array[Node3D] = []
var stunned := 0.0
var throw_delay := 0.0
var nav_grid: AStarGrid2D
var door_entry := Vector3.ZERO
var door_exit := Vector3.ZERO
var door_leaves: Array[Dictionary] = []
var footprints: Array[Node3D] = []
var last_step := Vector3.ZERO
var foot_side := 1.0
var walk_phase := 0.0
var monitor_bars: Array[MeshInstance3D] = []
var monitor_money: Label3D
var boss_chair: Node3D
var workers: Array[Dictionary] = []
var mop: Node3D
var last_seen := Vector3.ZERO
var search_time := 0.0
var patrol_index := 0
var visible_to_cleaner := false
var effects: Array[MeshInstance3D] = []
var robot_joints: Array[Node3D] = []
var mouse_walk := false
var cleaner_active := false
var repath_timer := 0.0
func _ready():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("0c2340")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8d9ff")
	env.environment.ambient_light_energy = 0.95
	add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55,-35,0)
	light.shadow_enabled = true
	light.light_energy = 1.15
	add_child(light)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,9.2,22.0)
	camera.fov = 44.0
	camera.look_at(Vector3(0,2.5,-1.0))
	camera.current = true
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var fullscreen := Button.new()
	fullscreen.text = "На весь экран"
	fullscreen.position = Vector2(1060,12)
	fullscreen.visible = false
	canvas.add_child(fullscreen)
	fullscreen.pressed.connect(func():
		var mode := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	)
	version_label = Label.new()
	version_label.text = "Техническая версия 0.25"
	version_label.position = Vector2(1040,680)
	version_label.visible = false
	canvas.add_child(version_label)
	hud = Label.new()
	hud.position = Vector2(24,18)
	hud.add_theme_font_size_override("font_size",20)
	hud.visible = false
	canvas.add_child(hud)
	speech = Label.new()
	speech.position = Vector2(24,62)
	speech.add_theme_font_size_override("font_size",16)
	speech.visible = false
	canvas.add_child(speech)
	route = Label.new()
	route.position = Vector2(24,675)
	route.add_theme_font_size_override("font_size",15)
	route.visible = false
	canvas.add_child(route)
	# Approved second-screen artwork. The live input replaces only the sample text inside the illustrated plate.
	var title_bg := TextureRect.new()
	title_bg.texture = preload("res://registration_screen.png")
	title_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	title_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(title_bg)
	title_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title_overlay := Control.new()
	canvas.add_child(title_overlay)
	title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_overlay.mouse_filter = Control.MOUSE_FILTER_PASS

	var field := LineEdit.new()
	title_overlay.add_child(field)
	field.mouse_filter = Control.MOUSE_FILTER_STOP
	field.focus_mode = Control.FOCUS_ALL
	field.placeholder_text = "Введите имя и фамилию"
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size",25)
	field.add_theme_color_override("font_color",Color("24345d"))
	field.add_theme_color_override("font_placeholder_color",Color("737d9c"))
	field.add_theme_color_override("caret_color",Color("24345d"))
	field.add_theme_color_override("selection_color",Color("7c9edb"))
	field.clear_button_enabled = false
	var field_style := StyleBoxFlat.new()
	field_style.bg_color = Color("e6e7f7")
	field_style.set_corner_radius_all(15)
	field_style.set_content_margin_all(8.0)
	field.add_theme_stylebox_override("normal",field_style)
	field.add_theme_stylebox_override("focus",field_style)
	field.add_theme_stylebox_override("read_only",field_style)

	# Visible pressed feedback appears only while the real button is held down.
	var press_feedback := Panel.new()
	title_overlay.add_child(press_feedback)
	press_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	press_feedback.visible = false
	press_feedback.z_index = 19
	var press_style := StyleBoxFlat.new()
	press_style.bg_color = Color(0.04,0.015,0.04,0.30)
	press_style.border_color = Color("ffd19a")
	press_style.set_border_width_all(2)
	press_style.set_corner_radius_all(24)
	press_feedback.add_theme_stylebox_override("panel",press_style)

	var button := Button.new()
	title_overlay.add_child(button)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.focus_mode = Control.FOCUS_ALL
	button.flat = true
	button.tooltip_text = "Начать игру"
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover",StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed",StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())

	var start_game := func():
		if started: return
		if field.text.strip_edges().is_empty():
			field.placeholder_text = "Сначала введите имя и фамилию"
			field.grab_focus()
			return
		player_name = field.text.strip_edges()
		started = true
		press_feedback.visible = false
		fullscreen.visible = true
		version_label.visible = true
		hud.visible = true
		route.visible = true
		title_bg.hide()
		title_overlay.hide()
		load_room(0)
		speech.text = "Внимание, сотрудники ИнтерПоляриса! Новый год отменяется!"
	button.pressed.connect(start_game)
	button.button_down.connect(func(): press_feedback.visible = true)
	button.button_up.connect(func(): press_feedback.visible = false)
	field.text_submitted.connect(func(_value): start_game.call())
	_layout_title_controls(field,button,press_feedback)
	get_viewport().size_changed.connect(func(): _layout_title_controls(field,button,press_feedback))
	field.grab_focus()
func _layout_title_controls(field: LineEdit, button: Button, press_feedback: Panel):
	var view_size := get_viewport().get_visible_rect().size
	# Centered, slightly lowered text area; opaque fill removes the baked sample and any icon/caret remnants.
	field.position = Vector2(view_size.x*0.322,view_size.y*0.632)
	field.size = Vector2(view_size.x*0.356,view_size.y*0.082)
	field.z_index = 20
	# Hitbox matches the visible red "START GAME" artwork.
	button.position = Vector2(view_size.x*0.294,view_size.y*0.754)
	button.size = Vector2(view_size.x*0.412,view_size.y*0.176)
	button.z_index = 21
	press_feedback.position = Vector2(view_size.x*0.315,view_size.y*0.778)
	press_feedback.size = Vector2(view_size.x*0.370,view_size.y*0.128)
func box_mesh(pos: Vector3, size: Vector3, color: Color, parent: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m
func sphere(pos: Vector3, radius: float, color: Color, parent: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius*2
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m
func sign3d(value: String, pos: Vector3, parent: Node3D):
	var l := Label3D.new()
	l.text = value
	l.font_size = 60
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	l.position = pos
func proxy(pos: Vector3, label: String) -> Node3D:
	if room==0 and not label.begins_with("БОСС"):
		return add_block_mascot(pos,label,Color("b92531"))
	var n := Node3D.new()
	world.add_child(n)
	n.position = pos
	if label.begins_with("БОСС"):
		box_mesh(Vector3(0,0.65,0),Vector3(0.75,1.3,0.75),Color("929aa5"),n)
		sphere(Vector3(0,1.55,0),0.38,Color("b4bbc4"),n)
		sign3d(label,Vector3(0,2.25,0),n)
	else:
		var mascot := Sprite3D.new()
		mascot.texture = preload("res://interpolyaris_mascot.webp")
		mascot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mascot.pixel_size = 0.022 if label.begins_with("Интерполярик") else 0.018
		mascot.position = Vector3(0,0.78,0)
		n.add_child(mascot)
	return n
func add_block_mascot(pos: Vector3, label: String, uniform: Color) -> Node3D:
	# Temporary square-head / rectangular-body placeholder only; no invented mascot artwork.
	var n := Node3D.new()
	world.add_child(n)
	n.position = pos
	var dark := Color("27394c")
	box_mesh(Vector3(0,0.92,0),Vector3(0.68,0.82,0.42),uniform,n)
	box_mesh(Vector3(0,1.62,0),Vector3(0.62,0.62,0.58),Color("b9c3cc"),n)
	for x in [-0.48,0.48]: box_mesh(Vector3(x,0.98,0),Vector3(0.20,0.72,0.24),uniform,n)
	for x in [-0.20,0.20]: box_mesh(Vector3(x,0.28,0),Vector3(0.22,0.52,0.25),dark,n)
	return n
func load_room(index: int):
	var previous := room
	room = index
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = Node3D.new()
	add_child(world)
	balls.clear()
	shots.clear()
	snowshots.clear()
	bots.clear()
	workers.clear()
	effects.clear()
	robot_joints.clear()
	search_time=0.0
	patrol_index=0
	visible_to_cleaner=false
	cleaner_active=false
	monitor_bars.clear()
	monitor_money=null
	door_leaves.clear()
	footprints.clear()
	stunned=0
	obstacles.clear()
	waypoints.clear()
	box_mesh(Vector3(0,-0.15,0),Vector3(34,0.3,32) if room==0 else Vector3(22,0.3,16),Color("d9e2ec") if room==0 else Color("777e89"),world)
	if room==0:
		pass
	elif room>=7:
		box_mesh(Vector3(0,2,-8),Vector3(22,4,0.3),Color("444c59"),world)
	else:
		box_mesh(Vector3(0,2,-8),Vector3(15,4,0.3),Color("444c59"),world)
		box_mesh(Vector3(-10.5,2,-8),Vector3(1,4,0.3),Color("444c59"),world)
		box_mesh(Vector3(10.5,2,-8),Vector3(1,4,0.3),Color("444c59"),world)
	if room!=0: sign3d(ROOMS[room],Vector3(0,3.5,-7.7),world)
	player = proxy(Vector3(0,0,5.2),"Интерполярик")
	target = player.position
	if room < 6:
		if room == 0:
			build_entrance()
		elif room==1:
			build_staircase()
		elif room==2:
			build_machine_shop()
		elif room==3:
			build_assembly()
		elif room==4 or room==5:
			build_offices()
		if room>=1:
			var cleaner_start := Vector3(8.8,0,5.2) if room==1 else (Vector3(-9.5,0,-6.0) if room==2 and previous==1 else Vector3(9,0,6))
			cleaner = proxy(cleaner_start,"Уборщица [прокси]")
			add_mop()
			cleaner_active = room>=2
		if room>=2:
			add_wall_monitor(Vector3(0,2.8,-7.45))
			add_room_trim()
		for i in range(COUNTS[room]):
			var id := str(room)+":"+str(i)
			if collected.has(id): continue
			var kind := 1
			if i==0 and room in [2,5]: kind=5
			elif i==1: kind=3
			var p := Vector3(-8+float(i%5)*4,0.45,-2+floorf(float(i)/5.0)*3)
			if room==0:
				var entry_spots := [Vector3(-8,0.45,4),Vector3(-5,0.45,6),Vector3(-2,0.45,4),Vector3(2,0.45,6),Vector3(5,0.45,4),Vector3(8,0.45,6),Vector3(-7,0.45,8),Vector3(-2.5,0.45,9),Vector3(2.5,0.45,9),Vector3(7,0.45,8)]
				p=entry_spots[i]
			elif room==1:
				var lobby_spots := [Vector3(-7,0.45,2),Vector3(-3,0.45,-4),Vector3(5,0.45,-4),Vector3(7,0.45,2),Vector3(-8,0.45,-6),Vector3(1,0.45,4)]
				p=lobby_spots[i]
			elif room==2:
				var spots := [Vector3(-8,0.45,-2),Vector3(-3.5,0.45,-2),Vector3(1,0.45,-2),Vector3(5.5,0.45,-2),Vector3(8.5,0.45,-2),Vector3(-8,0.45,3),Vector3(-3.5,0.45,3),Vector3(1,0.45,3),Vector3(5.5,0.45,3),Vector3(8.5,0.45,3)]
				p=spots[i]
			p=reachable_pickup(p,i)
			if room==0:
				p.y=entrance_ground_height(p)+0.42
			var color := Color("b7eaff") if kind==1 else (Color("55c9ff") if kind==3 else Color("ffd45e"))
			var marker := MeshInstance3D.new()
			var ring := TorusMesh.new()
			ring.inner_radius=0.34
			ring.outer_radius=0.43
			marker.mesh=ring
			var marker_mat := StandardMaterial3D.new()
			marker_mat.albedo_color=Color("4aa9d8")
			marker_mat.emission_enabled=true
			marker_mat.emission=Color("287da9")
			marker.material_override=marker_mat
			world.add_child(marker)
			marker.position=Vector3(p.x,0.055,p.z)
			var m := sphere(p,0.32,color,world)
			balls.append({"id":id,"kind":kind,"node":m,"marker":marker})
		if room==0:
			door_exit=Vector3(0,entrance_ground_height(Vector3(0,0,-6.8)),-6.8)
			if previous==1:
				player.position=Vector3(0,entrance_ground_height(Vector3(0,0,-5.0)),-5.0)
				target=player.position
			# The entrance facade already carries its own company signage; no floating room label here.
		elif room==1:
			door_entry=Vector3(0,0,6.8)
			door_exit=Vector3(8.7,0,-6.8)
			make_door(door_entry,ROOMS[0])
			make_door(door_exit,ROOMS[2])
			player.position=Vector3(0,0,5.0) if previous<room else Vector3(8.7,0,-4.8)
			target=player.position
		else:
			door_exit=Vector3(8.7,0,-6.8)
			door_entry=Vector3(-8.7,0,-6.8)
			make_door(door_exit,ROOMS[room+1])
			make_door(door_entry,ROOMS[room-1])
			player.position=Vector3(-8.7,0,-4.8) if previous<room else Vector3(8.7,0,-4.8)
			target=player.position
		if is_instance_valid(cleaner) and cleaner_active:
			bots.append(cleaner)
	elif room==6:
		build_boss_office()
		player.position=Vector3(0,0,6)
		target=player.position
		speech.text="Ну что, добрались до меня? Последнее испытание начинается!"
	else:
		build_entrance()
		add_large_tree(Vector3(0,0,-1.0),true)
		player.position=Vector3(0,0,3)
		target=player.position
		speech.text="С Новым годом, ИнтерПолярис!"
	last_step=player.position
	build_navigation()
	update_hud()
func update_hud():
	if room < 2:
		hud.text="Игрок: %s   •   %s" % [player_name,ROOMS[room]]
		hud.add_theme_font_size_override("font_size",22)
		speech.visible=false
		route.visible=true
		route.text="ЛКМ — идти   •   ПКМ — снежок"
	else:
		hud.text="Игрок: %s | %s | Снежки: %d / 50 | Жизни: %d | Очки: %d\nБОСС.ИИгорь: %d%% | Точные попадания: %d" % [player_name,ROOMS[room],collected.size(),hp,score,boss_hp,hits]
		hud.add_theme_font_size_override("font_size",18)
		speech.visible=true
		route.visible=true
		route.text="Локация %d / 8: %s | ЛКМ — идти, ПКМ — снежок" % [room+1,ROOMS[room]]

func _unhandled_input(event):
	if not started or finished: return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			mouse_walk=event.pressed
			repath_timer=0.0
			if not mouse_walk: waypoints.clear()
		elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			if ammo.is_empty():
				speech.text="Нет снежков — соберите их."
				return
			if throw_delay>0: return
			throw_delay=0.25
			launch_snowball(camera.project_ray_origin(event.position),camera.project_ray_normal(event.position))

func follow_cursor():
	var cursor := get_viewport().get_mouse_position()
	var p = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(cursor),camera.project_ray_normal(cursor))
	if p==null: return
	var min_x := -15.5 if room==0 else -10.0
	var max_x := 15.5 if room==0 else 10.0
	var min_z := -14.0 if room==0 else -7.0
	var max_z := 14.0 if room==0 else 7.0
	target=Vector3(clampf(p.x,min_x,max_x),0,clampf(p.z,min_z,max_z))
	if room<7:
		if camera.unproject_position(door_exit+Vector3(0,1.4,0)).distance_to(cursor)<45: target=door_exit
		elif room>0 and camera.unproject_position(door_entry+Vector3(0,1.4,0)).distance_to(cursor)<45: target=door_entry
	if not clear_point(target):
		waypoints.clear()
		return
	waypoints=make_path(player.position,target)

func _process(dt):
	if not started or finished: return
	elapsed+=dt
	clock+=dt
	throw_delay=maxf(0,throw_delay-dt)
	stunned=maxf(0,stunned-dt)
	cooldown=maxf(0,cooldown-dt)
	if mouse_walk and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		mouse_walk=false
		waypoints.clear()
	if mouse_walk:
		repath_timer-=dt
		if repath_timer<=0.0:
			repath_timer=0.10
			follow_cursor()
	var previous_position := player.position
	var direction := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if direction.length()>0:
		waypoints.clear()
		player.position=slide_step(player.position,direction.normalized()*5*dt)
		target=player.position
	elif not waypoints.is_empty():
		var next: Vector3 = waypoints[0]
		player.position=slide_step(player.position,Vector3(player.position.x,0,player.position.z).move_toward(Vector3(next.x,0,next.z),5*dt)-Vector3(player.position.x,0,player.position.z))
		if Vector2(player.position.x-next.x,player.position.z-next.z).length()<0.12: waypoints.pop_front()
	player.position.x=clampf(player.position.x,-15.5 if room==0 else -10.0,15.5 if room==0 else 10.0)
	player.position.z=clampf(player.position.z,-14.0 if room==0 else -7.0,14.0 if room==0 else 7.0)
	animate_motion(previous_position,dt)
	var camera_focus := Vector3(player.position.x*0.10,player.position.y+1.25,player.position.z*0.08)
	var camera_offset := Vector3(0,6.9,28.5) if room==0 else Vector3(0,8.5,15.0)
	camera.position=camera.position.lerp(camera_focus+camera_offset,minf(dt*3.0,1.0))
	camera.look_at(camera_focus+Vector3(0,3.0,-1.8) if room==0 else camera_focus+Vector3(0,0.35,0))
	update_snowballs(dt)
	if finished: return
	if room<7:
		for i in range(balls.size()-1,-1,-1):
			var b: Dictionary=balls[i]
			var pickup_distance := Vector2(player.position.x-b.node.position.x,player.position.z-b.node.position.z).length()
			if pickup_distance<1.0:
				collected[b.id]=true
				ammo.append(b.kind)
				score+=b.kind*20
				b.node.queue_free()
				if b.has("marker") and is_instance_valid(b.marker): b.marker.queue_free()
				balls.remove_at(i)
				update_hud()
		if is_instance_valid(cleaner) and cleaner_active:
			update_cleaner(dt)
		update_workers(dt)
		for i in range(robot_joints.size()):
			robot_joints[i].rotation.z=sin(elapsed*1.1+float(i))*0.28
		for spark in effects:
			spark.visible=sin(elapsed*19.0+spark.position.x*5.0)>0.0
		if cleaner_active and is_instance_valid(cleaner) and cleaner.position.distance_to(player.position)<1.02 and cooldown==0 and stunned<=0 and visible_to_cleaner:
			hp-=1
			cooldown=5
			cleaner.position=Vector3(9,0,6)
			speech.text="Уборщица: Кто здесь наследил?!"
			update_hud()
			if hp<=0:
				finish_game(false)
				return
		if clock>8:
			speech.text="БОСС.ИИгорь: "+LINES[randi()%LINES.size()]
			clock=0
		if player.position.distance_to(door_exit)<0.45:
			if room==2 and room_collected(2)<7:
				speech.text="ЦМО: соберите не менее 7 из 10 снежков, чтобы пройти дальше."
			elif room==5 and ammo.is_empty():
				speech.text="Сначала соберите снежки!"
			else: load_room(room+1)
		elif room>0 and player.position.distance_to(door_entry)<0.45: load_room(room-1)
	elif room==6:
		boss.position.x=sin(elapsed*1.7)*0.85
		boss.position.y=-0.12-0.18*maxf(0.0,sin(elapsed*2.1))
		boss_chair.position.x=boss.position.x
		update_monitors()
		attack_clock+=dt
		if attack_clock>2.5:
			attack_clock=0
			var m:=box_mesh(boss.position+Vector3(0,2.1,0),Vector3(0.12,0.12,0.7),Color.GOLD,world)
			shots.append({"node":m,"dir":(player.position+Vector3(0,1,0)-m.position).normalized()})
		for i in range(shots.size()-1,-1,-1):
			var s: Dictionary=shots[i]
			s.node.position+=s.dir*7*dt
			if s.node.position.distance_to(player.position+Vector3(0,1,0))<0.6 and cooldown==0:
				hp-=1
				cooldown=2
				s.node.queue_free()
				shots.remove_at(i)
				update_hud()
				if hp<=0:
					finish_game(false)
					return
			elif s.node.position.length()>25:
				s.node.queue_free()
				shots.remove_at(i)
func finish_game(won: bool):
	if won: load_room(7)
	else: speech.text="Испытание не пройдено. Обновите страницу для новой попытки."
	finished=true

func add_obstacle(pos: Vector3, size: Vector3, title: String):
	box_mesh(pos+Vector3(0,size.y/2,0),size,Color("586775"),world)
	obstacles.append(Rect2(Vector2(pos.x-size.x/2,pos.z-size.z/2),Vector2(size.x,size.z)).grow(0.48))
	sign3d(title,pos+Vector3(0,size.y+0.35,0),world)
func clear_point(p: Vector3) -> bool:
	for rect in obstacles:
		if rect.has_point(Vector2(p.x,p.z)): return false
	return true
func slide_step(p: Vector3, delta: Vector3, mover: Node3D=null) -> Vector3:
	var limit_x := 15.5 if room==0 else 10.0
	var min_z := -14.0 if room==0 else -7.0
	var max_z := 14.0 if room==0 else 7.0
	var candidate_x := Vector3(clampf(p.x+delta.x,-limit_x,limit_x),0,p.z)
	if clear_point(candidate_x) and clear_character(candidate_x,mover):
		p=candidate_x
		p.y=entrance_ground_height(p)
	var candidate_z := Vector3(p.x,0,clampf(p.z+delta.z,min_z,max_z))
	if clear_point(candidate_z) and clear_character(candidate_z,mover):
		p=candidate_z
		p.y=entrance_ground_height(p)
	return p
func entrance_ground_height(p: Vector3) -> float:
	if room != 0: return 0.0
	# Main entrance staircase: 11 broad, low risers, aligned with the visible treads.
	if absf(p.x) <= 5.75 and p.z <= 3.08 and p.z >= -4.84:
		var step_index := clampi(ceili((3.08-p.z)/0.72)-1,0,10)
		return 0.12*float(step_index+1)
	# Level landing directly in front of the double entrance doors.
	if absf(p.x) <= 5.75 and p.z < -4.84 and p.z >= -7.85:
		return 1.32
	# Five broad side steps connect the forecourt to the integrated left terrace.
	if p.x >= -9.95 and p.x <= -7.35 and p.z <= 0.74 and p.z >= -2.72:
		var side_step := clampi(floori((0.74-p.z)/0.58),0,5)
		return 1.04*float(side_step+1)/6.0
	# Terrace deck is flush with the top step and physically joined to the left facade.
	if p.x >= -13.65 and p.x <= -7.05 and p.z >= -8.35 and p.z <= -2.72:
		return 1.04
	return 0.0

func build_navigation():
	var grid := AStarGrid2D.new()
	grid.region=Rect2i(-32,-28,65,57)
	grid.cell_size=Vector2(0.5,0.5)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for rect in obstacles:
		for x in range(-32,33):
			for y in range(-28,29):
				if rect.has_point(Vector2(x,y)*0.5): grid.set_point_solid(Vector2i(x,y))
	nav_grid=grid
func make_path(start: Vector3, dest: Vector3) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if not clear_point(dest) or nav_grid==null: return result
	var grid := nav_grid
	var a := Vector2i(roundi(start.x*2),roundi(start.z*2))
	var b := Vector2i(roundi(dest.x*2),roundi(dest.z*2))
	if grid.is_point_solid(b): return result
	var was_solid := grid.is_point_solid(a)
	grid.set_point_solid(a,false)
	var points := grid.get_point_path(a,b)
	grid.set_point_solid(a,was_solid)
	for i in range(1,points.size()):
		result.append(Vector3(points[i].x,0,points[i].y))
	if not points.is_empty(): result.append(dest)
	return result

func add_planter(p: Vector3):
	obstacles.append(Rect2(Vector2(p.x-0.8,p.z-0.8),Vector2(1.6,1.6)).grow(0.48))
	box_mesh(p+Vector3(0,0.45,0),Vector3(1.5,0.9,1.5),Color("d4d8df"),world)
	for i in range(3):
		var m := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius=0.05
		cone.bottom_radius=0.85-i*0.18
		cone.height=1.1
		m.mesh=cone
		var mat := StandardMaterial3D.new()
		mat.albedo_color=Color("225746")
		m.material_override=mat
		world.add_child(m)
		m.position=p+Vector3(0,1.2+i*0.55,0)
		sphere(p+Vector3(0.3-i*0.12,1.4+i*0.5,0.4),0.17,Color.WHITE,world)
func add_bench(p: Vector3):
	obstacles.append(Rect2(Vector2(p.x-1.25,p.z-0.6),Vector2(2.5,1.2)).grow(0.48))
	for x in [-0.95,0.95]:
		box_mesh(p+Vector3(x,0.28,0),Vector3(0.16,0.56,0.9),Color("343c48"),world)
	for z in [-0.32,0.0,0.32]:
		box_mesh(p+Vector3(0,0.62,z),Vector3(2.5,0.13,0.25),Color("80503a"),world)
	box_mesh(p+Vector3(0,1.03,-0.45),Vector3(2.5,0.42,0.12),Color("80503a"),world)
func build_entrance():
	# Main entrance recreated from the user's real photographs.
	# Snow-covered forecourt remains at ground level.
	box_mesh(Vector3(0,0.015,0),Vector3(34,0.05,32),Color("a9bddb"),world)
	# Blue facade: one small window left of the doors, no side window bands.
	box_mesh(Vector3(-3.0,5.0,-8.6),Vector3(22,7.6,0.7),Color("183e79"),world)
	box_mesh(Vector3(-3.0,1.34,-8.22),Vector3(22,0.10,0.12),Color("aebdca"),world)
	# Tiled blue facade and warm architectural accents.
	for ix in range(22):
		for iy in range(7):
			var tile_color := Color("244b86").lerp(Color("38649b"),float((ix*7+iy*3)%5)/8.0)
			box_mesh(Vector3(-13.5+float(ix),2.0+float(iy),-8.20),Vector3(0.975,0.975,0.035),tile_color,world)
	box_mesh(Vector3(-3.0,8.86,-8.25),Vector3(22.2,0.23,0.85),Color("c6d9ed"),world)
	# Slight sloping shoulders define the real upper building silhouette.
	var left_roof_shoulder := box_mesh(Vector3(-13.8,8.35,-8.25),Vector3(1.0,0.75,0.82),Color("244b86"),world)
	left_roof_shoulder.rotation.z=-0.42
	var right_roof_shoulder := box_mesh(Vector3(7.8,8.35,-8.25),Vector3(1.0,0.75,0.82),Color("244b86"),world)
	right_roof_shoulder.rotation.z=0.42
	# Single small window visible to the left of the entrance in the source photo.
	box_mesh(Vector3(-4.45,3.05,-8.15),Vector3(1.95,1.45,0.16),Color("536f88"),world)
	box_mesh(Vector3(-4.45,3.05,-8.04),Vector3(1.72,1.22,0.05),Color("e2bc84"),world)
	box_mesh(Vector3(-4.45,3.05,-7.99),Vector3(0.07,1.22,0.04),Color("e2e8ee"),world)
	box_mesh(Vector3(-4.45,3.05,-7.99),Vector3(1.72,0.07,0.04),Color("e2e8ee"),world)
	# Single continuous entrance door and roof-mounted company sign.
	box_mesh(Vector3(0,2.78,-8.02),Vector3(3.65,2.92,0.22),Color("17283d"),world)
	var glass := box_mesh(Vector3(0,2.78,-7.87),Vector3(3.38,2.65,0.09),Color("705b4d"),world)
	var gm := glass.material_override as StandardMaterial3D
	gm.metallic=0.25
	gm.roughness=0.18
	box_mesh(Vector3(1.34,2.55,-7.77),Vector3(0.08,0.62,0.12),Color("e4c9a1"),world)
	for xx in [-1.25,1.25]:
		box_mesh(Vector3(xx,3.56,-7.80),Vector3(0.12,0.95,0.025),Color("b49a7d"),world)
	var emblem := Sprite3D.new()
	emblem.texture = preload("res://interpolyaris_official_logo.jpg")
	emblem.pixel_size = 0.016
	emblem.position = Vector3(-8.0,9.72,-7.91)
	world.add_child(emblem)
	var roof_name := front_sign("ИНТЕРПОЛЯРИС",Vector3(-1.0,9.70,-7.88),135,Color("ff4266"))
	roof_name.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	roof_name.no_depth_test=false
	roof_name.shaded=false
	# Red illuminated roof perimeter and curtain of golden holiday lights.
	entry_glow_box(Vector3(-3.0,8.78,-8.03),Vector3(22.0,0.075,0.07),Color("ff3658"))
	for xx in [-13.95,7.95]:
		entry_glow_box(Vector3(xx,6.0,-8.03),Vector3(0.075,5.55,0.07),Color("ff3658"))
	for ix in range(52):
		for iy in range(5):
			var xx := -13.6+float(ix)*0.415
			var yy := 8.55-float(iy)*0.34
			entry_glow_box(Vector3(xx,yy,-8.12),Vector3(0.045,0.075,0.045),Color("ffc676") if (ix+iy)%3!=0 else Color("fff0bb"))
	# Address plate at the left side of the entrance.
	box_mesh(Vector3(-10.9,4.15,-7.95),Vector3(3.2,0.72,0.14),Color("b52c39"),world)
	front_sign("ПЕРВОМАЙСКАЯ 2",Vector3(-10.9,4.15,-7.82),20,Color("ffffff"))
	# Separate arched entrance canopy projecting forward from the building; no lettering on its fascia.
	for i in range(33):
		var x := -7.5+float(i)*(15.0/32.0)
		var arch_y := 5.15+1.02*(1.0-pow(abs(x)/7.5,2.0))
		var slope := atan(-2.04*x/56.25)
		var underside := box_mesh(Vector3(x,arch_y,-3.15),Vector3(0.50,0.20,7.05),Color("26303b"),world)
		underside.rotation.z=slope
		var snow_cap := box_mesh(Vector3(x,arch_y+0.14,-3.15),Vector3(0.51,0.15,7.10),Color("c5d9ef"),world)
		snow_cap.rotation.z=slope
		# Curved deep-blue front fascia segments follow the roof arch instead of a flat billboard.
		var fascia := box_mesh(Vector3(x,arch_y-0.42,0.42),Vector3(0.51,0.78,0.26),Color("173c76"),world)
		fascia.rotation.z=slope
		var red_edge := box_mesh(Vector3(x,arch_y-0.84,0.46),Vector3(0.51,0.12,0.30),Color("ac5139"),world)
		red_edge.rotation.z=slope
		# Red structural ribs visible beneath the canopy.
		for z in [-6.1,-4.2,-2.3,-0.4]:
			var rib := box_mesh(Vector3(x,arch_y-0.20,z),Vector3(0.10,0.13,0.15),Color("a53a43"),world)
			rib.rotation.z=slope
	# Canopy columns and warm underside lighting.
	for x in [-7.35,7.35]:
		box_mesh(Vector3(x,2.60,-0.05),Vector3(0.25,5.2,0.25),Color("9aa9b9"),world)
		box_mesh(Vector3(x,5.18,-0.05),Vector3(0.42,0.16,0.42),Color("d5e0eb"),world)
		furniture_block(Vector3(x,0,-0.05),Vector3(0.25,5.2,0.25))
	# Curved side braces under the awning, as in the real entrance.
	for side in [-1.0,1.0]:
		for k in range(7):
			var z := -5.8+float(k)*0.82
			var y := 2.85+1.75*sin(float(k)/6.0*PI)
			var brace := box_mesh(Vector3(side*(7.18-0.30*sin(float(k)/6.0*PI)),y,z),Vector3(0.13,0.13,0.88),Color("6d8496"),world)
			brace.rotation.x=-0.10
	for x in [-5.0,-2.5,0.0,2.5,5.0]:
		var lamp := box_mesh(Vector3(x,4.95,0.35),Vector3(1.05,0.12,0.38),Color("ffe0a2"),world)
		var lm := lamp.material_override as StandardMaterial3D
		lm.emission_enabled=true
		lm.emission=Color("ffe0a2")
		var light := OmniLight3D.new()
		world.add_child(light)
		light.position=Vector3(x,5.15,0.45)
		light.light_color=Color("ffd6a2")
		light.light_energy=0.9
		light.omni_range=7.0
	# Continuous warm red roof ribs and luminous snowflake decorations.
	for z in [-6.0,-4.2,-2.4,-0.6]:
		for i in range(32):
			var xx := -7.5+(float(i)+0.5)*15.0/32.0
			var yy := 4.93+1.02*(1.0-pow(absf(xx)/7.5,2.0))
			var rib2 := box_mesh(Vector3(xx,yy,z),Vector3(0.51,0.09,0.10),Color("b66a43"),world)
			rib2.rotation.z=atan(-2.04*xx/56.25)
	for x in [-4.7,0.0,4.7]:
		entry_snowflake(Vector3(x,4.35,-0.35))
	# Main staircase: the player follows the actual risers and gains height step by step.
	for i in range(11):
		var z := 2.7-float(i)*0.72
		var top := 0.12*float(i+1)
		box_mesh(Vector3(0,top-0.12,z),Vector3(11.4,0.24,0.76),Color("b9c4cf"),world)
		box_mesh(Vector3(0,top-0.025,z+0.34),Vector3(11.4,0.045,0.07),Color("dce6f6"),world)
		box_mesh(Vector3(0,top+0.006,z),Vector3(2.15,0.025,0.66),Color("37465c"),world)
	# Upper landing flush with the entrance threshold.
	box_mesh(Vector3(0,1.20,-6.25),Vector3(11.4,0.24,2.9),Color("b9c4cf"),world)
	# Metal handrails on both sides of the main staircase.
	for x in [-5.9,5.9]:
		for i in range(11):
			var z := 2.55-float(i)*0.72
			var top := 0.12*float(i+1)
			box_mesh(Vector3(x,top+0.46,z),Vector3(0.10,0.92,0.10),Color("718393"),world)
		var rail := box_mesh(Vector3(x,1.48,-1.0),Vector3(0.10,0.10,8.1),Color("718393"),world)
		rail.rotation.x=0.16
	# Left smoking/rest terrace: an attached wing of the building, not a freestanding podium.
	# Solid blue foundation reaches the facade; the deck is level with the top of its access steps.
	box_mesh(Vector3(-10.35,0.46,-5.55),Vector3(6.6,0.92,5.55),Color("164e83"),world)
	box_mesh(Vector3(-10.35,0.98,-5.55),Vector3(6.6,0.12,5.55),Color("cbd4dd"),world)
	# Warm glazed wall panels behind the terrace tie it into the main building.
	for x in [-12.25,-10.35,-8.45]:
		box_mesh(Vector3(x,3.05,-8.18),Vector3(1.62,2.15,0.14),Color("526d83"),world)
		box_mesh(Vector3(x,3.05,-8.08),Vector3(1.42,1.92,0.05),Color("d5b98d"),world)
		box_mesh(Vector3(x,3.05,-8.035),Vector3(1.30,1.78,0.035),Color("f3c987"),world)
		box_mesh(Vector3(x,3.05,-8.00),Vector3(0.06,1.78,0.03),Color("e7edf2"),world)
		box_mesh(Vector3(x,3.05,-8.00),Vector3(1.30,0.06,0.03),Color("e7edf2"),world)
	# Blue front fascia and side return are visible supports, not an isolated floating slab.
	box_mesh(Vector3(-10.35,0.46,-2.80),Vector3(6.6,0.92,0.18),Color("104b82"),world)
	box_mesh(Vector3(-13.55,0.46,-5.55),Vector3(0.18,0.92,5.55),Color("104b82"),world)
	# The left overhang is the upper floor of the building, not a separate canopy.
	box_mesh(Vector3(-10.35,6.72,-5.55),Vector3(6.85,3.98,5.65),Color("244b86"),world)
	for ix in range(7):
		for iy in range(5):
			box_mesh(Vector3(-13.25+float(ix)*0.96,5.0+float(iy)*0.76,-2.70),Vector3(0.94,0.74,0.06),Color("31578d"),world)
	box_mesh(Vector3(-10.35,8.78,-5.55),Vector3(6.95,0.16,5.75),Color("c6d9ed"),world)
	box_mesh(Vector3(-10.35,4.68,-5.55),Vector3(6.85,0.16,5.65),Color("173c76"),world)
	for x in [-12.7,-10.3,-8.0]:
		entry_glow_box(Vector3(x,4.54,-3.15),Vector3(0.70,0.08,0.45),Color("ffb55b"))
	# Dedicated broad stairs in front of the terrace with an open entrance.
	for k in range(6):
		var top := 1.04*float(k+1)/6.0
		var z := 0.45-float(k)*0.58
		box_mesh(Vector3(-8.65,top/2.0,z),Vector3(3.0,top,0.62),Color("899bb2"),world)
		box_mesh(Vector3(-8.65,top-0.018,z+0.28),Vector3(3.0,0.045,0.07),Color("dce7f3"),world)
		box_mesh(Vector3(-8.65,top-0.045,z-0.26),Vector3(3.0,0.06,0.06),Color("4b5c72"),world)
	box_mesh(Vector3(-8.65,1.04,-2.72),Vector3(3.0,0.16,0.70),Color("899bb2"),world)
	# Railing follows the terrace front and left edges, leaving the stair entrance completely open.
	for x in [-13.15,-11.5,-10.1]:
		box_mesh(Vector3(x,1.72,-2.82),Vector3(0.08,1.38,0.08),Color("8798a6"),world)
	for z in [-7.8,-6.1,-4.4,-2.95]:
		box_mesh(Vector3(-13.50,1.72,z),Vector3(0.08,1.38,0.08),Color("8798a6"),world)
	box_mesh(Vector3(-13.50,2.40,-5.4),Vector3(0.08,0.08,4.9),Color("8798a6"),world)
	box_mesh(Vector3(-11.8,2.40,-2.82),Vector3(3.4,0.08,0.08),Color("8798a6"),world)
	obstacles.append(Rect2(Vector2(-13.7,-3.0),Vector2(3.55,0.35)))
	# Gold numerals attached directly to the parapet face.
	front_sign("2027",Vector3(-10.35,0.52,-2.64),116,Color("ffd48c"))
	# Three flagpoles above the left wing; reuse the approved official emblem.
	for i in range(3):
		var fx := -12.8+float(i)*1.85
		box_mesh(Vector3(fx,7.0,-7.72),Vector3(0.07,5.0,0.07),Color("b7c8db"),world)
		sphere(Vector3(fx,9.52,-7.72),0.11,Color("e6c894"),world)
		if i==1:
			for band in range(3):
				var fc: Color = [Color("f4f4f4"),Color("2353b8"),Color("c83242")][band]
				box_mesh(Vector3(fx+0.68,8.9-float(band)*0.40,-7.70),Vector3(1.32,0.40,0.06),fc,world)
		else:
			box_mesh(Vector3(fx+0.68,8.5,-7.70),Vector3(1.32,1.20,0.06),Color("e4e6ed") if i==0 else Color("bb263b"),world)
			if i==0:
				var flag_logo := Sprite3D.new()
				flag_logo.texture=preload("res://interpolyaris_official_logo.jpg")
				flag_logo.pixel_size=0.005
				flag_logo.position=Vector3(fx+0.68,8.5,-7.64)
				world.add_child(flag_logo)
			else:
				front_sign("⚛",Vector3(fx+0.68,8.5,-7.64),72,Color.WHITE)
	# Temporary square-head / rectangular-body placeholders remain placeholders until mascot animation is approved.
	add_bench(Vector3(-11.65,1.02,-6.65))
	add_bench(Vector3(-8.95,1.02,-6.65))
	var phone_user := add_block_mascot(Vector3(-12.0,1.02,-4.75),"Телефон",Color("b92531"))
	box_mesh(phone_user.position+Vector3(0.48,1.30,0.08),Vector3(0.18,0.30,0.06),Color("202b3c"),world)
	var talk_user := add_block_mascot(Vector3(-9.85,1.02,-4.65),"Разговор",Color("a92b36"))
	box_mesh(talk_user.position+Vector3(0.45,1.45,0),Vector3(0.12,0.22,0.10),Color("d6dbe0"),world)
	var smoke_user := add_block_mascot(Vector3(-8.0,1.02,-6.0),"Пауза",Color("bd303a"))
	box_mesh(smoke_user.position+Vector3(0.45,1.2,0.1),Vector3(0.26,0.035,0.035),Color("f0eee7"),world)
	# Large illuminated spruce on the RIGHT of the canopy.
	entry_fir(Vector3(12.15,0,-2.15))
	# Red bins at the foot of the stairs.
	for x in [-6.7,6.7]:
		box_mesh(Vector3(x,0.52,2.0),Vector3(0.68,1.04,0.68),Color("b72d38"),world)
		box_mesh(Vector3(x,1.05,2.0),Vector3(0.79,0.12,0.79),Color("8c2635"),world)
		for k in range(8):
			var ang := float(k)*TAU/8.0
			box_mesh(Vector3(x+cos(ang)*0.35,0.52,2.0+sin(ang)*0.35),Vector3(0.055,0.92,0.055),Color("d45b59"),world)
		furniture_block(Vector3(x,0,2.0),Vector3(0.68,1.04,0.68))
	# Six cars in two parking rows, with space to move behind each vehicle.
	for side in [-1.0,1.0]:
		for k in range(3):
			var car_p := Vector3(float(side)*12.25,0,4.3+float(k)*3.5)
			var paint: Color = [Color("c5ccd7"),Color("963844"),Color("36465b")][(k+(1 if side>0 else 0))%3]
			add_entry_car(car_p,paint)
			furniture_block(car_p,Vector3(4.0,1.9,2.25))
	# Clear central walking area, snowy pavement and distant fir silhouettes.
	for ix in range(-4,5):
		for iz in range(4,15):
			var pavement := Color("7186a4").lerp(Color("a9bddb"),float(abs(ix*13+iz*7)%7)/10.0)
			box_mesh(Vector3(float(ix)*1.12,0.049,float(iz)*0.92),Vector3(1.09,0.035,0.89),pavement,world)
	obstacles.append(Rect2(Vector2(-15.5,-14.0),Vector2(31.0,6.0)))
	for x in [-5.95,5.95]:
		obstacles.append(Rect2(Vector2(x-0.18,-4.8),Vector2(0.36,7.6)))
	for i in range(8):
		var xx := -16.0+float(i)*4.6
		entry_cone(Vector3(xx,2.8,-11.8),1.7,5.6,Color("193951"))
	# Blue night sky with stars and soft bands of aurora, all behind playable geometry.
	for i in range(48):
		var xx := -26.0+float((i*37)%101)*0.52
		var yy := 9.4+float((i*19)%37)*0.24
		var star := sphere(Vector3(xx,yy,-17.0),0.025+float(i%3)*0.014,Color("d8eaff"),world)
		var sm := star.material_override as StandardMaterial3D
		sm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(40):
		var xx := -26.0+float(i)*1.3
		var yy := 12.8+sin(float(i)*0.25)*1.8
		var aurora := box_mesh(Vector3(xx,yy,-17.5),Vector3(1.45,2.5+sin(float(i)*0.4),0.03),Color(0.06,0.64,0.67,0.11),world)
		var am := aurora.material_override as StandardMaterial3D
		am.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		am.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

func entry_glow_box(p: Vector3, dimensions: Vector3, c: Color) -> MeshInstance3D:
	var m := box_mesh(p,dimensions,c,world)
	var mat := m.material_override as StandardMaterial3D
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled=true
	mat.emission=c
	return m

func entry_snowflake(p: Vector3):
	for k in range(3):
		var ray := entry_glow_box(p,Vector3(0.055,0.86,0.055),Color("ffcf78"))
		ray.rotation.z=float(k)*PI/3.0
		for side in [-1.0,1.0]:
			var angle := float(k)*PI/3.0
			var tip: Vector3 = p+Vector3(-sin(angle),cos(angle),0)*0.31*float(side)
			for turn in [-0.65,0.65]:
				var branch := entry_glow_box(tip,Vector3(0.045,0.23,0.05),Color("ffcf78"))
				branch.rotation.z=angle+turn

func entry_cone(p: Vector3,r: float,h: float,c: Color):
	var m := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius=0.025
	cone.bottom_radius=r
	cone.height=h
	cone.radial_segments=24
	m.mesh=cone
	var mat := StandardMaterial3D.new()
	mat.albedo_color=c
	m.material_override=mat
	world.add_child(m)
	m.position=p

func entry_fir(p: Vector3):
	furniture_block(p,Vector3(5.2,9.0,5.2))
	box_mesh(p+Vector3(0,0.55,0),Vector3(0.7,1.1,0.7),Color("624733"),world)
	for i in range(11):
		var r := 2.85-float(i)*0.235
		var y := 1.15+float(i)*0.66
		entry_cone(p+Vector3(0,y,0),r,1.85,Color("123e32").lerp(Color("32634c"),float(i%3)/4.0))
		for k in range(16):
			var ang := float(k)*TAU/16.0+float(i)*0.24
			var snow := sphere(p+Vector3(cos(ang)*r*0.80,y-0.43,sin(ang)*r*0.80),0.19+r*0.07,Color("d6e4f6"),world)
			snow.scale=Vector3(1.45,0.48,1.1)
			var bulb := sphere(p+Vector3(cos(ang)*r*0.90,y-0.53,sin(ang)*r*0.90),0.085,Color("ffd27c"),world)
			var bm := bulb.material_override as StandardMaterial3D
			bm.emission_enabled=true
			bm.emission=Color("ffbc50")
			if k%4==0:
				sphere(p+Vector3(cos(ang)*r*0.94,y-0.32,sin(ang)*r*0.94),0.19,Color("bd303e") if i%2==0 else Color("d9a64d"),world)
	for k in range(5):
		var a := float(k)*TAU/5.0+PI/2.0
		var b := a+TAU/10.0
		var a2 := a+TAU/5.0
		var v1 := p+Vector3(cos(a)*0.60,8.80+sin(a)*0.60,0.12)
		var v2 := p+Vector3(cos(b)*0.25,8.80+sin(b)*0.25,0.12)
		var v3 := p+Vector3(cos(a2)*0.60,8.80+sin(a2)*0.60,0.12)
		for pair in [[v1,v2],[v2,v3]]:
			var d: Vector3=pair[1]-pair[0]
			var edge := entry_glow_box((pair[0]+pair[1])*0.5,Vector3(d.length(),0.075,0.075),Color("ffd36e"))
			edge.rotation.z=atan2(d.y,d.x)

func front_sign(value: String,p: Vector3,size: int,color: Color) -> Label3D:
	var label := Label3D.new()
	label.text=value
	label.font_size=size
	label.pixel_size=0.008
	label.modulate=color
	label.outline_size=8
	label.outline_modulate=Color("17324c")
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	world.add_child(label)
	label.position=p
	return label

func add_entry_car(p: Vector3, paint: Color):
	# Parked SUV silhouette with cabin glazing, wheels, bumpers and lamps.
	box_mesh(p+Vector3(0,0.70,0),Vector3(4.05,0.88,2.18),paint,world)
	box_mesh(p+Vector3(0,1.12,-0.30),Vector3(2.72,0.70,1.12),Color("263b50"),world)
	box_mesh(p+Vector3(0,1.12,0.52),Vector3(2.85,0.72,1.18),paint.lightened(0.06),world)
	box_mesh(p+Vector3(0,0.43,1.12),Vector3(3.55,0.25,0.14),Color("252d38"),world)
	box_mesh(p+Vector3(0,0.42,-1.12),Vector3(3.55,0.25,0.14),Color("252d38"),world)
	for x in [-1.42,1.42]:
		box_mesh(p+Vector3(x,1.48,-0.30),Vector3(0.055,0.62,1.08),Color("a8c5d8"),world)
		box_mesh(p+Vector3(x,1.45,0.62),Vector3(0.055,0.58,0.78),Color("a8c5d8"),world)
		box_mesh(p+Vector3(x*1.38,1.10,0.0),Vector3(0.42,0.22,0.28),paint,world)
		for z in [-0.78,0.78]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius=0.40
			cyl.bottom_radius=0.40
			cyl.height=0.22
			wheel.mesh=cyl
			wheel.rotation.z=PI/2
			var wm := StandardMaterial3D.new()
			wm.albedo_color=Color("20252b")
			wheel.material_override=wm
			world.add_child(wheel)
			wheel.position=p+Vector3(x,0.40,z)
	for x in [-1.52,1.52]:
		var head := box_mesh(p+Vector3(x,0.88,1.12),Vector3(0.72,0.25,0.08),Color("fff0c1"),world)
		var hm := head.material_override as StandardMaterial3D
		hm.emission_enabled=true
		hm.emission=Color("ffe5a0")
		box_mesh(p+Vector3(x,0.82,-1.12),Vector3(0.62,0.22,0.08),Color("b52e3c"),world)

func make_door(p: Vector3, title: String):
	var frame := Color("a92130")
	for x in [-1.12,1.12]:
		box_mesh(p+Vector3(x,1.35,-0.65),Vector3(0.18,2.7,0.32),frame,world)
	box_mesh(p+Vector3(0,2.7,-0.65),Vector3(2.42,0.2,0.32),frame,world)
	add_door_leaves(p,Color("a92130"))
	box_mesh(p+Vector3(0,0.035,0),Vector3(2.0,0.06,1.3),Color("73513c"),world)
	sign3d(title,p+Vector3(0,3.1,-0.5),world)
func launch_snowball(origin: Vector3, ray: Vector3):
	var kind: int=ammo.pop_front()
	var aim = Plane(Vector3.UP,0.8).intersects_ray(origin,ray)
	var nearest := 1.1
	var candidates: Array[Node3D]=[]
	if room==6: candidates.append(boss)
	else: candidates.assign(bots)
	for bot in candidates:
		var center := bot.position+Vector3(0,2.1 if room==6 else 1.0,0)
		var d := ray.dot(center-origin)
		var offset := origin+ray*d-center
		if d>0 and offset.length()<nearest:
			nearest=offset.length()
			aim=origin+ray*d
	if aim==null: aim=player.position+Vector3(0,0.8,-10)
	var start := player.position+Vector3(0,1.0,0)
	var dir: Vector3=(aim-start).normalized()
	var color := Color.WHITE if kind==1 else (Color("79cfff") if kind==3 else Color.GOLD)
	var m:=sphere(start+dir*0.55,0.22,color,world)
	snowshots.append({"node":m,"dir":dir,"kind":kind,"ttl":2.0})
	update_hud()
func update_snowballs(dt: float):
	for i in range(snowshots.size()-1,-1,-1):
		var s: Dictionary=snowshots[i]
		var m: Node3D=s.node
		var old := m.position
		m.position+=Vector3(s.dir)*16*dt
		s.ttl-=dt
		var consumed: bool = float(s.ttl) <= 0.0
		if room==6:
			var center := boss.position+Vector3(0,1,0)
			var near := Geometry3D.get_closest_point_to_segment(center,old,m.position)
			var delta := near-center
			if absf(delta.x)<1.05 and absf(delta.y)<1.15 and absf(delta.z)<0.9:
				var damage := 12 if delta.y>0.35 else (4 if absf(delta.x)>0.35 else 8)
				boss_hp=maxi(0,boss_hp-damage*int(s.kind))
				score+=damage*int(s.kind)*10
				hits+=1
				consumed=true
				speech.text="Попадание!"
				if boss_hp==0:
					finish_game(true)
					return
		elif room<7:
			for bot in bots:
				var center := bot.position+Vector3(0,1,0)
				var near := Geometry3D.get_closest_point_to_segment(center,old,m.position)
				if near.distance_to(center)<0.95:
					consumed=true
					score+=10*int(s.kind)
					if bot==cleaner:
						stunned=3
						speech.text="Уборщица: Ах ты, снежками ещё бросаешься!"
					else:
						speech.text="Попадание в сотрудника!"
						var tween := create_tween()
						tween.tween_property(bot,"rotation:z",0.15,0.1)
						tween.tween_property(bot,"rotation:z",0.0,0.2)
					break
		if room!=6 and not clear_point(m.position) and m.position.y<1.6: consumed=true
		if room==6 and m.position.y<1.25 and m.position.z>-4.2 and m.position.z<0.7 and absf(m.position.x)<(4.0 if m.position.z<-2.4 else 0.8): consumed=true
		if consumed:
			m.queue_free()
			snowshots.remove_at(i)
			update_hud()
	if room==6 and ammo.is_empty() and snowshots.is_empty() and boss_hp>0: finish_game(false)

func add_door_leaves(p: Vector3, color: Color):
	for side in [-1.0,1.0]:
		var hinge := Node3D.new()
		world.add_child(hinge)
		hinge.position=p+Vector3(side*1.03,0,-0.63)
		box_mesh(Vector3(-side*0.5,1.25,0),Vector3(0.98,2.5,0.15),color,hinge)
		box_mesh(Vector3(-side*0.5,1.73,0.09),Vector3(0.68,0.85,0.04),Color("546d84"),hinge)
		box_mesh(Vector3(-side*0.85,1.0,0.13),Vector3(0.1,0.3,0.08),Color("e0c3a0"),hinge)
		door_leaves.append({"node":hinge,"center":p,"side":side})
func animate_motion(previous: Vector3, dt: float):
	for door in door_leaves:
		var hinge: Node3D=door.node
		var center: Vector3=door.center
		var angle: float=float(door.side)*1.45 if player.position.distance_to(center)<2.8 else 0.0
		hinge.rotation.y=lerpf(hinge.rotation.y,angle,minf(dt*8.0,1.0))
	var movement := player.position-previous
	if movement.length()>0.002:
		walk_phase+=dt*13.0
		player.rotation.y=lerp_angle(player.rotation.y,atan2(movement.x,movement.z),minf(dt*10.0,1.0))
		for child in player.get_children():
			if child is MeshInstance3D:
				child.rotation.z=sin(walk_phase)*0.07
		if room<6 and player.position.distance_to(last_step)>0.62:
			leave_footprint(movement.normalized())
			last_step=player.position
	else:
		for child in player.get_children():
			if child is MeshInstance3D: child.rotation.z=lerpf(child.rotation.z,0.0,minf(dt*12.0,1.0))
func leave_footprint(direction: Vector3):
	foot_side=-foot_side
	var side := Vector3(direction.z,0,-direction.x)*foot_side*0.15
	var p := player.position+side-direction*0.25
	var mark := box_mesh(Vector3(p.x,0.07,p.z),Vector3(0.17,0.012,0.32),Color("657586") if room==0 else Color("505963"),world)
	mark.rotation.y=atan2(direction.x,direction.z)
	footprints.append(mark)
	if footprints.size()>80:
		var old: Node3D=footprints.pop_front()
		old.queue_free()

func clear_character(p: Vector3, mover: Node3D) -> bool:
	if room>=6: return true
	for bot in bots:
		if bot==mover: continue
		if Vector2(p.x-bot.position.x,p.z-bot.position.z).length()<0.94: return false
	if mover!=null and Vector2(p.x-player.position.x,p.z-player.position.z).length()<0.94: return false
	return true

func build_boss_office():
	var wood := Color("75452e")
	var dark := Color("503225")
	# T-shaped desktop: continuous crossbar with a single central stem.
	box_mesh(Vector3(0,1.18,-3.35),Vector3(8.0,0.24,1.8),wood,world)
	box_mesh(Vector3(0,1.18,-0.85),Vector3(1.6,0.24,3.2),wood,world)
	box_mesh(Vector3(-3.55,0.53,-3.35),Vector3(0.36,1.06,1.5),dark,world)
	box_mesh(Vector3(3.55,0.53,-3.35),Vector3(0.36,1.06,1.5),dark,world)
	box_mesh(Vector3(0,0.53,0.48),Vector3(1.25,1.06,0.25),dark,world)
	obstacles.append(Rect2(Vector2(-4.0,-4.25),Vector2(8.0,1.8)).grow(0.48))
	obstacles.append(Rect2(Vector2(-0.8,-2.45),Vector2(1.6,3.2)).grow(0.48))
	# Player cannot enter the protected zone behind the crossbar.
	obstacles.append(Rect2(Vector2(-11,-9),Vector2(22,6.65)))
	for x in [-8.0,8.0]:
		box_mesh(Vector3(x,1.65,-5.7),Vector3(2.6,3.3,1.5),dark,world)
		for y in [0.65,1.5,2.35]:
			box_mesh(Vector3(x,y,-4.9),Vector3(2.35,0.75,0.12),wood,world)
			box_mesh(Vector3(x,y,-4.8),Vector3(0.28,0.05,0.06),Color("d4b68c"),world)
		obstacles.append(Rect2(Vector2(x-1.3,-6.45),Vector2(2.6,1.5)).grow(0.48))
	boss_chair=Node3D.new()
	world.add_child(boss_chair)
	boss_chair.position=Vector3(0,0,-5.6)
	box_mesh(Vector3(0,1.2,-0.5),Vector3(1.9,2.4,0.4),Color("8e2632"),boss_chair)
	box_mesh(Vector3(0,0.8,0),Vector3(1.9,0.35,1.4),Color("a82e3c"),boss_chair)
	for x in [-0.95,0.95]:
		box_mesh(Vector3(x,1.05,0),Vector3(0.23,0.35,1.2),Color("77212b"),boss_chair)
	boss=proxy(Vector3(0,0,-5.25),"БОСС.ИИгорь [прокси]")
	boss.scale=Vector3(1.65,1.55,1.65)
	for child in boss.get_children():
		if child is MeshInstance3D: child.position.y-=0.18
	add_boss_desk_items()
	build_monitor(-3.45,"ПРОИЗВОДСТВО / АНАЛИТИКА",false)
	build_monitor(3.45,"ФИНАНСЫ / ДЕНЬГИ",true)
func screen_text(value: String,p: Vector3,size: int) -> Label3D:
	var label := Label3D.new()
	label.text=value
	label.font_size=size
	label.pixel_size=0.008
	label.modulate=Color("c9f0e2")
	label.outline_size=0
	world.add_child(label)
	label.position=p
	return label
func build_monitor(x: float, title: String, finance: bool):
	box_mesh(Vector3(x,4.35,-7.65),Vector3(6.6,3.4,0.24),Color("111820"),world)
	var panel := box_mesh(Vector3(x,4.35,-7.49),Vector3(6.35,3.15,0.06),Color("183444"),world)
	var mat := panel.material_override as StandardMaterial3D
	mat.emission_enabled=true
	mat.emission=Color("112c3b")
	screen_text(title,Vector3(x,5.55,-7.39),38)
	for i in range(5):
		box_mesh(Vector3(x,3.15+float(i)*0.42,-7.37),Vector3(5.8,0.018,0.025),Color("476575"),world)
	for i in range(9):
		var height := 0.45+float(i%4)*0.32
		var bar:=box_mesh(Vector3(x-2.5+float(i)*0.58,3.03+height*0.5,-7.31),Vector3(0.34,height,0.05),Color("7bd5a5") if finance else Color("57aee4"),world)
		monitor_bars.append(bar)
	if finance:
		monitor_money=screen_text("РАСЧЁТ  •  0 ₽",Vector3(x,5.05,-7.32),30)
	else:
		screen_text("ПЛАН  /  ФАКТ",Vector3(x,5.05,-7.32),30)
func update_monitors():
	for i in range(monitor_bars.size()):
		var h := 0.6+0.38*sin(elapsed*1.6+float(i)*0.7)+float(i%3)*0.18
		var bar := monitor_bars[i]
		var mesh := bar.mesh as BoxMesh
		mesh.size.y=h
		bar.position.y=3.03+h*0.5
	if is_instance_valid(monitor_money):
		monitor_money.text="РАСЧЁТ  •  %d ₽" % (int(elapsed*1730.0)%100000)

func room_collected(index: int) -> int:
	var total := 0
	for key in collected:
		if str(key).begins_with(str(index)+":"): total+=1
	return total

func build_machine_shop():
	# Two rows of technical CNC proxies. Layout is a gameplay study, not a copy of the real shop.
	for z in [-4.3,1.0]:
		for x in [-5.7,-0.5,4.7]:
			var p := Vector3(x,0,z)
			box_mesh(p+Vector3(0,1.35,0),Vector3(3.0,2.7,1.8),Color("c4cbd0"),world)
			box_mesh(p+Vector3(0,1.4,0.93),Vector3(1.7,1.6,0.07),Color("344451"),world)
			box_mesh(p+Vector3(1.12,1.5,0.98),Vector3(0.55,0.8,0.12),Color("303840"),world)
			box_mesh(p+Vector3(1.12,1.7,1.06),Vector3(0.38,0.23,0.05),Color("72b9d1"),world)
			box_mesh(p+Vector3(0,0.2,0),Vector3(3.04,0.4,1.85),Color("a82d38"),world)
			obstacles.append(Rect2(Vector2(x-1.5,z-0.9),Vector2(3.0,1.8)).grow(0.48))
			box_mesh(p+Vector3(-0.45,1.4,1.0),Vector3(0.06,1.45,0.07),Color("b8c2ca"),world)
			box_mesh(p+Vector3(0.32,1.4,1.0),Vector3(0.06,0.7,0.1),Color("d9dce1"),world)
			box_mesh(p+Vector3(0,2.68,0),Vector3(2.85,0.15,1.7),Color("a82d38"),world)
			add_signal_tower(p+Vector3(1.0,2.75,0))
			var w := proxy(Vector3(x,0,z+2.05),"Оператор [прокси]")
			bots.append(w)
			workers.append({"node":w,"base":w.position,"phase":float(workers.size())*1.6})
	add_tool_cart(Vector3(-7.8,0,1.0))
	add_tool_cart(Vector3(7.7,0,-3.9))
	for x in [-7.65,7.65]:
		box_mesh(Vector3(x,0.035,0),Vector3(0.08,0.02,14),Color("e1c042"),world)

func add_mop():
	mop=Node3D.new()
	cleaner.add_child(mop)
	mop.position=Vector3(0,0,0.65)
	box_mesh(Vector3(0,0.95,0),Vector3(0.065,1.9,0.065),Color("b38c5c"),mop)
	box_mesh(Vector3(0,0.06,0),Vector3(0.65,0.12,0.28),Color("aabcc6"),mop)

func can_see_player() -> bool:
	var a := Vector2(cleaner.position.x,cleaner.position.z)
	var b := Vector2(player.position.x,player.position.z)
	if a.distance_to(b)>10.0: return false
	var count := maxi(1,ceili(a.distance_to(b)*8.0))
	for i in range(1,count):
		var p := a.lerp(b,float(i)/float(count))
		for rect in obstacles:
			if rect.grow(-0.2).has_point(p): return false
	return true

func update_cleaner(dt: float):
	visible_to_cleaner=can_see_player()
	if stunned>0: return
	var destination := cleaner.position
	if visible_to_cleaner:
		last_seen=player.position
		search_time=2.5
		destination=last_seen
	elif search_time>0:
		search_time-=dt
		destination=last_seen
	else:
		var patrol := [Vector3(9,0,5.5),Vector3(-9,0,5.5),Vector3(-9,0,-6),Vector3(9,0,-6)]
		destination=patrol[patrol_index]
		if cleaner.position.distance_to(destination)<0.6:
			patrol_index=(patrol_index+1)%patrol.size()
		var nearest := 100.0
		for mark in footprints:
			if not is_instance_valid(mark): continue
			var point := Vector3(mark.position.x,0,mark.position.z)
			var distance := cleaner.position.distance_to(point)
			if distance<nearest and clear_point(point):
				nearest=distance
				destination=point
	var path := make_path(cleaner.position,destination)
	var previous := cleaner.position
	if not path.is_empty():
		var speed := 3.2 if visible_to_cleaner else 1.65
		cleaner.position=slide_step(cleaner.position,cleaner.position.move_toward(path[0],speed*dt)-cleaner.position,cleaner)
	var motion := cleaner.position-previous
	if motion.length()>0.001:
		cleaner.rotation.y=lerp_angle(cleaner.rotation.y,atan2(motion.x,motion.z),minf(dt*8.0,1.0))
	if is_instance_valid(mop) and cleaner_active:
		if visible_to_cleaner:
			mop.position.y=lerpf(mop.position.y,0.8,minf(dt*8.0,1.0))
			mop.rotation.x=sin(elapsed*11.0)*0.75
			mop.rotation.z=sin(elapsed*10.0)*0.5
		else:
			mop.position.y=lerpf(mop.position.y,0.0,minf(dt*8.0,1.0))
			mop.rotation.x=0.0
			mop.rotation.z=0.0
			mop.position.x=sin(elapsed*5.0)*0.28
			if search_time<=0.0:
				var head := mop.global_position
				for i in range(footprints.size()-1,-1,-1):
					var mark: Node3D=footprints[i]
					if is_instance_valid(mark) and Vector2(head.x-mark.position.x,head.z-mark.position.z).length()<0.85:
						mark.queue_free()
						footprints.remove_at(i)
	if room<7:
		route.text="%s: %d / %d | %s | Удерживайте ЛКМ — идти, ПКМ — снежок" % [ROOMS[room],room_collected(room),COUNTS[room],"Вас заметили!" if visible_to_cleaner else "Вне поля зрения уборщицы"]

func update_workers(dt: float):
	for entry in workers:
		var w: Node3D=entry.node
		var base: Vector3=entry.base
		var phase: float=entry.phase
		var goal := base+Vector3(sin(elapsed*0.42+phase)*2.0,0,cos(elapsed*0.32+phase)*0.85)
		var previous := w.position
		w.position=slide_step(w.position,w.position.move_toward(goal,1.25*dt)-w.position,w)
		var motion := w.position-previous
		if motion.length()>0.001:
			w.rotation.y=lerp_angle(w.rotation.y,atan2(motion.x,motion.z),minf(dt*5.0,1.0))

func reachable_pickup(p: Vector3, index: int) -> Vector3:
	if clear_point(p): return p
	for radius in [1.0,2.0,3.0,4.0,5.0]:
		for j in range(12):
			var angle := TAU*float(j)/12.0+float(index)
			var q := p+Vector3(cos(angle)*radius,0,sin(angle)*radius)
			if absf(q.x)<9.7 and absf(q.z)<6.0 and clear_point(q): return q
	return Vector3(-9,0.45,3.0+float(index%4)*0.6)
func furniture_block(p: Vector3, size: Vector3):
	obstacles.append(Rect2(Vector2(p.x-size.x/2,p.z-size.z/2),Vector2(size.x,size.z)).grow(0.48))
func add_cabinet(p: Vector3):
	box_mesh(p+Vector3(0,1.25,0),Vector3(2.4,2.5,1.05),Color("76533c"),world)
	for y in [0.55,1.35,2.15]:
		box_mesh(p+Vector3(0,y,0.56),Vector3(2.25,0.73,0.08),Color("986d4e"),world)
		box_mesh(p+Vector3(0,y,0.64),Vector3(0.32,0.05,0.08),Color("d4c6a9"),world)
	furniture_block(p,Vector3(2.4,2.5,1.05))
func add_workbench(p: Vector3, wide: bool=false):
	var width := 4.0 if wide else 2.8
	box_mesh(p+Vector3(0,0.98,0),Vector3(width,0.22,1.6),Color("79726b"),world)
	for x in [-width/2+0.25,width/2-0.25]:
		box_mesh(p+Vector3(x,0.45,0),Vector3(0.28,0.9,1.35),Color("535e67"),world)
	# Solid modesty panel provides a visible hiding place.
	box_mesh(p+Vector3(0,0.52,-0.65),Vector3(width-0.4,0.9,0.15),Color("686e74"),world)
	furniture_block(p,Vector3(width,1.1,1.6))
func add_worker(p: Vector3, title: String):
	var w := proxy(p,title)
	bots.append(w)
	workers.append({"node":w,"base":p,"phase":float(workers.size())*1.6})
func build_assembly():
	add_robot_arm(Vector3(-5.0,0,-5.7))
	add_robot_arm(Vector3(4.5,0,-5.7))
	for x in [-5.0,4.5]:
		var p := Vector3(x,0,-2.8)
		add_workbench(p,true)
		var rotor := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius=0.58
		cylinder.bottom_radius=0.58
		cylinder.height=2.2
		rotor.mesh=cylinder
		world.add_child(rotor)
		rotor.rotation.z=PI/2
		rotor.position=p+Vector3(0,1.65,0)
		for j in range(3):
			var part := sphere(p+Vector3(-0.75+float(j)*0.75,1.65,0),0.66,Color("748a9a"),world)
			part.scale=Vector3(0.25,1.0,1.0)
		add_worker(p+Vector3(0,0,1.85),"Сборщик [прокси]")
	add_workbench(Vector3(-4,0,3),true)
	add_worker(Vector3(-4,0,4.8),"Сварщик [прокси]")
	for j in range(9):
		var angle := float(j)*TAU/9.0
		var spark := sphere(Vector3(-4+cos(angle)*0.35,1.5+float(j%3)*0.19,3+sin(angle)*0.35),0.045,Color("ffd060"),world)
		var mat := spark.material_override as StandardMaterial3D
		mat.emission_enabled=true
		mat.emission=Color("ffb838")
		effects.append(spark)
	add_cabinet(Vector3(5,0,3.7))
	add_tool_cart(Vector3(7.7,0,0.5))
func build_offices():
	if room==4:
		build_technologists_office()
	elif room==5:
		build_accounting_office()

func build_technologists_office():
	# Separate engineering layout: several workstations, technical drawing wall and component shelves.
	for x in [-6.0,-1.0,4.0]:
		var p := Vector3(x,0,-2.0)
		add_workbench(p,true)
		box_mesh(p+Vector3(0,1.55,-0.38),Vector3(1.35,0.82,0.12),Color("263a4d"),world)
		box_mesh(p+Vector3(0,1.12,0.0),Vector3(0.9,0.07,0.42),Color("303840"),world)
		for j in range(4):
			box_mesh(p+Vector3(-0.9+float(j)*0.22,1.12,0.34),Vector3(0.18,0.035,0.24),Color("b8c5ce"),world)
		add_worker(p+Vector3(0,0,1.85),"Инженер-технолог [макет]")
		add_office_chair(p+Vector3(0,0,-1.35))
		add_desk_lamp(p+Vector3(-1.35,1.1,0))
		add_bookcase(Vector3(x,0,3.8))
	# Drawing board with engineering sheets, deliberately unlike accounting furniture.
	box_mesh(Vector3(0,1.9,-7.0),Vector3(5.2,2.8,0.16),Color("d9dfe1"),world)
	for y in [1.0,1.8,2.6]:
		box_mesh(Vector3(0,y,-6.88),Vector3(4.7,0.025,0.035),Color("6b8795"),world)
	for x in [-1.6,0.0,1.6]:
		box_mesh(Vector3(x,1.9,-6.86),Vector3(0.025,2.0,0.035),Color("6b8795"),world)
	add_cabinet(Vector3(7.5,0,-1.5))
	add_tool_cart(Vector3(-8.0,0,1.0))
	add_worker(Vector3(0,0,4.8),"Инженер [макет]")

func build_accounting_office():
	# Separate accounting layout: reception counter, chief accountant's desk, filing cabinets and paper flow.
	var chief := Vector3(-2.8,0,-2.4)
	add_workbench(chief,true)
	box_mesh(chief+Vector3(0,1.55,-0.38),Vector3(1.45,0.85,0.12),Color("263a4d"),world)
	box_mesh(chief+Vector3(0,1.12,0.0),Vector3(0.92,0.07,0.4),Color("303840"),world)
	for i in range(6):
		box_mesh(chief+Vector3(-1.25+float(i%3)*0.35,1.13+float(i/3)*0.035,0.35),Vector3(0.28,0.035,0.38),Color("e5dfd1"),world)
	add_worker(chief+Vector3(0,0,1.85),"Главный бухгалтер [женский персонаж — макет]")
	add_office_chair(chief+Vector3(0,0,-1.35))
	# Other accountants have their own desks, not a copy of the technologists' row.
	for x in [3.4,6.6]:
		var p := Vector3(x,0,0.2)
		add_workbench(p,false)
		box_mesh(p+Vector3(0,1.45,-0.35),Vector3(0.95,0.62,0.12),Color("263a4d"),world)
		box_mesh(p+Vector3(0,1.12,0.05),Vector3(0.75,0.07,0.32),Color("303840"),world)
		add_worker(p+Vector3(0,0,1.6),"Бухгалтер [макет]")
		add_office_chair(p+Vector3(0,0,-1.2))
		add_cabinet(p+Vector3(0,0,3.0))
	# Printer and document shelves make this a finance/admin room, not an engineering room.
	box_mesh(Vector3(-7.0,0.75,1.0),Vector3(1.4,1.5,1.0),Color("d8dce0"),world)
	box_mesh(Vector3(-7.0,1.55,1.0),Vector3(1.15,0.12,0.82),Color("404b56"),world)
	for i in range(5):
		box_mesh(Vector3(-6.1+float(i)*0.42,0.15,4.5),Vector3(0.36,0.3,0.55),Color("d8d0c0"),world)
	add_bookcase(Vector3(-7.4,0,-3.0))
	add_worker(Vector3(1.0,0,5.0),"Сотрудник бухгалтерии [макет]")

func add_large_tree(p: Vector3, lit: bool, scale_factor: float=1.0):
	furniture_block(p,Vector3(3.8*scale_factor,7.2*scale_factor,3.8*scale_factor))
	box_mesh(p+Vector3(0,0.45*scale_factor,0),Vector3(0.48*scale_factor,0.9*scale_factor,0.48*scale_factor),Color("705039"),world)
	for i in range(7):
		var m := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		var radius := (2.05-float(i)*0.24)*scale_factor
		cone.top_radius=0.02
		cone.bottom_radius=radius
		cone.height=1.55*scale_factor
		m.mesh=cone
		var mat := StandardMaterial3D.new()
		mat.albedo_color=Color("225440")
		m.material_override=mat
		world.add_child(m)
		m.position=p+Vector3(0,(0.95+float(i)*0.76)*scale_factor,0)
		for j in range(11):
			var angle := float(j)*TAU/11.0
			var color := Color.from_hsv(float(j)/11.0,0.82,1.0) if lit else Color("d4c6ad")
			var ornament := sphere(m.position+Vector3(cos(angle)*radius*0.82,-0.35*scale_factor,sin(angle)*radius*0.82),0.11*scale_factor,color,world)
			var om := ornament.material_override as StandardMaterial3D
			om.emission_enabled=lit
			om.emission=color
	var star := sphere(p+Vector3(0,7.1*scale_factor,0),0.25*scale_factor,Color("f4d36a"),world)
	var star_mat := star.material_override as StandardMaterial3D
	star_mat.emission_enabled=true
	star_mat.emission=Color("ffda70")

func add_room_trim():
	for x in [-6.0,6.0]:
		var strip := box_mesh(Vector3(x,3.65,-7.4),Vector3(5.4,0.12,0.12),Color("ffd39c"),world)
		var mat := strip.material_override as StandardMaterial3D
		mat.emission_enabled=true
		mat.emission=Color("f7ac65")
func add_wall_monitor(p: Vector3):
	box_mesh(p,Vector3(3.2,1.45,0.18),Color("152330"),world)
	var panel := box_mesh(p+Vector3(0,0,0.12),Vector3(3.0,1.25,0.06),Color("315b7a"),world)
	var mat := panel.material_override as StandardMaterial3D
	mat.emission_enabled=true
	mat.emission=Color("20435e")
	screen_text("БОСС.ИИгорь",p+Vector3(0,0.1,0.18),36)
func add_directory():
	var p := Vector3(-3.7,0,-7.1)
	box_mesh(p+Vector3(0,1.8,0),Vector3(2.5,2.7,0.15),Color("d9dce0"),world)
	box_mesh(p+Vector3(0,2.8,0.1),Vector3(2.45,0.45,0.08),Color("a92130"),world)
	screen_text("НПП ИнтерПолярис",p+Vector3(0,2.8,0.16),19)
	for i in range(5):
		screen_text(ROOMS[i+1]+"  →",p+Vector3(0,2.35-float(i)*0.37,0.16),18)

func build_entrance_hall():
	# Interior foyer grounded in the previously supplied photos: table tennis, indoor tree, info stand and mascot on the windowsill.
	for x in range(-10,11,2):
		for z in range(-7,8,2):
			var tile := Color("c9cbd0") if (x+z)%4==0 else Color("aeb4bd")
			box_mesh(Vector3(x,0.015,z),Vector3(1.96,0.04,1.96),tile,world)
	# Side walls and ceiling.
	box_mesh(Vector3(-10.8,2,0),Vector3(0.3,4,16),Color("e0e1e2"),world)
	box_mesh(Vector3(10.8,2,0),Vector3(0.3,4,16),Color("e0e1e2"),world)
	box_mesh(Vector3(0,4.0,0),Vector3(22,0.25,16),Color("d9dce1"),world)
	# Main entrance wall with a central double door.
	box_mesh(Vector3(-6.0,2,7.85),Vector3(9.8,4,0.3),Color("d5d9df"),world)
	box_mesh(Vector3(6.0,2,7.85),Vector3(9.8,4,0.3),Color("d5d9df"),world)
	box_mesh(Vector3(0,3.85,7.85),Vector3(2.3,0.3,0.3),Color("d5d9df"),world)
	# Far wall has a door to Staircase A on the right.
	box_mesh(Vector3(-1.3,2,-7.85),Vector3(18.0,4,0.3),Color("d5d9df"),world)
	box_mesh(Vector3(10.5,2,-7.85),Vector3(1.0,4,0.3),Color("d5d9df"),world)
	box_mesh(Vector3(8.7,3.85,-7.85),Vector3(2.4,0.3,0.3),Color("d5d9df"),world)
	make_door(Vector3(0,0,6.8),"Главный вход")
	make_door(Vector3(8.7,0,-6.8),"Лестница А")
	# Panoramic windows and broad windowsill on the left wall.
	for z in [-5.0,-1.0,3.0]:
		box_mesh(Vector3(-10.58,2.45,z),Vector3(0.08,2.3,3.2),Color("83a9bf"),world)
		box_mesh(Vector3(-10.48,1.2,z),Vector3(0.35,0.16,3.3),Color("eceff1"),world)
		box_mesh(Vector3(-10.48,3.7,z),Vector3(0.35,0.12,3.3),Color("eceff1"),world)
	# Table-tennis zone with net and paddles.
	var table := Vector3(-1.2,0,-0.5)
	box_mesh(table+Vector3(0,0.92,0),Vector3(4.0,0.16,2.0),Color("176d69"),world)
	box_mesh(table+Vector3(0,1.02,0),Vector3(0.045,0.035,2.0),Color("f0eee7"),world)
	for x in [-1.9,1.9]:
		for z in [-0.8,0.8]:
			box_mesh(table+Vector3(x,0.43,z),Vector3(0.12,0.86,0.12),Color("3c4650"),world)
	box_mesh(table+Vector3(0,1.12,0),Vector3(0.08,0.24,2.0),Color("e8e8e8"),world)
	furniture_block(table,Vector3(4.0,1.1,2.0))
	add_worker(Vector3(-4.2,0,0.2),"Полярик у теннисного стола [макет]")
	add_worker(Vector3(1.8,0,0.2),"Полярик у теннисного стола [макет]")
	box_mesh(Vector3(-3.0,1.05,0.5),Vector3(0.12,0.42,0.12),Color("b78b54"),world)
	box_mesh(Vector3(-3.0,1.32,0.5),Vector3(0.42,0.12,0.42),Color("a82d38"),world)
	sphere(Vector3(0.2,1.35,-0.2),0.09,Color("f5f2e8"),world)
	# Information stand with the exact company name; no invented logo mark.
	box_mesh(Vector3(7.7,1.35,1.0),Vector3(2.0,2.7,0.22),Color("e3e5e8"),world)
	box_mesh(Vector3(7.7,2.55,0.86),Vector3(1.88,0.42,0.08),Color("a92130"),world)
	screen_text("ИНТЕРПОЛЯРИС",Vector3(7.7,2.55,0.82),22)
	screen_text("Добро пожаловать",Vector3(7.7,1.95,0.82),18)
	for i in range(3):
		box_mesh(Vector3(7.7,1.35-float(i)*0.35,0.82),Vector3(1.55,0.025,0.04),Color("89949e"),world)
	furniture_block(Vector3(7.7,0,1.0),Vector3(2.0,2.7,0.22))
	# Indoor decorative tree, distinct from the very large outdoor/final tree.
	add_lobby_tree(Vector3(7.2,0,-4.5))
	# Mascot figurine on the windowsill, matching the previously shown foyer detail.
	box_mesh(Vector3(-9.95,1.45,-5.0),Vector3(0.9,0.16,1.4),Color("e5e7e9"),world)
	proxy(Vector3(-9.8,1.55,-5.0),"Маскот на подоконнике [макет]")
	# Boss monitor watches this room; cleaner is intentionally absent from the entry lobby.
	add_bench(Vector3(4.8,0,4.6))

func add_lobby_tree(p: Vector3):
	furniture_block(p,Vector3(2.4,3.8,2.4))
	box_mesh(p+Vector3(0,0.3,0),Vector3(0.35,0.6,0.35),Color("705039"),world)
	for i in range(4):
		var m := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius=0.02
		cone.bottom_radius=1.2-float(i)*0.22
		cone.height=1.1
		m.mesh=cone
		var mat := StandardMaterial3D.new()
		mat.albedo_color=Color("225440")
		m.material_override=mat
		world.add_child(m)
		m.position=p+Vector3(0,0.9+float(i)*0.65,0)
		for j in range(7):
			var angle := float(j)*TAU/7.0
			var ornament := sphere(m.position+Vector3(cos(angle)*(1.05-float(i)*0.2),-0.2,sin(angle)*(1.05-float(i)*0.2)),0.08,Color.from_hsv(float(j)/7.0,0.8,1.0),world)
			var om := ornament.material_override as StandardMaterial3D
			om.emission_enabled=true
			om.emission=om.albedo_color

func build_staircase():
	# Side staircase with handrails; walkable passage remains open.
	var p := Vector3(-2.2,0,-3.6)
	for i in range(8):
		var h := 0.17*float(i+1)
		box_mesh(p+Vector3(0,h/2,1.5-float(i)*0.42),Vector3(3.6,h,0.43),Color("a5adb8"),world)
	for x in [-1.85,1.85]:
		for i in range(4):
			box_mesh(p+Vector3(x,0.75+float(i)*0.34,1.5-float(i)*0.84),Vector3(0.08,1.3,0.08),Color("303a46"),world)
		var rail := box_mesh(p+Vector3(x,1.95,0),Vector3(0.13,0.13,3.8),Color("303a46"),world)
		rail.rotation.x=0.38
	furniture_block(p,Vector3(3.8,1.8,3.4))
	add_planter(Vector3(4.8,0,-3.0))
	add_bench(Vector3(4,0,3.8))
	sign3d("А",Vector3(-5.5,2.1,-7.25),world)
func add_signal_tower(p: Vector3):
	for i in range(3):
		var color: Color = [Color("c6373e"),Color("eac84b"),Color("63ca82")][i]
		var m := box_mesh(p+Vector3(0,float(i)*0.16,0),Vector3(0.13,0.15,0.13),color,world)
		if i==2:
			var mat := m.material_override as StandardMaterial3D
			mat.emission_enabled=true
			mat.emission=color
func add_tool_cart(p: Vector3):
	box_mesh(p+Vector3(0,0.55,0),Vector3(1.1,0.9,0.8),Color("a82d38"),world)
	for i in range(3):
		box_mesh(p+Vector3(0,0.3+float(i)*0.23,0.43),Vector3(0.93,0.19,0.06),Color("b9c3cb"),world)
	for x in [-0.38,0.38]:
		for z in [-0.28,0.28]:
			sphere(p+Vector3(x,0.12,z),0.14,Color("26303b"),world)
	furniture_block(p,Vector3(1.1,0.95,0.8))
func add_robot_arm(p: Vector3):
	box_mesh(p+Vector3(0,0.3,0),Vector3(1.4,0.6,1.4),Color("606974"),world)
	var pivot := Node3D.new()
	world.add_child(pivot)
	pivot.position=p+Vector3(0,0.65,0)
	var yellow := Color("e6ad27")
	sphere(Vector3.ZERO,0.35,yellow,pivot)
	box_mesh(Vector3(0,0.8,0),Vector3(0.38,1.6,0.38),yellow,pivot)
	var elbow := Node3D.new()
	pivot.add_child(elbow)
	elbow.position=Vector3(0,1.6,0)
	elbow.rotation.x=0.8
	sphere(Vector3.ZERO,0.28,Color("303943"),elbow)
	box_mesh(Vector3(0,0.62,0),Vector3(0.30,1.24,0.30),yellow,elbow)
	box_mesh(Vector3(0,1.30,0),Vector3(0.5,0.15,0.24),Color("414a52"),elbow)
	robot_joints.append(pivot)
	furniture_block(p,Vector3(1.4,0.6,1.4))
func add_bookcase(p: Vector3):
	var wood := Color("76533c")
	for x in [-1.15,1.15]:
		box_mesh(p+Vector3(x,1.25,0),Vector3(0.15,2.5,0.9),wood,world)
	box_mesh(p+Vector3(0,1.25,-0.43),Vector3(2.4,2.5,0.12),wood,world)
	for row in range(4):
		var y := 0.12+float(row)*0.6
		box_mesh(p+Vector3(0,y,0),Vector3(2.4,0.12,0.9),wood,world)
		for j in range(7):
			var color: Color = [Color("9d3542"),Color("476982"),Color("d2c49f")][(row+j)%3]
			box_mesh(p+Vector3(-0.91+float(j)*0.29,y+0.29,0),Vector3(0.22,0.46,0.55),color,world)
	furniture_block(p,Vector3(2.4,2.5,0.9))
func add_office_chair(p: Vector3):
	box_mesh(p+Vector3(0,0.65,0),Vector3(0.78,0.18,0.76),Color("333c49"),world)
	box_mesh(p+Vector3(0,1.05,-0.36),Vector3(0.78,0.78,0.14),Color("333c49"),world)
	box_mesh(p+Vector3(0,0.3,0),Vector3(0.14,0.6,0.14),Color("9ca4ae"),world)
	furniture_block(p,Vector3(0.78,1.5,0.76))
func add_desk_lamp(p: Vector3):
	box_mesh(p+Vector3(0,0.06,0),Vector3(0.42,0.12,0.36),Color("c89c55"),world)
	box_mesh(p+Vector3(0,0.42,0),Vector3(0.08,0.72,0.08),Color("c89c55"),world)
	var shade := box_mesh(p+Vector3(0.14,0.8,0),Vector3(0.45,0.2,0.36),Color("e6bc72"),world)
	var mat := shade.material_override as StandardMaterial3D
	mat.emission_enabled=true
	mat.emission=Color("c69042")
func add_boss_desk_items():
	for j in range(5):
		box_mesh(Vector3(-2.7,1.34+float(j)*0.045,-3.4),Vector3(0.65,0.04,0.8),Color("dedbd4"),world)
	box_mesh(Vector3(2.4,1.43,-3.2),Vector3(0.9,0.07,0.6),Color("242e3a"),world)
	box_mesh(Vector3(2.4,1.76,-3.47),Vector3(0.9,0.6,0.08),Color("263b4c"),world)
	add_desk_lamp(Vector3(-3.3,1.3,-3.3))
