extends "res://scripts/view.gd"
const PORTRAIT_READY = preload("res://assets/sliced/megumin_expression_portraits/confident.png")
const PORTRAIT_CAST = preload("res://assets/sliced/megumin_expression_portraits/charged.png")
const PORTRAIT_TIRED = preload("res://assets/sliced/megumin_expression_portraits/tired.png")
const PORTRAIT_HURT = preload("res://assets/sliced/megumin_expression_portraits/sad.png")
const POTION_HP = preload("res://assets/sliced/inventory_chests_items_cat_and_results/hp_potion.png")
const POTION_MP = preload("res://assets/sliced/inventory_chests_items_cat_and_results/mana_potion.png")
const SKILL_METEOR_ICON = preload("res://assets/sliced/fantasy_rpg_ui_hud_and_skill_icons/skill_icon_3.png")
const METER_FRAME = preload("res://assets/sliced/fantasy_rpg_ui_hud_and_skill_icons/meter_empty.png")
const Soundstage = preload("res://scripts/audio.gd")
const KEYMAP = {KEY_J:"bolt",KEY_K:"fire",KEY_Q:"ward",KEY_L:"nova",KEY_SPACE:"dash",KEY_E:"use"}
const SLOTS = {
	"bolt":[98.0,104.0,92.0,"staff","active","Giữ"],
	"dash":[206.0,104.0,82.0,"dash","flash","Space"],
	"fire":[98.0,205.0,82.0,"fireball","flare","K"],
	"meteor":[206.0,205.0,82.0,"nova","nova","I"],
	"nova":[98.0,306.0,94.0,"ult","nova","L"],
	"ward":[206.0,306.0,82.0,"ward","ward","Q"],
	"orb":[300.0,205.0,82.0,"core","core","U"],
	"barrage":[300.0,306.0,82.0,"flare","flare","F"],
	"use":[300.0,104.0,73.0,"hand","hand","E"]
}
const SKILL_NAMES = {"bolt":"Đạn phép","meteor":"Mưa thiên thạch","fire":"Hỏa cầu","ward":"Khiên",
	"dash":"Lướt","nova":"Explosion","orb":"Cầu lửa tích lực","barrage":"Skill 1 · Bắn dải"}
const SKILL_ORDER = ["bolt","dash","fire","meteor","nova","ward","orb","barrage"]
const CHARGE_KEYS = {KEY_U:"orb",KEY_L:"nova",KEY_I:"meteor"}
const SETTINGS_FILE = "user://records.cfg"
var audio = Soundstage.new()
var page = "title"
var back_to = "title"
var best = 0.0
var new_record=false
var stick_id=-99
var aim_pointer=-99
var aim_skill=""
var aim_world=Vector2.ZERO
var aim_start=Vector2.ZERO
var aim_stick=Vector2.ZERO
var aim_charge=0.0
var skill_order=SKILL_ORDER.duplicate()
var selected_skill=""
var inventory_notice=""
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

func _ready():
	setup_paint()
	add_child(audio)
	var settings=ConfigFile.new()
	if settings.load(SETTINGS_FILE)==OK:
		audio.enabled=settings.get_value("settings","sound",true)
		shake_on=settings.get_value("settings","shake",true)
		weather=settings.get_value("settings","weather",true)
		best=settings.get_value("stats","best",0.0)
		guide_seen=settings.get_value("settings","guide",false)
		var order = settings.get_value("settings","skill_order",[])
		if order is Array:
			var restored = []
			for slot in order:
				var key = "meteor" if slot=="arc" else slot
				if key in SKILL_ORDER and key not in restored:
					restored.append(key)
			for key in SKILL_ORDER:
				if key not in restored:
					restored.append(key)
			skill_order=restored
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
	settings.set_value("settings","skill_order",skill_order)
	settings.set_value("stats","best",best)
	settings.save(SETTINGS_FILE)

func clean_input():
	stick_id=-99
	aim_pointer=-99
	aim_skill=""
	aim_charge=0.0
	aim_stick=Vector2.ZERO
	analog=Vector2.ZERO
	pressed.clear()
	move_vec=Vector2.ZERO
	b.queue=""

