extends Node3D
const C=[Color(0,0.92,1),Color(1,0.12,0.72),Color(0.62,0.32,1),Color(0.3,1,0.72)]
const TRACKS=[{"title":"NEON OVERDRIVE","bpm":124.0,"duration":68.0},{"title":"AFTERGLOW","bpm":142.0,"duration":64.0},{"title":"NIGHT SHIFT","bpm":108.0,"duration":72.0}]
const HIT_Z=2.2
const SPAWN_Z=-44.0
const TRAVEL=2.0
var lanes=4
var holds_on=true
var slides_on=true
var fx_on=true
var track=0
var bpm=124.0
var duration=68.0
var elapsed=0.0
var score=0
var combo=0
var max_combo=0
var accuracy_total=0.0
var judged=0
var running=false
var notes:Array[Node3D]=[]
var chart:Array[Dictionary]=[]
var root3d:Node3D
var note_root:Node3D
var cam:Camera3D
var music:Object
var hud:Label
var combo_label:Label
var judgement:Label
var progress:ProgressBar
var overlay:Control
var settings_panel:PanelContainer
var active_hold:Node3D
var hold_lane=-1
var hold_end=0.0
var active_slide:Node3D
var slide_end_lane=-1
var slide_deadline=0.0

func _ready():
	_make_world()
	_make_ui()
	if Engine.has_singleton("MusicKitBridge"): music=Engine.get_singleton("MusicKitBridge")
	_show_home()

func _make_world():
	var we=WorldEnvironment.new()
	var env=Environment.new()
	var sky=Sky.new()
	var sm=ProceduralSkyMaterial.new()
	sm.sky_top_color=Color(0.025,0.01,0.11)
	sm.sky_horizon_color=Color(0.65,0.07,0.34)
	sm.ground_bottom_color=Color(0.01,0.005,0.03)
	sm.ground_horizon_color=Color(0.2,0.02,0.13)
	sky.sky_material=sm
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.glow_intensity=1.45
	env.glow_bloom=0.2
	we.environment=env
	add_child(we)
	cam=Camera3D.new()
	cam.position=Vector3(0,7.4,11.5)
	cam.rotation_degrees=Vector3(-17,0,0)
	cam.fov=58
	add_child(cam)
	cam.current=true
	root3d=Node3D.new()
	add_child(root3d)
	note_root=Node3D.new()
	add_child(note_root)
	_box(root3d,Vector3(0,-0.35,-25),Vector3(14,0.5,66),Color(0.025,0.015,0.07))
	_box(root3d,Vector3(0,-0.06,-25),Vector3(7.5,0.08,66),Color(0.035,0.025,0.09))
	_box(root3d,Vector3(-3.85,0,-25),Vector3(0.1,0.12,66),C[0],3)
	_box(root3d,Vector3(3.85,0,-25),Vector3(0.1,0.12,66),C[1],3)
	for z in range(-58,8,4): _box(root3d,Vector3(0,0.01,z),Vector3(0.035,0.025,1.1),Color(0.35,0.2,0.8),1.5)
	_city()
	_lane_geometry()

func _city():
	var rng=RandomNumberGenerator.new()
	rng.seed=7291
	for side in [-1,1]:
		for i in range(24):
			var z=-58.0+i*2.7
			var h=rng.randf_range(3,13)
			var w=rng.randf_range(1.2,3.2)
			var x=side*rng.randf_range(6.5,11)
			_box(root3d,Vector3(x,h*0.5-0.1,z),Vector3(w,h,2.3),Color(0.035,0.018,0.09))
			for f in range(int(h/1.5)):
				for c in range(2):
					_box(root3d,Vector3(x+(c-0.5)*w*0.48,0.4+f*1.35,z+1.18),Vector3(0.18,0.32,0.04),C[0] if (i+f+c)%3==0 else C[1],2)
	for i in range(32):
		var z=-58.0+i*2.0
		_box(root3d,Vector3(-5.1,0.15,z),Vector3(0.08,0.3,0.08),C[0],2.8)
		_box(root3d,Vector3(5.1,0.15,z),Vector3(0.08,0.3,0.08),C[1],2.8)

