extends "res://scripts/view.gd"
const Soundstage = preload("res://scripts/audio.gd")
const KEYMAP = {
	KEY_J:"bolt",KEY_I:"arc",KEY_K:"fire",KEY_Q:"ward",KEY_L:"nova",KEY_U:"meteor",
	KEY_SPACE:"dash",KEY_E:"use",KEY_2:"dash",KEY_3:"arc",KEY_4:"fire",
	KEY_5:"ward",KEY_6:"nova",KEY_7:"meteor"
}
const SLOTS = {
	"bolt":[96.0,94.0,112.0,"staff","active"],
	"ember":[94.0,216.0,100.0,"fireball","flare"],
	"dash":[217.0,88.0,90.0,"dash","flash"],
	"arc":[208.0,197.0,88.0,"fireball","flare"],
	"fire":[321.0,96.0,85.0,"fireball","flare"],
	"ward":[90.0,326.0,82.0,"ward","ward"],
	"nova":[202.0,308.0,98.0,"ult","nova"],
	"meteor":[313.0,227.0,96.0,"fireball","flare"],
	"use":[423.0,90.0,76.0,"hand","hand"]
}
const SKILL_LABELS = {"ember":"Skill 1","dash":"Skill 2","arc":"Skill 3","fire":"Skill 4",
	"ward":"Skill 5","nova":"Skill 6","meteor":"Skill 7"}
const SETTINGS_FILE = "user://records.cfg"
var audio = Soundstage.new()
var page = "title"
var back_to = "title"
var best = 0.0
var arena_best=0.0
var new_record=false
var stick_id=-99
var shot_starts={}
var charge_key=0
var aim_pointer=-99
var aim_skill=""
var aim_world=Vector2.ZERO
var aim_start=Vector2.ZERO
var stick_start=Vector2.ZERO
var analog=Vector2.ZERO
var pressed={}
var buttons={}
var hover=Vector2(-100,-100)
var started=false
var transitioning = 0.0
var move_vec=Vector2.ZERO
var pad = 0.0
var track=0.0
var map_open=false
var guide_seen=false
var start_ace=false
const ACE_ICONS={"bolt":1,"ember":2,"dash":3,"arc":4,"fire":5,"ward":6,"nova":7,"meteor":8}
const ACE_HELP=[
	["joystick","Đổi tướng · C","Chạm chân dung ĐỔI cạnh thanh máu. Hai tướng chung HP và MP, hồi chiêu riêng."],
	["bolt","Đánh thường · J","Giữ để đấm, đá rồi móc lên. Trúng cả ba đòn để nhận Ấn phượng."],
	["ember","Skill 1 · Hỏa quyền · F","Giữ 1,4 giây hoặc dùng Ấn phượng để bắn đủ lực ngay. 22 MP."],
	["dash","Skill 2 · Hỏa tốc · Space","Lướt qua địch, đốt đường chạy. Lướt hủy tụ lực mà không mất MP."],
	["arc","Skill 3 · Lốc xích viêm · I","Xoay người đá ba lượt. Kéo cần để di chuyển trong lúc xoay. 14 MP."],
	["fire","Skill 4 · Tam điểu · K","Ba chim lửa tìm mục tiêu, tự đổi hướng khi địch bị hạ. 18 MP."],
	["ward","Skill 5 · Phản hỏa · Q","Chặn đòn đầu trong 1,32 giây để phản công và hoàn 12 MP."],
	["nova","Skill 6 · Đại nhật · L","Giữ 1,95 giây, kéo chọn tâm rồi thả. Mặt trời rơi sau 0,72 giây. 45 MP."],
	["meteor","Skill 7 · Phượng giáng · U","Kéo chọn nơi đáp. Mỗi tầng cháy thêm 16 sát thương, tối đa 3 tầng. 36 MP."]]


func _ready():
	setup_paint()
	add_child(audio)
	var settings=ConfigFile.new()
	if settings.load(SETTINGS_FILE)==OK:
		audio.enabled=settings.get_value("settings","sound",true)
		shake_on=settings.get_value("settings","shake",true)
		weather=settings.get_value("settings","weather",true)
		best=settings.get_value("stats","best",0.0)
		arena_best=settings.get_value("stats","arena_best",0.0)
		guide_seen=settings.get_value("settings","guide",false)
	mobile = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	size=get_viewport_rect().size
	camera_step(0,true)
	set_process_input(true)

func save_settings():
	var settings=ConfigFile.new()
	settings.set_value("settings","sound",audio.enabled)
	settings.set_value("settings","shake",shake_on)
	settings.set_value("settings","weather",weather)
	settings.set_value("settings","guide",guide_seen)
	settings.set_value("stats","best",best)
	settings.set_value("stats","arena_best",arena_best)
	settings.save(SETTINGS_FILE)

func clean_input():
	b.cancel_charge()
	b.bolt_dir=Vector2.ZERO
	charge_key=0
	shot_starts.clear()
	stick_id=-99
	aim_pointer=-99
	aim_skill=""
	analog=Vector2.ZERO
	pressed.clear()
	move_vec=Vector2.ZERO
	b.queue=""