func begin():
	b=Battle.new()
	clean_input()
	page="game"
	new_record=false
	storm=0.0
	thunder=0.0
	transitioning=0.24
	camera_step(0.0,true)
	if not guide_seen:
		b.toast("Giữ nút gậy phép để tự bắn",3.4)
		guide_seen=true
		save_settings()

func change(cmd:String):
	if page=="skills" and cmd.begins_with("slot/"):
		var choice = cmd.trim_prefix("slot/")
		if selected_skill.is_empty():
			selected_skill = choice
		else:
			var from_index = skill_order.find(selected_skill)
			var to_index = skill_order.find(choice)
			skill_order[from_index] = choice
			skill_order[to_index] = selected_skill
			selected_skill = ""
			save_settings()
		return
	selected_skill = ""
	clean_input()
	buttons.clear()
	if not started:
		started=true
		audio.enable(audio.enabled)
	audio.play("tap")
	match cmd:
		"start": begin()
		"pause": page="pause"
		"continue": page="game"
		"help","options","map","skills","stats","inventory":
			inventory_notice=""
			back_to=page
			page=cmd
		"potion_hp","potion_mp":
			if page=="inventory":
				var red_flask = cmd=="potion_hp"
				if b.use_potion(red_flask):
					inventory_notice = "Đã dùng bình HP" if red_flask else "Đã dùng bình MP"
					audio.play("pickup")
				else:
					inventory_notice = "Đã đầy hoặc hết bình"
		"return":
			if page=="stats":
				page="skills"
				back_to="pause"
			else:
				page=back_to
		"title": page="title"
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
		"map","help","options","skills","stats","inventory": change("return")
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
	var index = skill_order.find(id)
	var a=SLOTS[SKILL_ORDER[index] if index>=0 else id]
	return size-Vector2(a[0]+edge,a[1]+pad)

func stick_home() -> Vector2:
	return Vector2(edge+115,size.y-127-pad)

func pointer_down(id:int,p:Vector2):
	if size.y>size.x*1.12:
		return
	for name in buttons:
		if buttons[name].has_point(p):
			change(name)
			return
	if page!="game":
		return
	for key in SLOTS:
		if key=="use" and b.interaction()=="":
			continue
		if p.distance_to(skill_center(key)) < SLOTS[key][2]*0.54:
			if key in ["nova","meteor","dash","orb","barrage"]:
				if aim_pointer!=-99:
					return
				aim_pointer=id
				aim_skill=key
				aim_start=p
				aim_charge=0.0
				aim_stick=Vector2.ZERO
				update_aim()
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
		pressed[id]="bolt"
		b.press("bolt")

func update_aim():
	var limit = Battle.BARRAGE_LENGTH if aim_skill=="barrage" else b.aim_range(aim_skill)
	var offset = aim_stick*limit
	if aim_stick.is_zero_approx():
		offset=b.face*limit
		if aim_skill in Battle.GROUND_CASTS:
			var enemy: Dictionary = b.nearest(limit,false)
			offset=enemy.p-b.pos if enemy else b.face*limit*0.45
	aim_world=(b.pos+offset).clamp(Vector2(68,79),Vector2(1276,685))

func drag(id:int,p:Vector2):
	if id==aim_pointer:
		var delta = p-aim_start
		aim_stick=delta.limit_length(90.0)/90.0 if delta.length()>12.0 else Vector2.ZERO
		update_aim()
	elif id==stick_id:
		var d=(p-stick_start)/56.0
		var strength = clampf((d.length()-0.12)/0.88,0.0,1.0)
		analog=d.normalized()*strength

func release(id:int, canceled:bool=false):
	pressed.erase(id)
	if id==aim_pointer:
		var kind=aim_skill
		if not canceled and (kind in Battle.GROUND_CASTS or kind=="orb"):
			b.cast_world(kind,aim_world,aim_charge)
		elif not canceled and kind=="dash":
			b.move_dash_to(aim_world)
		aim_pointer=-99
		aim_skill=""
		aim_charge=0.0
	if id==stick_id:
		stick_id=-99
		analog=Vector2.ZERO