func _lane_x(i:int)->float: return -3.75+(7.5/lanes)*(i+0.5)
func _lane_geometry():
	for n in root3d.get_children():
		if n.is_in_group("lane"): n.queue_free()
	for i in range(1,lanes):
		var a=_box(root3d,Vector3(-3.75+7.5/lanes*i,0.035,-25),Vector3(0.025,0.035,66),Color(0.18,0.28,0.55),0.8)
		a.add_to_group("lane")
	for i in range(lanes):
		var a=_box(root3d,Vector3(_lane_x(i),0.05,HIT_Z),Vector3(7.5/lanes*0.84,0.05,0.12),C[i%4],2.4)
		a.add_to_group("lane")

func _box(parent:Node3D,pos:Vector3,size:Vector3,color:Color,glow:float=0)->MeshInstance3D:
	var mesh=BoxMesh.new()
	mesh.size=size
	var mat=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.metallic=0.45
	mat.roughness=0.25
	if glow>0:
		mat.emission_enabled=true
		mat.emission=color
		mat.emission_energy_multiplier=glow
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=mat
	n.position=pos
	parent.add_child(n)
	return n

func _make_ui():
	var layer=CanvasLayer.new()
	add_child(layer)
	var root=Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var brand=Label.new()
	brand.text="BEAT//DRIVE"
	brand.position=Vector2(26,28)
	brand.add_theme_font_size_override("font_size",30)
	brand.add_theme_color_override("font_color",C[0])
	root.add_child(brand)
	var cfg=Button.new()
	cfg.text="☰"
	cfg.position=Vector2(630,24)
	cfg.size=Vector2(64,56)
	cfg.pressed.connect(_settings)
	root.add_child(cfg)
	hud=Label.new()
	hud.position=Vector2(28,100)
	hud.add_theme_font_size_override("font_size",18)
	root.add_child(hud)
	combo_label=Label.new()
	combo_label.position=Vector2(0,166)
	combo_label.size=Vector2(720,80)
	combo_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	combo_label.add_theme_font_size_override("font_size",42)
	combo_label.add_theme_color_override("font_color",C[1])
	root.add_child(combo_label)
	judgement=Label.new()
	judgement.position=Vector2(0,244)
	judgement.size=Vector2(720,54)
	judgement.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	judgement.add_theme_font_size_override("font_size",24)
	root.add_child(judgement)
	progress=ProgressBar.new()
	progress.position=Vector2(28,1090)
	progress.size=Vector2(664,8)
	progress.show_percentage=false
	root.add_child(progress)
	overlay=Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(overlay)

func _process(delta):
	if not running: return
	elapsed=float(music.call("get_playback_time")) if music!=null and music.has_method("get_playback_time") else elapsed+delta
	_spawn_window()
	if is_instance_valid(active_hold) and elapsed>=hold_end:
		_complete_hold()
	if is_instance_valid(active_slide) and elapsed>slide_deadline:
		_miss(active_slide)
	for n in notes.duplicate():
		if not is_instance_valid(n):
			notes.erase(n)
			continue
		var d:Dictionary=n.get_meta("data")
		var p=clampf(1-(float(d.time)-elapsed)/TRAVEL,0,1.12)
		n.position.z=lerpf(SPAWN_Z,HIT_Z,p)
		n.scale=Vector3.ONE*lerpf(0.55,1,p)
		if n!=active_hold and n!=active_slide and elapsed>float(d.time)+0.17 and not n.get_meta("judged",false): _miss(n)
	hud.text="SCORE  %08d     ACC  %05.1f%%" % [score,_accuracy()]
	combo_label.text="%d  COMBO" % combo if combo>0 else ""
	progress.value=elapsed/duration*100
	if elapsed>=duration: _finish()