func switch_hero():
	if page!="game" or not b.ace.switch(b):
		if page=="game" and b.ace.switch_cd<=0: b.toast("Đợi hết động tác để đổi tướng",0.82)
		return
	# The walking finger keeps ownership. Release events from the previous
	# actor must not cast the new actor's skill or release a fresh charge.
	pressed.clear()
	shot_starts.clear()
	aim_pointer=-99
	aim_skill=""
	charge_key=0
	start_ace=b.ace.active

func begin(arena=false):
	b=Battle.new()
	if arena: b.arena_round()
	if start_ace: b.ace.active=true
	clean_input()
	page="game"
	new_record=false
	storm=0.0
	thunder=0.0
	transitioning=0.24
	camera_step(0.0,true)
	if not guide_seen:
		b.toast("Giữ Skill 1 và 6 để tụ lực  •  Chạm ĐỔI để đổi tướng" if b.ace.active else "Chạm ĐỔI để gọi Ace  •  Giữ Skill 1 để tụ lửa",3.4)
		guide_seen=true
		save_settings()

func change(cmd:String):
	clean_input()
	buttons.clear()
	if not started:
		started=true
		audio.enable(audio.enabled)
	audio.play("tap")
	match cmd:
		"start": begin(page in ["won","lost"] and b.wave>0)
		"arena": begin(true)
		"gift0","gift1":
			if b.state=="boon":
				if b.wave==1:
					if cmd=="gift0": b.opened=true
					else: b.drain=true
				elif cmd=="gift0": b.pace=1.4
				else: b.hp=b.MAX_HP
				b.arena_round()
				page="game"
				camera_step(0,true)
		"pause": page="pause"
		"continue": page="game"
		"help","options","map":
			back_to=page
			page=cmd
		"return": page=back_to
		"title":
			page="title"
			b.ace.active=start_ace
		"sound":
			audio.enable(not audio.enabled)
			save_settings()
		"shake":
			shake_on=not shake_on
			save_settings()
		"weather":
			weather=not weather
			save_settings()

func escape():
	match page:
		"game": change("pause")
		"pause": change("continue")
		"map","help","options": change("return")
		"won","lost": change("title")
		"title":
			if OS.has_feature("android"):
				get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		escape()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		if page=="game":
			change("pause")
		else:
			clean_input()

func skill_center(id:String) -> Vector2:
	var a=SLOTS[id]
	return size-Vector2(a[0]+edge,a[1]+pad)

func stick_home() -> Vector2:
	return Vector2(edge+115,size.y-127-pad)

func start_shot(id:int,key:String,p:Vector2):
	if pressed.find_key(key)!=null or (key=="ember" and charge_key!=0):
		return
	if key=="ember":
		if not b.begin_charge():
			return
	else:
		b.bolt_dir=Vector2.ZERO
		if not b.charge_held:
			b.press("bolt")
	shot_starts[id]=p
	pressed[id]=key

func pointer_down(id:int,p:Vector2):
	if size.y>size.x*1.12:
		return
	for name in buttons:
		if buttons[name].has_point(p):
			if name=="swap":
				switch_hero()
				return
			if name=="hero_pick":
				start_ace=not start_ace
				b.ace.active=start_ace
				return
			change(name)
			return
	if page!="game":
		return
	for key in SLOTS:
		if key=="use" and b.interaction()=="":
			continue
		if p.distance_to(skill_center(key)) < SLOTS[key][2]*0.54:
			if key in ["bolt","ember"]:
				start_shot(id,key,p)
				return
			if key in ["nova","meteor","dash"]:
				if aim_pointer!=-99:
					return
				if b.ace.active and key=="nova" and not b.ace.cast(b,key): return
				aim_pointer=id
				aim_skill=key
				aim_start=p
				var near=b.nearest(Battle.REACH+360.0,false)
				aim_world=near.p if near else b.pos+b.face*128.0
				if b.ace.active:
					aim_world=b.ace.default_point(b,320 if key=="meteor" else 345)
				if key=="dash":
					aim_world=b.pos+b.face*153.0
				pressed[id]=key
				return
			pressed[id]=key
			b.press(key)
			return
	if p.x<size.x*0.46 and stick_id==-99:
		stick_id=id
		stick_start=stick_home() if p.distance_to(stick_home())<92 else p.clamp(Vector2(73,144),size-Vector2(73,77))
		drag(id,p)
	elif p.x>=size.x*0.46:
		start_shot(id,"bolt",p)

func drag(id:int,p:Vector2):
	if shot_starts.has(id):
		var delta=p-shot_starts[id]
		var direction=delta.normalized() if delta.length()>13 else Vector2.ZERO
		if pressed.get(id)=="ember":
			b.charge_dir=direction
		else:
			b.bolt_dir=direction
	elif id==aim_pointer:
		if p.distance_to(aim_start)>12.0:
			var world=(p-origin)/zoom
			var limit=Battle.REACH+360.0 if aim_skill in ["nova","meteor"] else 153.0
			if b.ace.active and aim_skill!="dash":
				limit=345.0 if aim_skill=="nova" else 320.0
			if b.pos.distance_to(world)>limit:
				world=b.pos+b.pos.direction_to(world)*limit
			aim_world=b.map.slide(b.pos,world-b.pos) if b.wave else world.clamp(Vector2(68,79),Vector2(1276,685))
			if b.ace.active and aim_skill=="nova": b.ace.cursor=aim_world
	elif id==stick_id:
		var d=(p-stick_start)/56.0
		analog=d.limit_length(1.0) if d.length()>0.105 else Vector2.ZERO