func _input(event):
	if event is InputEventKey and CHARGE_KEYS.has(event.keycode):
		var spell: String = CHARGE_KEYS[event.keycode]
		if page=="game" and event.pressed and not event.echo and aim_pointer==-99:
			aim_pointer=-2
			aim_skill=spell
			aim_charge=0.0
			aim_stick=Vector2.ZERO
			update_aim()
		elif not event.pressed and aim_pointer==-2 and aim_skill==spell:
			aim_stick=Vector2.ZERO
			update_aim()
			release(-2)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k=event.keycode
		if k in [KEY_ESCAPE,KEY_P]:
			escape()
		elif k==KEY_ENTER:
			if page in ["title","won","lost"]:
				change("start")
			elif page=="pause":
				change("continue")
			elif page in ["options","help","map","skills","stats","inventory"]:
				change("return")
		elif k==KEY_M and page in ["game","map"]:
			change("map" if page=="game" else "return")
		elif page=="game" and k==KEY_F:
			b.press("barrage")
		elif page=="game" and KEYMAP.has(k):
			b.press(KEYMAP[k])
	elif event is InputEventScreenTouch:
		mobile=true
		if event.pressed:
			pointer_down(event.index,event.position)
		else:
			if event.index==aim_pointer and not event.canceled:
				drag(event.index,event.position)
			release(event.index, event.canceled)
	elif event is InputEventScreenDrag:
		drag(event.index,event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			pointer_down(-1,event.position)
		else:
			if aim_pointer==-1:
				drag(-1,event.position)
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
	if aim_pointer!=-99:
		update_aim()
		if aim_skill in ["nova","meteor","orb"]:
			aim_charge=minf(3.0,aim_charge+dt)
	b.barrage_direction=aim_stick.normalized() if aim_skill=="barrage" else Vector2.ZERO
	b.tick(dt,move_vec,pressed.values().has("bolt") or Input.is_key_pressed(KEY_J),
		aim_skill=="barrage" or Input.is_key_pressed(KEY_F))
	for s in b.sounds:
		audio.play(s)
	b.sounds.clear()
	camera_step(dt)
	if b.state!="playing":
		clean_input()
		page=b.state
		if page=="won" and (best<=0 or b.ticks<best):
			best=b.ticks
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
	draw_texture_rect(COVER,Rect2(Vector2(size.x-w,(size.y-wh.y)*0.34),wh),false)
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
	button("help","Hướng dẫn",Vector2(x,y+181),245,51)
	if best>0:
		text_at("Kỷ lục    "+fmt(best),Vector2(x,y+238),17,CREAM)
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


func skill(id:String):
	var data=SLOTS[id]
	var center=skill_center(id)
	var w=data[2]
	var touched=pressed.values().has(id)
	var cd=b.cooldown.get(id,0.0)
	var can_pay=b.mp>=Battle.COST.get(id,0)
	var ready=cd<=0 and can_pay
	var lit=touched or (ready and id in ["nova","fire"])
	if ready and id=="nova":
		aura(center,w*1.48,Color(1,0.48,0.08,0.36+sin(t*3)*0.09))
	if touched:
		w*=0.93
	var r=w*0.433
	draw_circle(center+Vector2(0,3),r+1,Color(0.02,0.02,0.06,0.49))
	skill_picture(id,center,w,WHITE if ready else Color("89839c"),lit)
	if not ready:
		draw_circle(center,r-2,Color(0.04,0.05,0.13,0.55))
		if cd>0:
			draw_arc(center,r-1,-PI*0.5,-PI*0.5+TAU*(1-cd/Battle.COOLDOWN[id]),48,GOLD,3.3)
			text_at("%.1f" % cd,center,23,CREAM)
		else:
			text_at(str(Battle.COST[id])+" MP",center,16,BLUE)
	if not mobile:
		var k=data[5]
		var p=center+Vector2(0,r-2)
		var ww=55 if k.length()>1 else 25
		frame(Rect2(p-Vector2(ww/2.0,11),Vector2(ww,22)),Color("161426"),Color("b18b52"),4,1.4)
		text_at(k,p,14,CREAM)
	if id=="use":
		text_at("Mở rương" if b.interaction()=="chest" else "Hồi phục",center-Vector2(0,53),17,GOLD)

func imported_icon(texture:Texture2D, center:Vector2, width:float, tint:Color=WHITE):
	var dimensions = Vector2(width,width*texture.get_height()/texture.get_width())
	draw_texture_rect(texture,Rect2(center-dimensions*0.5,dimensions),false,tint)

func hero_portrait() -> Texture2D:
	if b.action in ["hit","dead"]:
		return PORTRAIT_HURT
	if b.action in ["fall","rise"] or b.mp<18:
		return PORTRAIT_TIRED
	if aim_skill in ["nova","meteor","orb","barrage"] or b.action in ["nova","meteor","barrage"]:
		return PORTRAIT_CAST
	return PORTRAIT_READY

func skill_picture(id:String, center:Vector2, width:float, tint:Color=WHITE, lit:bool=false):
	if id=="orb":
		draw_circle(center,width*0.40,Color("3b1511"))
		draw_arc(center,width*0.40,0,TAU,36,spell_color(id)*tint,2.2)
		magic(11,5,center,width*1.15,1.0,1.0,tint)
	elif id=="barrage":
		var red = spell_color(id)*tint
		draw_circle(center,width*0.40,Color("341724"))
		draw_arc(center,width*0.40,0,TAU,36,red,2.2)
		for lane in [-1,0,1]:
			var start = center+Vector2(-0.22+lane*0.06,0.19+lane*0.07)*width
			var end = start+Vector2(0.37,-0.37)*width
			draw_line(start,end,fade(red,0.75),width*0.077,true)
			if lane==0:
				draw_line(start,end,CREAM*tint,width*0.026,true)
		text_at("1",center+Vector2(-0.21,-0.20)*width,maxi(12,int(width*0.23)),CREAM*tint,0,FONT,2)
	elif id=="meteor":
		imported_icon(SKILL_METEOR_ICON,center,width,tint)
	else:
		icon(SLOTS[id][4 if lit else 3],center,width,tint)

func hud():
	var p=Vector2(edge,17)
	frame(Rect2(p+Vector2(40,1),Vector2(244,87)),Color("0b1021ce"),Color("987347"),11,1.5)
	imported_icon(hero_portrait(),p+Vector2(43,45),88)
	text_at("Megumin",p+Vector2(98,16),20,CREAM,-1,TITLE,3)
	if b.opened:
		text_at("+25%",p+Vector2(268,17),15,GOLD,1)
	hud_meter(p+Vector2(97,35),177,17,b.hp/float(Battle.MAX_HP),Color("a31c36"),Color("ee4946"),"%d / %d" % [b.hp,Battle.MAX_HP])
	hud_meter(p+Vector2(97,63),158,14,b.mp/100.0,Color("1541ae"),Color("419df6"),"%d / 100" % int(b.mp))
	var rx=size.x-edge
	draw_texture_rect(METER_FRAME,Rect2(p+Vector2(88,27),Vector2(195,33)),false)
	draw_texture_rect(METER_FRAME,Rect2(p+Vector2(90,56),Vector2(171,28)),false)
	icon("pause",Vector2(rx-28,47),56)
	buttons.pause=Rect2(rx-60,9,73,77)
	var objective="Diệt quái   %d/5" % mini(5,b.killed)
	if b.phase>0:
		objective="Hạ hộ vệ" if b.heart==Vector2.ZERO else "Nhặt lõi"
	var q=Vector2(rx-271,22)
	frame(Rect2(q,Vector2(198,50)),Color("101525df"),Color("c39757"),9,1.6)
	diamond(q+Vector2(24,25),12,GOLD)
	diamond(q+Vector2(24,25),9,Color("5a3127"))
	pointer(q+Vector2(24,25),b.pos.direction_to(b.assist).angle(),CREAM)
	text_at(objective,q+Vector2(46,25),18,CREAM,-1)
	buttons.map=Rect2(q-Vector2(4,7),Vector2(207,65))
	if b.boss and b.boss.hp>0:
		text_at("Hộ vệ thạch anh",Vector2(size.x*0.5,32),23,CREAM,0,TITLE,5)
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
	if aim_pointer!=-99:
		var c=spell_color(aim_skill)
		var screen=origin+aim_world*zoom
		if aim_skill=="orb":
			var dir: Vector2 = b.pos.direction_to(aim_world)
			if dir.is_zero_approx():
				dir=b.face
			var power = aim_charge/3.0
			var muzzle: Vector2 = origin+(b.orb_muzzle(dir,power)-Vector2(0,b.orb_height(dir)))*zoom
			draw_set_transform(muzzle,0.0,Vector2.ONE*zoom)
			draw_charged_fireball(Vector2.ZERO,power)
			screen_transform()
		if aim_pointer>=-1:
			var center = skill_center(aim_skill)
			draw_arc(center,38,0,TAU,40,fade(c,0.85),2.0)
			draw_circle(center+aim_stick*33.0,8,fade(c,0.92))
		var ratio = aim_charge/3.0
		var tip: String
		if aim_skill=="barrage":
			tip="GIỮ ĐỂ BẮN LIÊN TỤC"
		else:
			var radius = b.spell_radius(aim_skill,ratio) if aim_skill in Battle.GROUND_CASTS else (12.0+ratio*7.0 if aim_skill=="orb" else 18.0)
			radius*=zoom
			draw_line(origin+b.pos*zoom,screen,Color(c,0.65),2.0)
			draw_circle(screen,radius,Color(c,0.10))
			draw_arc(screen,radius,0,TAU,64,c,3.2)
			draw_arc(screen,radius*0.78,-PI/4,PI/4,20,Color(c,0.88),2.0)
			draw_arc(screen,radius*0.78,PI*0.75,PI*1.25,20,Color(c,0.88),2.0)
			var marker = "ult" if aim_skill=="nova" else "nova" if aim_skill=="meteor" else "flash"
			if aim_skill=="orb":
				diamond(screen,4.2,c)
				var direction = (screen-(origin+b.pos*zoom)).normalized()
				var wing = direction.orthogonal()*5.0
				draw_polyline(PackedVector2Array([screen-direction*11.0+wing,screen-direction*4.0,screen-direction*11.0-wing]),c,1.6,true)
			else:
				icon(marker,screen,42,c)
			tip="TÍCH LỰC %.0f%% · THẢ ĐỂ NỔ" % (ratio*100.0) if aim_skill=="nova" else "MƯA THIÊN THẠCH %.0f%% · THẢ ĐỂ GỌI" % (ratio*100.0) if aim_skill=="meteor" else "CẦU LỬA %.0f%% · THẢ ĐỂ BẮN" % (ratio*100.0) if aim_skill=="orb" else "THẢ TAY · LƯỚT TỚI"
		text_at(tip,Vector2(size.x*0.5,size.y-84-pad),17,c,0,TITLE,2)
	if b.notice_t>0:
		text_at(b.notice,Vector2(size.x*0.5,size.y-63-pad),24,fade(GOLD,minf(1,b.notice_t*2)),0,TITLE,5)
	elif b.message_t>0:
		var loc=Vector2(size.x*0.5,size.y-54-pad)
		var w=FONT.get_string_size(b.message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+40
		frame(Rect2(loc-Vector2(w*0.5,21),Vector2(w,42)),Color("0d1422dc"),Color("997343"),10,1.3)
		text_at(b.message,loc,17,CREAM)

func map_panel(center:Vector2):
	panel(center,Vector2(814,583))
	text_at("Rừng Cổ Ngữ",center-Vector2(0,248),33,CREAM,0,TITLE)
	var s=Vector2(688,387)
	var p=center-s*0.5-Vector2(0,18)
	draw_rect(Rect2(p-Vector2(2,2),s+Vector2(4,4)),GOLD)
	draw_texture_rect(LAND,Rect2(p,s),false,Color("c0cacf"))
	var factor=s.x/Forest.SIZE.x
	var here=p+b.pos*factor
	for e in b.enemies:
		if e.hp>0:
			var loc=p+e.p*factor
			diamond(loc,10,INK)
			diamond(loc,7,Color("ff5a48") if e.kind!=2 else Color("cf9bff"))
	if b.heart!=Vector2.ZERO:
		icon("core",p+b.heart*factor,35)
	icon("altar",p+Forest.SHRINE*factor,34)
	icon("open" if b.opened else "chest",p+Forest.CHEST*factor,25)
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
		text_at("Sổ tay pháp sư",c-Vector2(0,231),36,GOLD,0,TITLE)
		separator(c-Vector2(0,192),195)
		var help = [
			["joystick","Di chuyển","Kéo bên trái hoặc dùng WASD. Chạm nhiệm vụ để xem bản đồ."],
			["staff","Đạn phép   ·   J","Giữ để bắn. Tốn 4 mana mỗi phát, trúng mục tiêu hồi 4 mana."],
			["flare","Skill 1 · Bắn dải   ·   F","Giữ để bắn liên tục trong dải đỏ. Tốn 8 mana mỗi phát."],
			["fireball","Hỏa cầu   ·   K","Tốn 24 mana. Gây sát thương lên các mục tiêu đứng gần nhau."],
			["ward","Khiên   ·   Q","Tốn 20 mana. Hấp thụ tối đa 95 sát thương trong 4,8 giây."],
			["dash","Lướt   ·   Space","Kéo nút tới nơi muốn lướt. Tầm tối đa 153 đơn vị."],
			["nova","Mưa thiên thạch   ·   I","Gọi nhiều đợt thiên thạch vào vùng đã chọn. Tốn 40 mana."],
			["ult","Explosion   ·   L","Tích lực, kéo ngắm rồi thả để gây một vụ nổ. Tốn 72 mana."],
			["fireball","Cầu lửa tích lực   ·   U","Giữ tối đa 3 giây để tăng kích thước và sát thương. Tốn 24 mana."],
			["core","Lõi thạch anh","Hạ 5 quái để gọi hộ vệ. Đánh bại nó rồi nhặt lõi để thắng."]
		]
		for i in help.size():
			var q=c+Vector2(-318,-178+i*41)
			icon(help[i][0],q,43 if i!=9 else 38)
			text_at(help[i][1],q+Vector2(44,-11),18,GOLD,-1)
			text_at(help[i][2],q+Vector2(44,12),16,CREAM,-1)
		button("return","Đã hiểu",c+Vector2(0,230),212,52,true)
		return
	if page=="skills":
		panel(c,Vector2(780,525))
		text_at("Bàn kỹ năng",c-Vector2(0,218),37,GOLD,0,TITLE,3)
		var hint = "Chạm một kỹ năng, rồi chạm ô cần đổi"
		if not selected_skill.is_empty():
			hint = "Đang chọn "+SKILL_NAMES[selected_skill]+" · Chạm ô đích"
		text_at(hint,c-Vector2(0,178),17,CREAM)
		for i in skill_order.size():
			var key:String = skill_order[i]
			var pos = c+Vector2(-276+(i%4)*184,-88+floorf(i/4.0)*128)
			var bounds = Rect2(pos-Vector2(83,53),Vector2(166,112))
			var highlight = key==selected_skill
			frame(bounds,Color("563125") if highlight else Color("291c24"),
				GOLD if highlight else Color("bc8848"),12,2)
			skill_picture(key,pos-Vector2(0,18),51)
			text_at(SKILL_NAMES[key],pos+Vector2(0,16),16,CREAM)
			text_at("%d MP  ·  %s" % [Battle.COST[key],SLOTS[key][5]],pos+Vector2(0,40),14,GOLD)
			buttons["slot/"+key]=bounds
		button("stats","Chỉ số",c+Vector2(-128,209),220,51)
		button("return","Quay lại",c+Vector2(128,209),220,51,true)
		return
	if page=="stats":
		panel(c,Vector2(720,530))
		text_at("Chỉ số Megumin",c-Vector2(0,217),36,GOLD,0,TITLE,3)
		imported_icon(hero_portrait(),c+Vector2(-230,-78),132)
		var lines=[
			["Sinh lực", "%d / %d" % [b.hp,Battle.MAX_HP]],
			["Mana", "%d / 100" % int(b.mp)],
			["Tốc độ chạy", "135 đơn vị/s"],
			["Khiên", "%d / 95" % int(b.shield)],
			["Đạn phép", "18 sát thương"],
			["Hỏa cầu / Cầu lửa tích lực", "61 / 36–65 sát thương"],
			["Thiên thạch", "318–388 sát thương"],
			["Đã gây", str(b.damage_dealt)],
			["Liên kích cao nhất", str(b.best_combo)]
		]
		for i in lines.size():
			var y=-159+i*38
			text_at(lines[i][0],c+Vector2(-132,y),18,CREAM,-1)
			text_at(lines[i][1],c+Vector2(260,y),18,GOLD,1)
		button("return","Quay lại",c+Vector2(0,212),240,51,true)
		return
	if page=="inventory":
		panel(c,Vector2(700,490))
		text_at("Túi đồ",c-Vector2(0,191),36,GOLD,0,TITLE)
		imported_icon(POTION_HP,c+Vector2(-175,-70),56)
		imported_icon(POTION_MP,c+Vector2(175,-70),56)
		text_at("Bình HP",c+Vector2(-175,-8),19,CREAM)
		text_at(str(b.stored_hp),c+Vector2(-175,35),27,GOLD,0,TITLE)
		text_at("Bình MP",c+Vector2(175,-8),19,CREAM)
		text_at(str(b.stored_mp),c+Vector2(175,35),27,GOLD,0,TITLE)
		button("potion_hp","Dùng bình HP",c+Vector2(-175,86),220,45)
		button("potion_mp","Dùng bình MP",c+Vector2(175,86),220,45)
		var hint = inventory_notice if not inventory_notice.is_empty() else "Bình dư khi đầy HP hoặc MP sẽ được cất vào túi"
		text_at(hint,c+Vector2(0,135),17,BLUE)
		button("return","Quay lại",c+Vector2(0,183),240,51,true)
		return
	panel(c,Vector2(488,612) if page=="pause" else Vector2(488,487))
	var heading={"pause":"Tạm dừng","options":"Cài đặt","won":"Chiến thắng","lost":"Thất bại"}[page]
	text_at(heading,c-Vector2(0,175),40,GOLD,0,TITLE)
	separator(c-Vector2(0,128),157)
	if page=="pause":
		button("continue","Tiếp tục",c-Vector2(0,73),279,55,true)
		button("map","Bản đồ",c-Vector2(0,6),276,49)
		button("help","Hướng dẫn",c+Vector2(0,56),276,49)
		button("skills","Kỹ năng",c+Vector2(0,112),276,49)
		button("inventory","Túi đồ",c+Vector2(0,166),276,49)
		button("options","Cài đặt",c+Vector2(0,208),276,43)
		button("title","Về màn hình chính",c+Vector2(0,257),276,43)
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
		else:
			icon("portrait",c-Vector2(0,74),73)
		text_at(("Kỷ lục mới!" if new_record else "Đã thu hồi Lõi thạch anh") if won else "Hãy né khi vòng đỏ sắp khép kín",c-Vector2(0,9),20,BLUE if won else CREAM)
		text_at("%s    •    %d/6 quái    •    %d liên kích" % [fmt(b.ticks),b.killed,b.best_combo],c+Vector2(0,36),18,CREAM)
		button("start","Chơi lại",c+Vector2(0,110),270,59,true)
		button("title","Màn hình chính",c+Vector2(0,179),268,50)

func _draw():
	buttons.clear()
	if size.y>size.x*1.12:
		draw_rect(Rect2(Vector2.ZERO,size),INK)
		icon("portrait",size/2-Vector2(0,87),128)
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