func _generate_chart():
	chart.clear()
	var rng=RandomNumberGenerator.new()
	rng.seed=int(bpm*91)+lanes
	var t=1.0
	var last=-1
	while t<duration-2.5:
		var lane=rng.randi_range(0,lanes-1)
		if lane==last: lane=(lane+1)%lanes
		var kind="tap"
		var r=rng.randf()
		if holds_on and r>0.83: kind="hold"
		elif slides_on and r>0.69: kind="slide"
		var end_lane=(lane+1)%lanes
		chart.append({"time":t,"lane":lane,"kind":kind,"duration":(120.0/bpm if kind=="hold" else (0.55 if kind=="slide" else 0.0)),"end_lane":end_lane,"spawned":false})
		last=lane
		t+=60.0/bpm*(0.5 if rng.randf()>0.72 else 1.0)

func _spawn_window():
	for d in chart:
		if not d.spawned and float(d.time)<=elapsed+TRAVEL:
			d.spawned=true
			_spawn_note(d)

func _spawn_note(d:Dictionary):
	var lane=int(d.lane)
	var n=Node3D.new()
	n.position=Vector3(_lane_x(lane),0.25,SPAWN_Z)
	n.set_meta("data",d)
	n.set_meta("judged",false)
	note_root.add_child(n)
	var width=7.5/lanes*0.78
	_box(n,Vector3.ZERO,Vector3(width,0.24,1.1),C[lane%4],3.2)
	_box(n,Vector3(0,0.15,0),Vector3(width*0.92,0.04,1),Color(0.9,0.97,1),1.6)
	if d.kind=="hold":
		_box(n,Vector3(0,-0.02,-1.6),Vector3(width*0.42,0.08,3.2),C[lane%4],1.8)
	elif d.kind=="slide":
		_box(n,Vector3(0,0.02,-1),Vector3(width*0.35,0.08,2),Color.WHITE,1.6)
		var arrow=Label3D.new()
		arrow.text="➜"
		arrow.font_size=72
		arrow.modulate=C[lane%4]
		n.add_child(arrow)
	notes.append(n)
	var tw=create_tween()
	tw.tween_property(n,"rotation:y",0.04,0.18)
	tw.tween_property(n,"rotation:y",-0.04,0.18)

func _input(event):
	if not running: return
	if event is InputEventKey:
		var k=-1
		if event.keycode in [KEY_A,KEY_LEFT]: k=0
		elif event.keycode in [KEY_S,KEY_DOWN]: k=1
		elif event.keycode in [KEY_D,KEY_UP]: k=2
		elif event.keycode in [KEY_F,KEY_RIGHT]: k=3
		if event.pressed and not event.echo and k>=0:
			if is_instance_valid(active_slide): _slide_to_lane(mini(k,lanes-1))
			else: _hit(mini(k,lanes-1))
		elif not event.pressed and is_instance_valid(active_hold) and k==hold_lane:
			_release_hold()
	if event is InputEventScreenTouch:
		var lane=clampi(int(event.position.x/720*lanes),0,lanes-1)
		if event.pressed:
			if is_instance_valid(active_slide): _slide_to_lane(lane)
			else: _hit(lane)
		elif is_instance_valid(active_hold):
			_release_hold()
	if event is InputEventScreenDrag:
		_slide_to_lane(clampi(int(event.position.x/720*lanes),0,lanes-1))
	if event is InputEventMouseButton and event.pressed:
		_hit(clampi(int(event.position.x/720*lanes),0,lanes-1))

func _hit(lane:int):
	if is_instance_valid(active_hold) or is_instance_valid(active_slide): return
	var target:Node3D=null
	var best=999.0
	for n in notes:
		if not is_instance_valid(n) or n.get_meta("judged",false): continue
		var d:Dictionary=n.get_meta("data")
		if int(d.lane)!=lane: continue
		var diff=absf(float(d.time)-elapsed)
		if diff<best: best=diff; target=n
	if target==null: _feedback("EMPTY",Color(0.6,0.6,0.8)); return
	var q=1.0 if best<0.055 else (0.85 if best<0.11 else (0.55 if best<0.17 else 0.0))
	if q<=0: return
	var data:Dictionary=target.get_meta("data")
	if data.kind=="hold":
		active_hold=target
		hold_lane=lane
		hold_end=float(data.time)+float(data.duration)
		_feedback("HOLD",Color(0.3,1,0.9))
		return
	if data.kind=="slide":
		active_slide=target
		slide_end_lane=int(data.end_lane)
		slide_deadline=float(data.time)+float(data.duration)
		_feedback("SLIDE →",Color(1,0.55,0.9))
		return
	_award(target,q,"PERFECT" if q==1 else ("GREAT" if q>0.8 else "GOOD"))