func release(id:int,cancelled:bool=false):
	if shot_starts.has(id):
		if pressed.get(id)=="ember":
			if b.ace.active:
				if b.action=="fist":
					if cancelled: b.ace.cancel(b)
					else: b.ace.released=true
			elif cancelled:
				b.cancel_charge()
			else:
				b.charge_held=false
		shot_starts.erase(id)
	pressed.erase(id)
	if id==aim_pointer:
		var kind=aim_skill
		if b.ace.active and kind=="nova":
			if b.action=="sun":
				if cancelled: b.ace.cancel(b)
				else: b.ace.released=true
		elif not cancelled:
			if kind in ["nova","meteor"]:
				b.cast_world(kind,aim_world)
			elif kind=="dash":
				b.move_dash_to(aim_world)
		aim_pointer=-99
		aim_skill=""
	if id==stick_id:
		stick_id=-99
		analog=Vector2.ZERO

func _input(event):
	if event is InputEventKey and not event.echo:
		var k=event.keycode
		if not event.pressed:
			if k==charge_key:
				if b.ace.active and b.ace.charging(b): b.ace.released=true
				b.charge_held=false
				charge_key=0
			return
		if page=="boon" and k in [KEY_1,KEY_2]:
			change("gift0" if k==KEY_1 else "gift1")
		elif k in [KEY_ESCAPE,KEY_P]:
			escape()
		elif k==KEY_ENTER:
			if page in ["title","won","lost"]:
				change("start")
			elif page=="pause":
				change("continue")
			elif page in ["options","help","map"]:
				change("return")
		elif k==KEY_M and page in ["game","map"]:
			change("map" if page=="game" else "return")
		elif page=="game" and k in [KEY_C,KEY_TAB]:
			switch_hero()
		elif page=="game" and b.ace.active and k in [KEY_L,KEY_6]:
			if charge_key==0 and b.ace.cast(b,"nova"): charge_key=k
		elif page=="game" and k in [KEY_F,KEY_1]:
			if pressed.find_key("ember")==null and charge_key==0 and b.begin_charge():
				charge_key=k
		elif page=="game" and KEYMAP.has(k):
			if k==KEY_J:
				b.bolt_dir=Vector2.ZERO
			b.press(KEYMAP[k])
	elif event is InputEventScreenTouch:
		mobile=true
		if event.pressed:
			pointer_down(event.index,event.position)
		else:
			release(event.index,event.canceled)
	elif event is InputEventScreenDrag:
		drag(event.index,event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			pointer_down(-1,event.position)
		else:
			release(-1)
	elif event is InputEventMouseMotion:
		hover=event.position
		drag(-1,event.position)

func keyboard_dir() -> Vector2:
	var dx=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var dy=int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(dx,dy).normalized()

func _physics_process(dt):
	if page!="game" or size.y>size.x*1.12:
		return
	move_vec=(analog+keyboard_dir()).limit_length()
	b.tick(dt,move_vec,pressed.find_key("bolt")!=null or Input.is_key_pressed(KEY_J))
	for s in b.sounds:
		audio.play(s)
	b.sounds.clear()
	camera_step(dt)
	if b.state!="playing":
		clean_input()
		page=b.state
		var record=arena_best if b.wave else best
		if page=="won" and (record<=0 or b.ticks<record):
			if b.wave: arena_best=b.ticks
			else: best=b.ticks
			new_record=true
			save_settings()

func _process(dt):
	size=get_viewport_rect().size
	t+=dt
	transitioning=maxf(0,transitioning-dt)
	edge=23 if size.x<1280 else 42
	pad=6 if mobile else 0
	if OS.has_feature("android"):
		var safe=DisplayServer.get_display_safe_area()
		var phys=DisplayServer.screen_get_size()
		if safe.size.x>0 and phys.x>0:
			edge=maxf(edge, maxf(safe.position.x,phys.x-safe.end.x)*size.x/phys.x+10)
			pad=maxf(pad, (phys.y-safe.end.y)*size.y/phys.y)
	queue_redraw()

func fmt(value:float) -> String:
	return "%02d:%02d" % [int(value)/60,int(value)%60]

func frame(box:Rect2,bg:Color,stroke:Color,corner:int=9,width:float=1.6):
	var p=box.position
	var q=box.end
	var points=PackedVector2Array([p+Vector2(corner,0),Vector2(q.x-corner,p.y),Vector2(q.x,p.y+corner),q-Vector2(0,corner),q-Vector2(corner,0),Vector2(p.x+corner,q.y),Vector2(p.x,q.y-corner),p+Vector2(0,corner)])
	draw_colored_polygon(points,bg)
	if width>0:
		points.append(points[0])
		draw_polyline(points,stroke,width,true)

func panel(p:Vector2,wh:Vector2):
	var box=Rect2(p-wh/2.0,wh)
	frame(Rect2(box.position+Vector2(0,6),wh),Color("020410ac"),Color("050612"),20,3)
	frame(box,Color("0e1528f8"),Color("8f5e36"),20,3)
	frame(box.grow(-5),Color("131b30eb"),Color("e3b779"),17,1.3)
	for f in [-1,1]:
		for g in [-1,1]:
			var pos=p+Vector2(f,g)*(wh/2.0-Vector2(17,17))
			diamond(pos,5,GOLD)
			diamond(pos,2,Color("b43426"))

func button(id:String,title:String,p:Vector2,w:float=277,h:float=58,major:bool=false):
	var bounds=Rect2(p-Vector2(w,h)*0.5,Vector2(w,h))
	buttons[id]=bounds
	var over=not mobile and bounds.has_point(hover)
	var col=Color("bf4322") if major else Color("222e46")
	if over:
		col=col.lightened(0.15)
	frame(Rect2(bounds.position+Vector2(0,4),bounds.size),Color("110d1a"),Color("0a0a14"),10,3)
	frame(bounds,col,Color("ffcd71") if major else Color("b59565"),10,2.4)
	frame(bounds.grow(-4),Color(0.18,0.01,0.12,0.2),Color("e78f4b") if major else Color("52617b"),7,1)
	if major:
		draw_line(p+Vector2(-w*0.5+12,-h*0.5+2),p+Vector2(w*0.5-12,-h*0.5+2),CREAM,1.6)
		for i in [-1,1]:
			diamond(p+Vector2(i*(w*0.5-24),0),6,GOLD)
			diamond(p+Vector2(i*(w*0.5-24),0),3,Color("7d2022"))
	text_at(title,p,23 if major else 19,CREAM if major else Color("f6e7c6"),0,FONT,3)

func separator(p:Vector2,w:float):
	for i in [-1,1]:
		draw_line(p+Vector2(11*i,0),p+Vector2(w*i,0),Color("c29154"),1.7)
		diamond(p+Vector2(w*i,0),3,Color("ffd380"))
	diamond(p,6,GOLD)
	diamond(p,3,Color("b93322"))

func cover():
	var w=maxf(size.x,size.y*16.0/9)
	var wh=Vector2(w,w*9.0/16)
	draw_texture_rect(ACE_COVER if start_ace else COVER,Rect2(Vector2(size.x-w,(size.y-wh.y)*0.34),wh),false)
	var x=maxf(274,size.x*0.252)
	aura(Vector2(x,0.46*size.y),725,Color(0.014,0.026,0.09,0.67),1.35)
	for i in 44:
		var p=Vector2(fposmod(i*185.4+16*sin(i*4+t*0.57),size.x),fposmod(i*67.75-t*(5+i%16),size.y))
		var c=Color("ffb556") if i%3 else BLUE
		var a=0.61+0.36*sin(t*1.4+i*2)
		aura(p,17,fade(c,a*0.49))
		diamond(p,1.4+i%2,fade(c,a))
	var y=size.y*0.46
	icon("wings",Vector2(x,y-162),168)
	text_at("HỒNG LIÊN",Vector2(x,y-87),77,Color("fff0c1"),0,TITLE,9)
	separator(Vector2(x,y-26),168)
	text_at("R Ừ N G   C Ổ   N G Ữ",Vector2(x,y+7),21,GOLD,0,FONT,5)
	button("start","VÀO RỪNG",Vector2(x,y+105),290,65,true)
	button("arena","ĐẤU TRƯỜNG",Vector2(x,y+173),290,54)
	button("help","Hướng dẫn",Vector2(x,y+235),220,44)
	if best>0 or arena_best>0:
		var records=[]
		if best>0: records.append("Rừng "+fmt(best))
		if arena_best>0: records.append("Đấu trường "+fmt(arena_best))
		text_at("   •   ".join(records),Vector2(x,y+278),17,CREAM)
	var pick=Vector2(size.x-edge-147,size.y-55)
	frame(Rect2(pick-Vector2(141,36),Vector2(282,72)),Color("111526ed"),GOLD,14,2)
	if start_ace: AceArt.icon(self,0,pick+Vector2(-100,0),60)
	else: icon("portrait",pick+Vector2(-100,0),60)
	text_at("Ace" if start_ace else "Megumin",pick+Vector2(-58,-11),22,GOLD,-1)
	text_at("Chạm để đổi tướng",pick+Vector2(-58,13),15,CREAM,-1)
	buttons.hero_pick=Rect2(pick-Vector2(141,36),Vector2(282,72))
	icon("gear",Vector2(size.x-edge-32,49),57)
	buttons.options=Rect2(size.x-edge-64,15,66,70)

func hud_meter(p:Vector2,width:float,height:float,ratio:float,a:Color,c:Color,value:String):
	var rect=Rect2(p,Vector2(width,height))
	frame(rect.grow(3),Color("26182b"),Color("ba8c54"),6,1.8)
	if ratio>0.026:
		var r=Rect2(p,Vector2(maxf(8,width*ratio),height))
		frame(r,a,a,4,0)
		draw_rect(Rect2(p+Vector2(3,1),Vector2(r.size.x-6,height*0.38)),c)
		draw_line(p+Vector2(5,2),p+Vector2(r.size.x-4,2),fade(WHITE,0.42),1)
		for i in range(1,5):
			var loc=p.x+width*i/5.0
			draw_line(Vector2(loc,p.y+1),Vector2(loc,p.y+height-1),Color(0.15,0.02,0.05,0.39),1.6)
	text_at(value,rect.get_center(),14,WHITE,0,FONT,3)


func spell_icon(id:String,p:Vector2,w:float,lit:bool,ready:bool):
	var data=SLOTS[id]
	var tint=WHITE if ready else Color("89839c")
	if b.ace.active and ACE_ICONS.has(id):
		AceArt.icon(self,ACE_ICONS[id],p,w*0.90,tint)
		if lit: draw_arc(p,w*0.43,0,TAU,48,BLUE,2.6)
		return
	if id=="ward":
		draw_circle(p,w*0.46,Color("dab477"))
		draw_circle(p,w*0.43,Color("19375c"))
		icon("ward",p,w*0.81,tint)
		return
	icon(data[4] if lit else data[3],p,w,tint)
	if id not in ["ember","meteor","arc"]:
		return
	draw_circle(p,0.331*w,Color("351526"))
	if id=="meteor":
		for i in 3:
			var offset=[Vector2(-0.14,0.05),Vector2(0.125,0.025),Vector2(-0.015,0.18)][i]
			fire_stone(p+offset*w,1.93,w*(0.45 if i==2 else 0.32),1,i,tint)
		screen_transform()
	elif id=="ember":
		Art.flame(self,2,1,p,w*0.60,tint)
	else:
		Art.flame(self,3,2,p+Vector2(0,w*0.23),w*0.54,tint)

func skill(id:String):
	var data=SLOTS[id]
	var center=skill_center(id)
	var w=data[2]
	var held_key="nova" if charge_key in [KEY_6,KEY_L] else "ember"
	var touched=pressed.find_key(id)!=null or (id==held_key and charge_key!=0)
	var charging=id=="ember" and b.action=="ember" and not b.fired
	if b.ace.active:
		charging=b.ace.charging(b) and Battle.Ace.MOVES.get(id,"")==b.action
	var price=Battle.Ace.COST if b.ace.active else Battle.COST
	var cooldowns=Battle.Ace.CD if b.ace.active else Battle.COOLDOWN
	var cd=0.0 if id=="bolt" else b.cooldown.get(id,0.0)
	var can_pay=charging or b.mp>=price.get(id,0)
	var ready=cd<=0 and can_pay
	var lit=touched or charging or (ready and id=="nova")
	if ready and id=="nova":
		aura(center,w*1.48,Color(1,0.48,0.08,0.36+sin(t*3)*0.09))
	if touched:
		w*=0.93
	var r=w*0.433
	draw_circle(center+Vector2(0,3),r+1,Color(0.02,0.02,0.06,0.49))
	spell_icon(id,center,w,lit,ready)
	if charging:
		draw_arc(center,r+4,-PI/2,-PI/2+TAU*(b.ace.charge if b.ace.active else b.charge),52,CREAM,3.6,true)
	if touched and id in ["ember","bolt"]:
		var dir=b.charge_dir if id=="ember" else b.bolt_dir
		if dir!=Vector2.ZERO:
			pointer(center+dir*(r+8),dir.angle(),GOLD)
	if not ready:
		draw_circle(center,r-2,Color(0.04,0.05,0.13,0.55))
		if cd>0:
			draw_arc(center,r-1,-PI*0.5,-PI*0.5+TAU*(1-cd/cooldowns[id]),48,GOLD,3.3)
			text_at("%.1f" % cd,center,23,CREAM)
		else:
			text_at(str(price[id])+" MP",center,16,BLUE)
	if SKILL_LABELS.has(id) or id=="bolt":
		var label=SKILL_LABELS.get(id,"Đánh thường")
		var p=center+Vector2(0,r-1)
		var half=56 if id=="bolt" else 34
		var rim=GOLD if lit else Color("c09356")
		frame(Rect2(p-Vector2(half,11),Vector2(half*2,22)),Color("381820") if id=="bolt" else Color("161426"),rim,5,1.6)
		text_at(label,p,14,CREAM)
	if id=="use":
		text_at("Mở rương" if b.interaction()=="chest" else "Hồi phục",center-Vector2(0,53),17,GOLD)

func hud():
	var p=Vector2(edge,17)
	frame(Rect2(p+Vector2(40,1),Vector2(244,87)),Color("0b1021ce"),Color("987347"),11,1.5)
	if b.ace.active: AceArt.icon(self,0,p+Vector2(43,45),88)
	else: icon("portrait",p+Vector2(43,45),92)
	text_at("Ace" if b.ace.active else "Megumin",p+Vector2(98,16),20,CREAM,-1,TITLE,3)
	var tag=p+Vector2(338,36)
	var free=b.ace.switch_ok(b)
	draw_circle(tag,39,INK)
	draw_arc(tag,39,0,TAU,48,GOLD if free else Color("857765"),2.2)
	if b.ace.active: icon("portrait",tag,70)
	else: AceArt.icon(self,0,tag,72)
	if not free:
		draw_circle(tag,37,Color("110f259c"))
		draw_arc(tag,38,-PI/2,-PI/2+TAU*(1-b.ace.switch_cd/0.56),44,BLUE,2.3)
	frame(Rect2(tag+Vector2(-34,27),Vector2(68,24)),Color("103038"),BLUE if free else GOLD,6,1.5)
	text_at("ĐỔI",tag+Vector2(0,39),15,CREAM)
	buttons.swap=Rect2(tag-Vector2(43,43),Vector2(86,98))
	if b.ace.active:
		var hot=b.ace.overdrive>0
		var level=b.ace.overdrive/6 if hot else b.ace.heat/100
		var col=BLUE if hot else Color("ff883f")
		frame(Rect2(p+Vector2(96,89),Vector2(178,18)),Color("171321ed"),col,4,1)
		draw_rect(Rect2(p+Vector2(98,91),Vector2(174*level,14)),fade(col,0.8))
		text_at("LAM HỎA  %.1fs"%b.ace.overdrive if hot else "NHIỆT  %d%%"%int(b.ace.heat),p+Vector2(185,98),13,WHITE,0,FONT,3)
	if b.opened:
		text_at("+25%",p+Vector2(268,17),15,GOLD,1)
	hud_meter(p+Vector2(97,35),177,17,b.hp/float(Battle.MAX_HP),Color("a31c36"),Color("ee4946"),"%d / %d" % [b.hp,Battle.MAX_HP])
	hud_meter(p+Vector2(97,63),158,14,b.mp/100.0,Color("1541ae"),Color("419df6"),"%d / 100" % int(b.mp))
	var rx=size.x-edge
	icon("pause",Vector2(rx-28,47),56)
	buttons.pause=Rect2(rx-60,9,73,77)
	var objective="Diệt quái   %d/5" % mini(5,b.killed)
	if b.phase>0:
		objective="Hạ hộ vệ" if b.heart==Vector2.ZERO else "Nhặt lõi"
	if b.wave: objective="Đợt %d/3   •   %d/10"%[b.wave,b.killed]
	var q=Vector2(rx-271,22)
	frame(Rect2(q,Vector2(198,50)),Color("101525df"),Color("c39757"),9,1.6)
	diamond(q+Vector2(24,25),12,GOLD)
	diamond(q+Vector2(24,25),9,Color("5a3127"))
	pointer(q+Vector2(24,25),b.pos.direction_to(b.assist).angle(),CREAM)
	text_at(objective,q+Vector2(46,25),18,CREAM,-1)
	buttons.map=Rect2(q-Vector2(4,7),Vector2(207,65))
	if b.boss and b.boss.hp>0:
		text_at("Lân Vương" if b.wave else "Hộ vệ thạch anh",Vector2(size.x*0.5,32),23,CREAM,0,TITLE,5)
		hud_meter(Vector2(size.x*0.5-155,55),310,18,float(b.boss.hp)/b.boss.maxhp,Color("7834aa"),Color("c379e5"),str(b.boss.hp)+" / "+str(b.boss.maxhp))
		for sign_ in [-1,1]:
			diamond(Vector2(size.x*0.5+sign_*162,64),8,GOLD)
			diamond(Vector2(size.x*0.5+sign_*162,64),5,BLUE)
	if b.combo>=2 and b.combo_time>0:
		text_at("×%d" % b.combo,p+Vector2(13,128),36,GOLD,-1,TITLE)
		text_at("LIÊN KÍCH",p+Vector2(14,159),14,CREAM,-1)
		draw_rect(Rect2(p+Vector2(14,173),Vector2(b.combo_time/2.25*81,3)),GOLD)
	var dest=b.focus_point()
	var hud_target=origin+dest*zoom
	if not Rect2(27,88,size.x-54,size.y-135).has_point(hud_target) and b.hp>0:
		var here=origin+b.pos*zoom
		var dir=b.pos.direction_to(b.assist)
		var loc=(here+dir*(128+4*sin(t*5))).clamp(Vector2(32,125),size-Vector2(32,60))
		aura(loc,64,Color(0.23,0.07,0.05,0.45))
		pointer(loc,dir.angle(),GOLD)
	var home=stick_home() if stick_id==-99 else stick_start
	icon("joystick",home,173,fade(WHITE,0.86 if stick_id!=-99 else 0.70))
	icon("knob",home+move_vec*50,73,fade(WHITE,0.93))
	for name in SLOTS:
		if name!="use" or b.interaction()!="":
			skill(name)
	if b.ace.active and b.ace.feather>0 and b.cooldown.ember<=0:
		var hot=skill_center("ember")
		draw_arc(hot,48,-PI/2,-PI/2+TAU*b.ace.feather/5.2,48,BLUE,3,true)
		text_at("ẤN PHƯỢNG",hot-Vector2(0,57),15,BLUE)
	if aim_pointer!=-99 and not (b.ace.active and aim_skill=="nova"):
		var c=Color("ffb749") if aim_skill in ["nova","meteor"] else Color("8eeaff")
		var screen=origin+aim_world*zoom
		var caption="THẢ ĐỂ LƯỚT"
		if b.ace.active and aim_skill=="meteor":
			caption="THẢ ĐỂ PHƯỢNG GIÁNG"
			if b.map.blocked(aim_world): screen=origin+b.map.slide(b.pos,aim_world-b.pos)*zoom
			AceArt.mark(self,screen,Battle.Ace.DIVE_RADIUS*zoom,0.22,0.9)
			AceArt.effect(self,5,2,screen-Vector2(0,29),118,0.89)
		elif aim_skill=="meteor":
			caption="THẢ ĐỂ GỌI MƯA THIÊN THẠCH"
			for i in 6:
				var point=origin+b.mark_position(aim_world,i)*zoom
				draw_circle(point,Battle.MARK_RADIUS*zoom,Color(1,0.15,0.06,0.10))
				draw_arc(point,Battle.MARK_RADIUS*zoom,0,TAU,40,Color("ff714acc"),2.15)
			diamond(screen,7,CREAM)
		else:
			var radius=(246.0 if aim_skill=="nova" else 18.0)*zoom
			draw_circle(screen,radius,Color(c,0.10))
			draw_arc(screen,radius,0,TAU,64,c,3.2)
			if aim_skill=="nova":
				caption="THẢ ĐỂ DÙNG EXPLOSION"
				magic(10,4,screen,228*zoom,0.58)
			else:
				draw_dashed_line(origin+b.pos*zoom,screen,Color(c,0.72),2.5,9)
				if b.ace.active: AceArt.icon(self,3,screen,41)
				else: icon("flash",screen,42,c)
		text_at(caption,Vector2(size.x*0.5,size.y-98-pad),17,c,0,FONT,3)
	if b.notice_t>0:
		var hero_y=origin.y+b.pos.y*zoom
		var notice_y=108.0 if b.boss and hero_y>size.y*0.42 else size.y-63-pad
		text_at(b.notice,Vector2(size.x*0.5,notice_y),23,fade(GOLD,minf(1,b.notice_t*2)),0,TITLE,5)
	elif b.message_t>0:
		var loc=Vector2(size.x*0.5,size.y-54-pad)
		var w=FONT.get_string_size(b.message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+40
		frame(Rect2(loc-Vector2(w*0.5,21),Vector2(w,42)),Color("0d1422dc"),Color("997343"),10,1.3)
		text_at(b.message,loc,17,CREAM)

func map_panel(center:Vector2):
	panel(center,Vector2(814,583))
	text_at("Đấu trường" if b.wave else "Rừng Cổ Ngữ",center-Vector2(0,248),33,CREAM,0,TITLE)
	var s=Vector2(688,387)
	var p=center-s*0.5-Vector2(0,18)
	draw_rect(Rect2(p-Vector2(2,2),s+Vector2(4,4)),GOLD)
	draw_texture_rect(ARENA_BG if b.wave else LAND,Rect2(p,s),false,Color("c0cacf"))
	var factor=s.x/Forest.SIZE.x
	var here=p+b.pos*factor
	for e in b.enemies:
		if e.hp>0:
			var loc=p+e.p*factor
			diamond(loc,10,INK)
			diamond(loc,7,Color("ff5a48") if e.kind!=2 else Color("cf9bff"))
	if b.heart!=Vector2.ZERO:
		icon("core",p+b.heart*factor,35)
	if not b.wave: icon("altar",p+Forest.SHRINE*factor,34)
	if not b.wave: icon("open" if b.opened else "chest",p+Forest.CHEST*factor,25)
	draw_circle(here,10,INK)
	draw_circle(here,7,BLUE)
	draw_arc(here,13+sin(t*3)*2,0,TAU,24,BLUE,2.1)
	text_at("Bạn",here-Vector2(0,24),17,CREAM)
	text_at("Chấm xanh là vị trí của bạn. Kim cương đánh dấu quái.",center+Vector2(0,202),17,CREAM)
	button("return","Quay lại",center+Vector2(0,250),195,48,true)


func modal():
	draw_rect(Rect2(Vector2.ZERO,size),Color("070a19b4"))
	var c=size*0.5
	if page=="map":
		map_panel(c)
		return
	if page=="help":
		panel(c,Vector2(770,571))
		text_at("Ace  •  Quyền sư lửa" if b.ace.active else "Sổ tay pháp sư",c-Vector2(0,231),36,GOLD,0,TITLE)
		separator(c-Vector2(0,192),195)
		var help = [
			["joystick","Di chuyển","Kéo bên trái hoặc dùng WASD. Hạ 5 quái, đánh bại hộ vệ rồi nhặt lõi."],
			["bolt","Đánh thường · J","Giữ để bắn liên tục, kéo để đổi hướng. Trúng đích hồi 4 MP."],
			["ember","Skill 1 · Tụ lửa · F","Giữ để tụ, kéo để ngắm, thả để bắn. Tụ càng lâu nổ càng lớn. 32 MP."],
			["dash","Skill 2 · Lướt · Space","Chạm để né hoặc kéo tới điểm muốn lướt. Có thể hủy tụ lửa."],
			["arc","Skill 3 · Hỏa liên · I","Gây một loạt vụ nổ hình quạt ở phía trước. 14 MP."],
			["fire","Skill 4 · Cầu lửa · K","Bắn nhanh một quả cầu tự đuổi theo mục tiêu rồi nổ. 24 MP."],
			["ward","Skill 5 · Khiên · Q","Hấp thụ 95 sát thương trong 4,8 giây. 20 MP."],
			["nova","Skill 6 · Explosion · L","Kéo chọn tâm của một vụ nổ lớn. Sau đó nhân vật kiệt sức. 72 MP."],
			["meteor","Skill 7 · Mưa thiên thạch · U","Kéo chọn vùng mưa. Mỗi vòng đỏ báo trước một điểm rơi. 50 MP."]
		]
		if b.ace.active: help=ACE_HELP.duplicate(true)
		if b.wave: help[0][2]="Vượt 3 đợt, chọn ấn sau mỗi đợt và đánh bại Lân Vương."
		for i in help.size():
			var q=c+Vector2(-329,-164+i*44)
			if i==0:
				icon("joystick",q,41)
			else:
				spell_icon(help[i][0],q,41,false,true)
			text_at(help[i][1],q+Vector2(36,-9),16,GOLD,-1)
			text_at(help[i][2],q+Vector2(36,10),15,CREAM,-1)
		if b.ace.active:
			text_at("Đốt địch để tích nhiệt. Đầy thanh sẽ vào Lam hỏa trong 6 giây, tăng 25% sát thương.",c+Vector2(0,205),14,BLUE)
		button("return","Đã hiểu",c+Vector2(0,248),212,44,true)
		return
	if page=="boon":
		panel(c,Vector2(680,380))
		text_at("Qua đợt %d   •   Chọn một ấn"%b.wave,c-Vector2(0,122),32,GOLD,0,TITLE)
		button("gift0","Hỏa ấn   •   +25% sát thương" if b.wave==1 else "Phong ấn   •   Hồi chiêu nhanh 40%",c-Vector2(0,33),520,67,true)
		button("gift1","Huyết ấn   •   Mỗi 4 lần trúng hồi 5 HP" if b.wave==1 else "Sinh ấn   •   Hồi đầy máu",c+Vector2(0,59),520,67)
		text_at("Hồi đầy MP khi vào đợt tiếp theo",c+Vector2(0,133),17,BLUE)
		return
	panel(c,Vector2(488,487))
	var heading={"pause":"Tạm dừng","options":"Cài đặt","won":"Chiến thắng","lost":"Thất bại"}[page]
	text_at(heading,c-Vector2(0,175),40,GOLD,0,TITLE)
	separator(c-Vector2(0,128),157)
	if page=="pause":
		button("continue","Tiếp tục",c-Vector2(0,73),279,55,true)
		button("map","Bản đồ",c-Vector2(0,6),276,49)
		button("help","Hướng dẫn",c+Vector2(0,56),276,49)
		button("options","Cài đặt",c+Vector2(0,118),276,49)
		button("title","Về màn hình chính",c+Vector2(0,180),276,49)
	elif page=="options":
		var opts=[["sound","Âm thanh",audio.enabled],["shake","Rung màn hình",shake_on],["weather","Mưa giông",weather]]
		for i in opts.size():
			var entry=opts[i]
			button(entry[0],entry[1]+"     "+("BẬT" if entry[2] else "TẮT"),c+Vector2(0,-65+i*71),335,55)
		button("return","Quay lại",c+Vector2(0,168),247,55,true)
	else:
		var won=page=="won"
		if won:
			icon("core",c-Vector2(0,74),69)
		elif b.ace.active:
			AceArt.icon(self,0,c-Vector2(0,74),73)
		else:
			icon("portrait",c-Vector2(0,74),73)
		text_at(("Kỷ lục mới!" if new_record else "Đã hạ Lân Vương" if b.wave else "Đã thu hồi Lõi thạch anh") if won else "Hãy né khi vòng đỏ sắp khép kín",c-Vector2(0,9),20,BLUE if won else CREAM)
		text_at("%s    •    %d/%d quái    •    %d liên kích" % [fmt(b.ticks),b.killed,10 if b.wave else 6,b.best_combo],c+Vector2(0,36),18,CREAM)
		button("start","Chơi lại",c+Vector2(0,110),270,59,true)
		button("title","Màn hình chính",c+Vector2(0,179),268,50)

func _draw():
	buttons.clear()
	if size.y>size.x*1.12:
		draw_rect(Rect2(Vector2.ZERO,size),INK)
		if b.ace.active: AceArt.icon(self,0,size/2-Vector2(0,87),128)
		else: icon("portrait",size/2-Vector2(0,87),128)
		text_at("Xoay ngang điện thoại để chơi",size/2+Vector2(0,36),34,GOLD)
		return
	if page=="title" or (page in ["options","help"] and back_to=="title"):
		cover()
	else:
		paint_game()
		hud()
	if page not in ["title","game"]:
		buttons.clear()
		modal()
	if transitioning>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.03,0.12,transitioning*3.5))