func _slide_to_lane(lane:int):
	if not is_instance_valid(active_slide): return
	if lane==slide_end_lane:
		var n=active_slide
		active_slide=null
		_award(n,1.0,"SLIDE!")

func _release_hold():
	if not is_instance_valid(active_hold): return
	var n=active_hold
	active_hold=null
	hold_lane=-1
	if elapsed<hold_end-0.08:
		_miss(n)
	else:
		_award(n,1.0,"HOLD!")

func _complete_hold():
	if not is_instance_valid(active_hold): return
	var n=active_hold
	active_hold=null
	hold_lane=-1
	_award(n,1.0,"HOLD!")

func _award(n:Node3D,q:float,label:String):
	n.set_meta("judged",true)
	score+=int(1000*q)+combo*5
	combo+=1
	max_combo=maxi(max_combo,combo)
	judged+=1
	accuracy_total+=q*100
	_feedback(label,Color(0.3,1,0.9))
	var lane=int(n.get_meta("data").lane)
	_hit_fx(lane)
	_remove(n)

func _miss(n):
	if n==active_hold:
		active_hold=null
		hold_lane=-1
	if n==active_slide:
		active_slide=null
		slide_end_lane=-1
	combo=0
	judged+=1
	_remove(n)
	_feedback("MISS",Color(1,0.15,0.28))

func _remove(n):
	notes.erase(n)
	if fx_on:
		var tw=create_tween()
		tw.tween_property(n,"scale",Vector3.ZERO,0.12)
		tw.tween_callback(n.queue_free)
	else: n.queue_free()

func _hit_fx(lane):
	cam.position.z=11.72
	var tw=create_tween()
	tw.tween_property(cam,"position:z",11.5,0.2).set_trans(Tween.TRANS_BACK)
	var ring=MeshInstance3D.new()
	var torus=TorusMesh.new()
	torus.inner_radius=0.06
	torus.outer_radius=0.48
	ring.mesh=torus
	var mat=StandardMaterial3D.new()
	mat.albedo_color=C[lane%4]
	mat.emission_enabled=true
	mat.emission=C[lane%4]
	mat.emission_energy_multiplier=3
	ring.material_override=mat
	ring.position=Vector3(_lane_x(lane),0.3,HIT_Z)
	add_child(ring)
	var anim=create_tween()
	anim.parallel().tween_property(ring,"scale",Vector3.ONE*2.7,0.28)
	anim.tween_callback(ring.queue_free)

func _feedback(t:String,color:Color):
	judgement.text=t
	judgement.add_theme_color_override("font_color",color)
	judgement.scale=Vector2(0.65,0.65)
	var tw=create_tween()
	tw.tween_property(judgement,"scale",Vector2.ONE,0.13).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.32)
	tw.tween_property(judgement,"modulate:a",0.0,0.15)
	tw.tween_callback(func(): judgement.modulate.a=1.0)

func _accuracy()->float: return accuracy_total/float(maxi(judged,1))
func _start():
	_clear()
	score=0; combo=0; max_combo=0; judged=0; accuracy_total=0; elapsed=0
	bpm=float(TRACKS[track].bpm)
	duration=float(TRACKS[track].duration)
	_generate_chart()
	running=true
	overlay.hide()
	if music!=null and music.has_method("play"): music.call("play")

func _clear():
	active_hold=null
	active_slide=null
	hold_lane=-1
	slide_end_lane=-1
	for n in notes:
		if is_instance_valid(n): n.queue_free()
	notes.clear()

func _finish():
	running=false
	if music!=null and music.has_method("pause"): music.call("pause")
	_show_home("RESULTS")

func _show_home(mode:String="HOME"):
	for c in overlay.get_children(): c.queue_free()
	overlay.show()
	var shade=ColorRect.new()
	shade.color=Color(0.01,0.005,0.04,0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var panel=VBoxContainer.new()
	panel.position=Vector2(48,310)
	panel.size=Vector2(624,630)
	panel.add_theme_constant_override("separation",18)
	overlay.add_child(panel)
	var title=Label.new()
	title.text="BEAT//DRIVE"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",46)
	title.add_theme_color_override("font_color",C[0])
	panel.add_child(title)
	var sub=Label.new()
	sub.text="NEON RHYTHM SYSTEM  //  "+mode
	sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color",C[1])
	panel.add_child(sub)
	if mode=="RESULTS":
		var result=Label.new()
		result.text="SCORE  %08d\nMAX COMBO  %d\nACCURACY  %.1f%%" % [score,max_combo,_accuracy()]
		result.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		result.add_theme_font_size_override("font_size",23)
		panel.add_child(result)
	var song=Button.new()
	song.text="TRACK  ◀   "+str(TRACKS[track].title)+"   ▶"
	song.custom_minimum_size.y=58
	song.pressed.connect(_cycle_track)
	panel.add_child(song)
	var play=Button.new()
	play.text="▶   START RUN"
	play.custom_minimum_size.y=70
	play.add_theme_font_size_override("font_size",24)
	play.pressed.connect(_start)
	panel.add_child(play)
	var cfg=Button.new()
	cfg.text="GAMEPLAY SETTINGS"
	cfg.custom_minimum_size.y=56
	cfg.pressed.connect(_settings)
	panel.add_child(cfg)
	var apple=Button.new()
	apple.text="  "+("APPLE MUSIC READY" if music!=null else "APPLE MUSIC PLUGIN NOT INSTALLED")
	apple.custom_minimum_size.y=52
	apple.pressed.connect(_apple_music)
	panel.add_child(apple)
	var hint=Label.new()
	hint.text="2 / 3 / 4 LANES     •     HOLDS     •     SLIDES"
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(hint)
	overlay.modulate.a=0
	create_tween().tween_property(overlay,"modulate:a",1.0,0.35)

func _cycle_track():
	track=(track+1)%TRACKS.size()
	_show_home()

func _settings():
	if settings_panel: settings_panel.queue_free()
	settings_panel=PanelContainer.new()
	settings_panel.position=Vector2(52,260)
	settings_panel.size=Vector2(616,720)
	overlay.add_child(settings_panel)
	var col=VBoxContainer.new()
	col.add_theme_constant_override("separation",18)
	settings_panel.add_child(col)
	var head=Label.new()
	head.text="GAMEPLAY CONFIG"
	head.add_theme_font_size_override("font_size",26)
	col.add_child(head)
	_row(col,"LANES",["2","3","4"],lanes-2,func(i): lanes=i+2; _lane_geometry())
	_toggle(col,"HOLD NOTES",holds_on,func(v): holds_on=v)
	_toggle(col,"SLIDE NOTES",slides_on,func(v): slides_on=v)
	_toggle(col,"VISUAL FX",fx_on,func(v): fx_on=v)
	var done=Button.new()
	done.text="DONE"
	done.custom_minimum_size.y=56
	done.pressed.connect(func(): settings_panel.queue_free(); settings_panel=null)
	col.add_child(done)

func _row(parent:VBoxContainer,title:String,opts:Array,selected:int,cb:Callable):
	var l=Label.new()
	l.text=title
	parent.add_child(l)
	var row=HBoxContainer.new()
	parent.add_child(row)
	for i in range(opts.size()):
		var b=Button.new()
		b.text=opts[i]+" LANES"
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.toggle_mode=true
		b.button_pressed=i==selected
		b.pressed.connect(func(): cb.call(i))
		row.add_child(b)

func _toggle(parent:VBoxContainer,title:String,value:bool,cb:Callable):
	var c=CheckButton.new()
	c.text=title
	c.button_pressed=value
	c.toggled.connect(cb)
	parent.add_child(c)

func _apple_music():
	if music!=null and music.has_method("request_authorization"): music.call("request_authorization")
	else: _feedback("NATIVE MUSIC KIT PLUGIN REQUIRED",C[1])
