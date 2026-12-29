extends Node2D
const Battle = preload("res://scripts/battle.gd")
const Forest = preload("res://scripts/forest.gd")
const ARENA_BG=preload("res://assets/sky.png")
const LION=preload("res://assets/lion.png")
const LAND = preload("res://assets/forest.png")
const COVER = preload("res://assets/cover.png")
const ATLAS = preload("res://assets/interface.png")
const AceArt=preload("res://scripts/ace_art.gd")
const ACE_COVER=preload("res://assets/ace_cover.png")
const Art = preload("res://scripts/art.gd")
const BEAST = preload("res://assets/beasts.png")
const MAGIC = preload("res://assets/magic.png")
const FONT = preload("res://assets/Inter_700Bold.ttf")
const TITLE = preload("res://assets/Lora_700Bold.ttf")
const GOLD = Color("ffda88")
const CREAM = Color("fff5d7")
const BLUE = Color("88ecff")
const INK = Color("101020")
const WHITE = Color.WHITE
const SKY = Color("aaccff")
var size = Vector2(1152,648)
var t = 0.0
var b = Battle.new()
var cam = Vector2(310,550)
var zoom = 1.93
var origin = Vector2.ZERO
var regions = {}
var glow = GradientTexture2D.new()
var shade = GradientTexture2D.new()
var weather = true
var shake_on = true
var storm = 0.0
var thunder = 0.0
var mobile = false
var rain_blend = 0.0
var edge = 25.0

func setup_paint():
	regions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/regions.json"))
	for tex in [glow,shade]:
		tex.width = 192
		tex.height = 192
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5,0.5)
		tex.fill_to = Vector2(1,0.5)
		tex.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,0.18,0.54,1])
	glow.gradient.colors = PackedColorArray([WHITE,Color(1,1,1,0.65),Color(1,1,1,0.21),Color(1,1,1,0)])
	shade.fill_to = Vector2(1,1)
	shade.gradient.offsets = PackedFloat32Array([0,0.49,0.8,1])
	shade.gradient.colors = PackedColorArray([Color(1,1,1,0), Color(1,1,1,0.02), Color(1,1,1,0.23),Color(1,1,1,0.72)])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func fade(col:Color,alpha:float) -> Color:
	return Color(col,clampf(alpha,0,1))

func text_at(s:String,p:Vector2,px:int,c:Color=CREAM,align:int=0,font:Font=FONT,stroke:int=4):
	var baseline = p + Vector2(-font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*(align+1)*0.5,px*0.34)
	baseline = baseline.round()
	if stroke>0:
		draw_string_outline(font,baseline,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,stroke,Color(0.04,0.026,0.079,0.90*c.a))
	draw_string(font,baseline,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func icon(id:String,p:Vector2,w:float,tint:Color=WHITE):
	var r = regions[id]
	var wh = Vector2(w,w*r[3]/r[2])
	draw_texture_rect_region(ATLAS,Rect2((p-wh*0.5).round(),wh.round()),Rect2(r[0],r[1],r[2],r[3]),tint)

func cut(tex:Texture2D,i:int,j:int,cell:Vector2,p:Vector2,wh:Vector2,color:Color=WHITE,flip=false):
	var start = (p-wh*0.5).round()
	if flip:
		wh.x = -wh.x
	draw_texture_rect_region(tex,Rect2(start,wh.round()),Rect2(cell*Vector2(i,j)+Vector2.ONE,cell-Vector2(2,2)),color)

func magic(row:int,frame:int,p:Vector2,w:float,alpha:float=1.0,sy:float=0.9,c:Color=WHITE):
	cut(MAGIC,clampi(frame,0,7),row,Vector2(192,173),p,Vector2(w,w*sy),fade(c,alpha))

func aura(p:Vector2,w:float,c:Color,sy:float=1.0):
	var wh=Vector2(w,w*sy)
	draw_texture_rect(glow,Rect2(p-wh*0.5,wh),false,c)

func ellipse(p:Vector2,rx:float,ry:float,col:Color):
	var points=PackedVector2Array()
	for i in 28:
		points.append(p+Vector2.from_angle(i*TAU/28.0)*Vector2(rx,ry))
	draw_colored_polygon(points,col)

func diamond(p:Vector2,s:float,c:Color):
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-s),p+Vector2(s,0),p+Vector2(0,s),p+Vector2(-s,0)]),c)

func pointer(p:Vector2,angle:float,col:Color):
	var pts = PackedVector2Array()
	for v in [Vector2(13,0),Vector2(-9,-9),Vector2(-5,0),Vector2(-9,9)]:
		pts.append(p+v.rotated(angle))
	draw_colored_polygon(pts,col)
	pts.append(pts[0])
	draw_polyline(pts,Color("452620"),2.0,true)

func camera_step(dt:float,snap=false):
	var dst = b.pos+b.velocity*0.29
	var wanted = 1.92 if size.y<775 else 2.0
	if b.action=="nova" or (b.action=="fall" and b.elapsed<0.78):
		# Keep the top of the blast below the HUD and the caster on screen
		# even if the guardian stands north of the player.
		wanted=minf(1.33,size.y/535.0)
		var margin=size*Vector2(0.35,0.36)/wanted
		dst=(b.aim-Vector2(0,64)).clamp(b.pos-margin,b.pos+margin)
	elif b.action in ["sun","dive","fist"] or b.ace.marks:
		var focus=b.preview_end if b.action=="fist" else b.ace.goal
		if b.ace.marks: focus=b.ace.marks[0].p
		var delta=(focus-b.pos).limit_length(350)
		var big=b.action=="sun" or not b.ace.marks.is_empty()
		wanted=clampf(size.y/(absf(delta.y)+(355.0 if big else 256.0)),1.12,1.42 if big else 1.67)
		dst=b.pos+delta*0.49-Vector2(0,48 if big else 26)
	elif b.boss and b.boss.hp>0:
		# Include the guardian's head, health bar and the warning circles.
		var delta:Vector2 = (b.boss.p-b.pos).limit_length(295)
		dst = b.pos + delta*0.49 - Vector2(0,41)
		wanted = clampf(size.y/(absf(delta.y)+252.0),1.30,1.72)
	elif b.action=="ember":
		var delta=(b.preview_end-b.pos).limit_length(310.0)
		dst=b.pos+delta*0.39-Vector2(0,16)
		wanted=minf(wanted,maxf(1.43,size.y/(absf(delta.y)+248.0)))
	# Hold a wider composition while several marked impacts are in flight.
	var raining=b.action=="meteor" or not b.meteors.is_empty()
	var center:Vector2=b.aim if b.action=="meteor" and not b.fired else b.rain_center
	var strength=1.0-smoothstep(310.0,550.0,b.pos.distance_to(center))
	if not raining or b.action in ["nova","fall","rise"]:
		strength=0.0
	rain_blend=strength if snap else move_toward(rain_blend,strength,dt*2.7)
	if rain_blend>0:
		var focus=b.pos.lerp(center,0.71)-Vector2(0,30)
		dst=dst.lerp(focus,rain_blend)
		wanted=lerpf(wanted,minf(wanted,size.y/472.0),rain_blend)
	zoom = wanted if snap else lerpf(zoom,wanted,1.0-exp(-dt*6.3))
	zoom = maxf(zoom,maxf(size.x/1344.0,size.y/756.0))
	var half = size*0.5/zoom
	dst = dst.clamp(half,Forest.SIZE-half)
	cam = dst if snap else cam.lerp(dst,1.0-exp(-dt*8.2))
	cam = cam.clamp(half,Forest.SIZE-half)
	origin = (size*0.5-cam*zoom).round()
	if shake_on and b.shake>0:
		origin += (Vector2(sin(t*131.0),cos(t*157.0))*b.shake).round()
	storm = move_toward(storm,(0.95 if b.phase>0 and b.heart==Vector2.ZERO else 0.43 if b.killed>=3 else 0.0) if weather else 0.0,dt*0.46)
	thunder = maxf(0,thunder-dt*1.5)
	if storm>0.8 and fmod(b.ticks,7.75)<dt:
		thunder=0.27

func world_transform():
	draw_set_transform(origin,0,Vector2(zoom,zoom))

func screen_transform():
	draw_set_transform(Vector2.ZERO)

func ground():
	if b.wave:
		draw_texture_rect(ARENA_BG,Rect2(Vector2.ZERO,Forest.SIZE),false)
		for i in 32:
			var q=fposmod(b.ticks*0.22+i*0.61,1)
			var p=Vector2(140+fposmod(i*157.6+18*sin(q*6+i),1064),643-450*q)
			diamond(p,1.6,fade(GOLD,0.72*sin(q*PI)))
		return
	draw_texture_rect(LAND,Rect2(Vector2.ZERO,Forest.SIZE),false,Color(1.09,1.10,1.09))
	# Replace the far corner of the frame with a foreground grove.
	icon("canopy",Vector2(1287,715),157,Color("acc2c9"))
	icon("pine",Vector2(1339,669),103,Color("a3b7c0"))
	icon("pine",Vector2(23,663),85,Color("a5bac2"))
	for x in range(14):
		var k=fmod(b.ticks*0.54+x*0.41,1)
		var p=Vector2(1148+sin(x*77.0)*97,401+fposmod(x*143.2,160))
		if b.map.water(p):
			for l in 2:
				draw_arc(p+Vector2(0,1),3+k*11,0.44+l*PI,2.72+l*PI,14,fade(Color("b6eff8"),(1-k)*0.63),0.75)
	for l in Forest.LIGHTS:
		aura(l,113+7*cos(b.ticks*4+l.x),Color(1,0.54,0.07,0.31+storm*0.19))
		aura(l,26+2*sin(b.ticks*9),Color(1,0.85,0.41,0.75))
	for i in 62:
		var p=Vector2(fposmod(i*437.0+sin(1.3*b.ticks+i)*14,1344),fposmod(i*79.0-b.ticks*(3+i%5),756))
		var a=0.36+0.35*sin(b.ticks*1.85+i)
		aura(p,15,Color(1,0.94,0.49,a*0.5))
		draw_rect(Rect2(p,Vector2(1.7,1.7)),fade(GOLD,a))
	for i in 14:
		var p=Vector2(fposmod(i*261+b.ticks*30+sin(b.ticks+i)*19,1344),fposmod(i*261+b.ticks*13,756))
		draw_line(p,p+Vector2(4*sin(i+b.ticks*3),2),Color(0.91,0.81,0.27,0.58),1.8)
	if storm>0:
		draw_rect(Rect2(Vector2.ZERO,Forest.SIZE),Color(0.05,0.12,0.29,storm*0.34))

func spell_targets():
	AceArt.ground(self)
	if rain_blend>0.01:
		draw_rect(Rect2(Vector2.ZERO,Forest.SIZE),Color(0.09,0.015,0.07,0.14*rain_blend))
	for m in b.meteors:
		if m.left>Battle.MARK_TIME:
			continue
		var q=1.0-m.left/Battle.MARK_TIME
		var point:Vector2=m.p
		var r=Battle.MARK_RADIUS
		# Fixed red boundary, expanding pale ring and a growing stone shadow.
		draw_circle(point,r,Color(0.96,0.19,0.045,0.06+0.10*q))
		draw_arc(point,r,0,TAU,44,Color("8f1a17b0"),2.85)
		draw_arc(point,r,0,TAU,44,Color("ff6041"),1.45)
		draw_arc(point,r*(0.15+q*0.82),0,TAU,40,Color(1.0,0.9,0.57,0.45+q*0.55),1.40)
		ellipse(point,3+8*q,2+4*q,Color(0.18,0.04,0.04,0.21+q*0.31))
	if b.action=="bolt" or (b.action=="ember" and not b.fired):
		var orb=b.action=="ember"
		var normal=b.face.orthogonal()*(12.0+6*b.charge if orb else 10.0)
		var start=b.pos+b.face*13
		var end=b.preview_end
		if (end-start).dot(b.face)>1.0:
			var tip=end+b.face*9
			var points=PackedVector2Array([start-normal*0.6,end-normal,tip,end+normal,start+normal*0.6])
			draw_colored_polygon(points,Color(1,0.055,0.045,0.21))
			draw_polyline(points,Color(1,0.28,0.13,0.65),1.2)
		if orb:
			draw_arc(end,54+60*b.charge,0,TAU,56,Color(1,0.41,0.2,0.65),1.5)

func hero_row(dir:Vector2) -> int:
	if absf(dir.x)>absf(dir.y):
		return 1 if dir.x>0 else 3
	return 0 if dir.y>=0 else 2

# A spell has a wind-up, a contact pose and a recovery. Release follows
# the combat clock, even if the player holds a full charge for a long time.
const CHARGE_LEAN=1.85

func charge_pose(d:int,energy:float) -> int:
	var sec=energy*Battle.CHARGE_TIME
	return Art.PROJECTILE[d][0 if sec<0.08 else 1 if sec<0.24 else 2]

func shot_age() -> float:
	var trigger=b.release_time if b.action=="ember" else 0.32 if b.action=="fire" else 0.17
	return b.elapsed-trigger

func shot_pose(d:int) -> int:
	var seq=Art.PROJECTILE[d]
	if b.fired:
		var after=shot_age()
		return seq[3] if after<0.15 else seq[2] if after<0.22 else seq[0]
	if b.action=="fire":
		return [5,13,10,13][d] if b.elapsed>0.11 else seq[1]
	if b.action=="ember":
		return charge_pose(d,b.charge)
	return seq[1] if b.elapsed<0.09 else seq[2]

func shot_offset() -> Vector2:
	var recoil=0.0
	if b.fired:
		recoil=(5.5 if b.action=="ember" else 2.6)*(1.0-smoothstep(0.0,0.21,shot_age()))
	elif b.action=="ember":
		recoil=b.charge*CHARGE_LEAN
	return -b.face*recoil

func orb_origin(dir:Vector2,step:float,energy:float) -> Vector2:
	var d=hero_row(dir)
	var tip=Art.running_tip(d,step) if step>=0 else Art.tip(charge_pose(d,energy),d)
	return tip+dir*(6+energy*(11-CHARGE_LEAN))

func charge_center() -> Vector2:
	return b.pos+orb_origin(b.face,b.anim if b.velocity.length_squared()>1 else -1.0,b.charge)

func paint_shot_pose(d:int,color:Color):
	var p=b.pos+shot_offset()
	var walking=b.velocity.length_squared()>1
	var id=shot_pose(d)
	if b.action=="ember" and not b.fired:
		color*=Color(1.0+0.35*b.charge,1.0+0.12*b.charge,1)
	if walking:
		if b.action=="bolt" and (b.elapsed<0.055 or b.elapsed>0.36):
			Art.run(self,d,b.anim,p,color)
			return
		Art.firing(self,d,b.anim,p,color)
	else:
		Art.pose(self,id,p,d,color)
	if b.action=="ember" and not b.fired:
		return
	var tip=p+(Art.running_tip(d,b.anim) if walking else Art.tip(id,d))
	var power=b.action=="fire"
	var windup=clampf(b.elapsed/(0.32 if power else 0.17),0,1)
	if not b.fired:
		aura(tip,(31 if power else 17)*windup,Color(1,0.52,0.06,0.93))
		if power:
			Art.flame(self,2,int(b.ticks*15)%4,tip,14*windup)
	elif shot_age()<0.10:
		aura(tip,28,Color(1,0.77,0.27,0.92))

func paint_hero():
	if b.ace.active:
		AceArt.hero(self)
		return
	var d=hero_row(b.face)
	var color=WHITE
	var s=b.elapsed
	var p=b.pos
	if b.invincible>0 and b.action not in ["nova","meteor","dead","dash"]:
		color=Color(1.3,1.23,1.2,0.7+0.28*cos(b.ticks*42))
	match b.action:
		"idle":
			if b.shield_time>4.36:
				var cast=4.8-b.shield_time
				var id=5 if cast<0.18 else 4
				Art.pose(self,id,p,0,Color(1,1.36,1.55))
				aura(p+Art.tip(id,0),32,Color(0.43,0.93,1.0,0.92))
				return
			Art.rest(self,d,b.ticks,p,color)
			var tip=p+[Vector2(-12,-32),Vector2(9,-29),Vector2(12,-31),Vector2(-9,-29)][d]
			aura(tip,13+sin(b.ticks*4.0)*3,Color(1,0.53,0.06,0.43))
			var wispy=fposmod(b.ticks*0.7,1.0)
			diamond(tip+Vector2(2*sin(5*wispy),-17*wispy),1.12,fade(GOLD,sin(wispy*PI)))
		"run":
			Art.run(self,d,b.anim,p,color)
		"dash":
			Art.dash(self,d,p-Vector2(0,3*sin(PI*s/0.18)),Color(1.4,1.48,1.6,0.92))
		"bolt","fire","ember":
			paint_shot_pose(d,color)
		"arc":
			var id=Art.LIFT[d] if s<0.08 else Art.HIGH[d] if not b.fired else Art.SLAM[d]
			var lift=sin(PI*clampf(s/0.24,0,1))*7
			p+=b.face*sin(s/0.42*PI)*4.0-Vector2(0,lift)
			Art.pose(self,id,p,d,color)
			aura(p+Art.tip(id,d),22 if b.fired else 14,Color("ff8824cc"))
		"nova":
			# Draw in power, spring up and drive the staff into the ground.
			var id=5 if s<0.38 else 6 if s<0.73 else 13
			var height=13*smoothstep(0.60,1.11,s)*(1.0-smoothstep(1.21,1.33,s))
			if b.fired:
				id=14 if s<1.53 else 15
			Art.pose(self,id,p-Vector2(0,height),d,Color(1.35,1.12,1.04))
		"meteor":
			# Open the arms to cast skyward. Unlike Explosion there is no slam.
			var id=5 if s<0.11 else 6 if s<Battle.RAIN_WINDUP or s>0.79 else 7
			if d==2:
				id=8 if s<0.11 else 9 if s<Battle.RAIN_WINDUP else 10 if s<0.79 else 11
			p.y-=sin(PI*clampf(s/0.91,0,1))*7
			Art.pose(self,id,p,d,Color(1.23,1.10,1.02))
			aura(p+Art.tip(id,d),26,Color("ffb239c2"))
		"hit","fall","dead","rise":
			Art.recovery(self,d,p,b.action,s,color)
			if b.action=="hit" and s<0.18:
				magic(12,3+int(s*22),p-Vector2(0,25),31,1.0-s/0.18)
			elif b.action=="fall" and s>0.44:
				for k in 2:
					var u=fposmod((s-0.44)*1.5+0.5*k,1)
					var at=p+Vector2((13 if d==1 else -13 if d==3 else 0)+u*4,-22-u*17)
					ellipse(at,1+u*1.8,1+u*2,fade(CREAM,0.78*(1-u)))

func paint_enemy(e:Dictionary):
	if b.wave and e.kind==2:
		var id=int(e.timer*9)%8
		if e.mode=="swing":
			id=8+clampi(int(4*e.timer/e.windup),0,3) if not e.struck else 12+clampi(int((e.timer-e.windup)*11),0,3)
		cut(LION,id%4,id/4,LION.get_size()/4,e.p-Vector2(0,42),Vector2.ONE*116,Color(1.35,0.85,1.12) if b.phase==2 else WHITE,e.look.x<0)
		return
	var k:int=e.kind
	var row=1+5*k
	var i=int(e.timer/0.11)%8
	var w=[43,63,100][k]
	var tall=[41,58,96][k]
	var p=e.p
	var flip=false
	var col=WHITE
	var d=hero_row(e.look)
	if e.mode=="move":
		if d==0:
			row+=1
		else:
			row=16+4*k+[0,1,2,0][d]
			i=int(e.timer/0.105)%6
			if k==0:
				w=41
				tall=39
			elif k==1:
				w=56
				tall=57
			else:
				w=89
				tall=89
	elif e.mode=="swing":
		var q = e.timer/e.windup
		row+=2
		i=clampi(int(q*3.4),0,3) if not e.struck else mini(7,4+int((e.timer-e.windup)*10))
		flip = e.look.x<0
		if k==1 and d in [1,3]:
			row=23
			i=mini(2,int(q*3)) if not e.struck else mini(4,3+int((e.timer-e.windup)*6))
			w=57
		elif k==2:
			i=mini(3,int(q*4)) if not e.struck else mini(7,4+int((e.timer-e.windup)*10))
			if not e.struck:
				aura(p-Vector2(0,51),89*q,Color(0.49,0.67,1,0.64))
	elif e.mode=="dead":
		row+=4
		i=mini(6,int(e.timer*9.6))
		col=fade(WHITE,1.0-smoothstep(0.32,0.78,e.timer))
	elif e.hurt>0.08:
		row+=3
		i=1 if k!=2 else 0
	if e.hurt>0.1 and e.hp>0:
		col=Color(1.8,1.28,1.2)
	if k==2 and b.phase==2:
		col*=Color(1.35,0.93,1.08)
	var yoff=5 if k!=2 else 9+sin(t*3.5)*3
	if e.mode=="idle":
		tall+=cos(b.ticks*4+p.x)*1.15
	cut(BEAST,i,row,Vector2(128,120),p-Vector2(0,tall*0.5-yoff),Vector2(w,tall),col,flip)

func telegraph(p:Vector2,r:float,a:float,big:bool):
	var c = Color("ed4545") if not big else Color("ff486b")
	draw_circle(p,r,fade(Color("58142c"),0.24))
	draw_circle(p,r*clampf(a,0,1),fade(c,0.21+0.10*a))
	draw_arc(p,r,0,TAU,50,fade(c,0.89),1.8)
	draw_arc(p,r,-PI/2,TAU*minf(1,a)-PI/2,50,Color("ffdfa4"),1.66)
	if big:
		for i in 4:
			var angle = b.ticks*2+i*PI/2
			diamond(p+Vector2.from_angle(angle)*r,3.3,GOLD)

func objects():
	var queue=[{"id":"hero","y":b.pos.y},{"id":"chest","y":Forest.CHEST.y},{"id":"altar","y":Forest.SHRINE.y}]
	if b.wave: queue.resize(1)
	for e in b.enemies:
		queue.append({"id":"mob","y":e.p.y,"actor":e})
		if e.hp>0:
			ellipse(e.p, [14,17,29][e.kind], [5,6,10][e.kind],Color(0.05,0.08,0.08,0.40))
		if e.mode=="swing" and not e.struck:
			telegraph(e.aim,e.radius,e.timer/e.windup,e.kind==2)
	for zone in b.hazards:
		telegraph(zone.p,zone.radius,zone.t/zone.life,true)
	ellipse(b.pos,15,5.4,Color(0.05,0.08,0.09,0.50))
	if b.shield>0:
		var ward_alpha=clampf(b.shield/95.0,0.35,1.0)*(0.60+0.10*sin(t*6))
		draw_arc(b.pos-Vector2(0,27),39,0,TAU,42,Color(0.40,0.88,1.0,ward_alpha),3.0)
		draw_arc(b.pos-Vector2(0,27),46,t*1.5,t*1.5+PI*1.5,32,Color(0.74,0.96,1.0,ward_alpha*0.68),1.8)
		for i in 6:
			var angle=t*1.4+i*TAU/6
			diamond(b.pos-Vector2(0,27)+Vector2.from_angle(angle)*43,3.0,Color(0.67,0.95,1.0,ward_alpha))
	if b.action=="meteor":
		var q=clampf(b.elapsed/0.91,0.0,1.0)
		magic(6,mini(7,int(q*8)),b.pos,99,0.87,0.56)
	elif b.action=="ember" and not b.fired:
		magic(6,mini(4,int(b.charge*5)),b.pos,68+22*b.charge,0.75,0.50)
	elif b.action=="nova" and not b.fired:
		var ratio=minf(1,b.elapsed/1.33)
		magic(10,mini(5,1+int(ratio*6)),b.aim,332,0.62+0.34*ratio,0.83)
		magic(6,mini(4,1+int(ratio*5)),b.pos,122,1.0,0.53)
		aura(b.aim,352*ratio,Color(1,0.26,0.04,0.29),0.77)
		for n in 11:
			var a=n*TAU/11+b.ticks*4
			var point=b.aim+Vector2.from_angle(a)*Vector2(118,99)
			diamond(point,1.6+ratio*1.9,GOLD)
	for d in b.drops:
		var p=d.p-Vector2(0,12+sin(t*4+d.p.x)*2.0+sin(minf(d.time*7,PI))*11)
		aura(p,34,Color(0.98,0.91,0.6,0.49))
		icon(d.name,p,13)
	if b.heart!=Vector2.ZERO and b.heart_delay<0.63:
		var p=b.heart-Vector2(0,21+3*sin(t*4))
		aura(p,87,Color(0.3,1,1,0.72))
		icon("core",p,37)
		diamond(p-Vector2(0,26),4,GOLD)
	queue.sort_custom(func(a,c): return a.y<c.y)
	for item in queue:
		match item.id:
			"hero": paint_hero()
			"mob": paint_enemy(item.actor)
			"chest":
				ellipse(Forest.CHEST,19,5,Color(0,0,0,0.34))
				icon("open" if b.opened else "chest",Forest.CHEST-Vector2(0,18 if b.opened else 14),34)
				if not b.opened:
					diamond(Forest.CHEST-Vector2(0,40+sin(t*3)*2),3.6,GOLD)
			"altar":
				icon("altar",Forest.SHRINE-Vector2(0,28),60)
				if b.shrine_cd<=0:
					aura(Forest.SHRINE-Vector2(0,33),68,Color(0.14,1,1,0.36+0.12*sin(t*3)))
	if b.wave: return
	# Draw the upper part of the stone arch over passing actors.
	if b.pos.y<321 and absf(b.pos.x-672)<68 and not (b.boss and b.boss.hp>0):
		draw_texture_rect_region(LAND,Rect2(637,242,72,39),Rect2(1274,484,144,78),Color(1.09,1.1,1.09,0.66))
	for tr in [[117,590,136,156],[431,461,138,152],[515,342,102,131],[826,341,108,136],[898,502,108,145],[834,589,108,129],[973,209,141,152],[1265,143,104,132]]:
		var base=Vector2(tr[0],tr[1])
		if b.pos.y<base.y-11 and b.pos.y>base.y-tr[3]-36 and absf(b.pos.x-base.x)<tr[2]*0.6:
			var src=Rect2(base-Vector2(tr[2]*0.47,tr[3]),Vector2(tr[2],tr[3]*0.78))
			draw_texture_rect_region(LAND,src,Rect2(src.position*2,src.size*2),Color(1.09,1.1,1.09,0.46))


func special(f:Dictionary):
	if f.name in AceArt.FX:
		AceArt.special(self,f)
		return
	var q:float=f.time/f.duration
	var p:Vector2=f.p
	var w:float=f.size
	match f.name:
		"ghost":
			var d=hero_row(f.v)
			Art.dash(self,d,p,fade(f.tint,0.48*(1-q)))
		"spark","dust":
			p+=f.v*f.time*(1.0-q*0.52)
			if f.name=="spark":
				p.y+=q*q*13
				draw_line(p,p-f.v*0.034,fade(f.tint,1-q*q),w)
			else:
				ellipse(p,w*q*1.72,w*q,fade(f.tint,0.62*(1-q)))
		"impact": magic(12,3+int(q*5),p,w,1-q*0.5)
		"blast":
			aura(p,w*1.58,Color(1,0.4,0.03,0.6*(1-q)))
			magic(5,int(q*8),p-Vector2(0,w*0.14),w)
		"scorch":
			magic(14,4+mini(2,int(7*q)),p,w,minf(0.92,(1-q)*3),0.62)
		"pillar":
			aura(p,w*1.24,Color(1,0.61,0.12,0.51*(1-q)))
			magic(8,int(q*8),p-Vector2(0,w*0.26),w)
			if q<0.33:
				aura(p-Vector2(0,93),145*(1-q),fade(CREAM,1-q*3),3.6)
		"ring":
			magic(13,4+mini(3,int(q*4)),p,w*(0.49+q*0.64),1-q,0.62)
		"dash_ring":
			ellipse(p,w*(0.25+q*0.4),w*(0.08+q*0.11),fade(f.tint,0.28*(1-q)))
			draw_arc(p,w*(0.2+q*0.35),0,TAU,32,fade(f.tint,0.65*(1-q)),1.4)
		"fan_burst":
			if f.time>=f.v.x:
				var a=(f.time-f.v.x)/0.40
				aura(p,w,fade(Color("ff8823"),(1-a)*0.66),0.5)
				Art.flame(self,3,int(a*4),p,w*0.90,fade(WHITE,1.0-smoothstep(0.65,1.0,a)))
		"falling_hit":
			var radius=(0.24+0.76*(1.0-pow(1-q,3)))*Battle.MARK_RADIUS
			draw_arc(p,radius,0,TAU,44,fade(Color("ff421e"),1.0-q*q),2.6)
			draw_arc(p,radius-2,0,TAU,44,fade(Color("ffe598"),1.0-q),1.4)
			aura(p,w*1.42,Color(1,0.43,0.05,0.82*(1-q)))
			var bloom=0.56+0.44*smoothstep(0.0,0.48,q)
			Art.flame(self,1,int(q*4),p-Vector2(0,6+q*7),w*bloom,fade(WHITE,1.0-smoothstep(0.61,1.0,q)))
		"crater":
			magic(14,4+mini(2,int(5*q)),p,w,minf(0.83,(1-q)*2.6),0.67)
		"ward":
			aura(p,w*(0.9+q*0.45),fade(Color("71e9ff"),0.52*(1.0-q)))
			draw_arc(p,w*(0.42+q*0.30),-PI/2+q*TAU,PI/2+q*TAU,32,fade(Color("d2fbff"),1.0-q*0.75),3.2*(1.0-q)+0.7)
		"halo","quake":
			if f.name=="quake":
				cut(BEAST,4,13,Vector2(128,120),p-Vector2(0,w*0.22),Vector2(w,w*0.62),fade(f.tint,1-q*q))
				aura(p,w*1.45,fade(f.tint,0.52*(1-q)))
			draw_arc(p,(0.32+q*0.68)*w*0.5,0,TAU,48,fade(f.tint,1-q),2.6*(1-q)+0.4)

func fire_stone(p:Vector2,angle:float,w:float,scale_factor:float,frame:int,tint:Color=WHITE):
	draw_set_transform(p,angle-PI*0.5,Vector2.ONE*scale_factor)
	aura(Vector2.ZERO,w*1.1,Color(1.0,0.43,0.07,0.45))
	Art.flame(self,0,frame,Vector2.ZERO,w,tint)

# Interpolate from the actual gem to the simulated path, including when
# shooting backward. Store the launch direction before homing changes it.
func bullet_position(bullet:Dictionary) -> Vector2:
	var p=bullet.p-Vector2(0,16)
	if bullet.age>=0.115:
		return p
	var dir:Vector2=bullet.direction
	var d=hero_row(dir)
	var tip:Vector2
	if bullet.orb:
		tip=orb_origin(dir,bullet.step,bullet.energy)
	elif bullet.step>=0:
		tip=Art.running_tip(d,bullet.step)
	else:
		tip=Art.tip(Art.PROJECTILE[d][3],d)
	var offset=tip-dir*9+Vector2(0,16)
	return p+offset*(1.0-smoothstep(0.0,0.115,bullet.age))

func projectiles():
	AceArt.effects(self)
	for m in b.meteors:
		if m.left>Battle.FALL_TIME:
			continue
		var q=1.0-m.left/Battle.FALL_TIME
		var v=Vector2(m.drift,-282)
		var pos:Vector2=m.p+v*(1.0-0.54*q-0.46*q*q)
		if pos.y*zoom+origin.y< -20:
			continue
		fire_stone(origin+pos*zoom,(-v).angle(),71*m.scale,zoom,int(q*10)%4)
		world_transform()
		for k in 3:
			var step=fposmod(b.ticks*4+k*0.33,1.0)
			var c=pos+v*(step*0.22)+Vector2(8*sin(k*4.7+b.ticks*9),0)
			diamond(c,1.8-step,fade(GOLD,1.0-step))
	if b.action=="ember" and not b.fired:
		var q=b.charge
		var center=charge_center()
		var width=13+q*29+sin(b.ticks*10.0)*1.3
		aura(center,width*2.55,Color(1,0.36,0.04,0.67))
		Art.flame(self,2,int(b.ticks*14)%4,center,width)
		for i in 11:
			var u=fposmod(i*0.382+b.ticks*1.65,1.0)
			var angle=i*2.4+b.ticks*2.2+u
			var point=center+Vector2.from_angle(angle)*(1-u)*(32+q*30)
			diamond(point,1+u,fade(GOLD,u))
	if b.action=="meteor":
		var q=clampf(b.elapsed/0.91,0,1)
		for i in 7:
			var phase=i*TAU/7+q*2
			var point=b.pos+Vector2.from_angle(phase)*Vector2(32,12)-Vector2(0,10+q*q*123)
			diamond(point,2.4,fade(GOLD,1-q*q))
			aura(point,17,Color(1,0.27,0.1,0.58*(1-q)))
	for bullet in b.shots:
		var p=bullet_position(bullet)
		if bullet.orb:
			var q=bullet.energy
			var width=32+q*55
			aura(p,width*1.7,Color(1,0.33,0.04,0.64))
			draw_set_transform(origin+p*zoom,bullet.v.angle(),Vector2(zoom,zoom))
			magic(0,5+int(bullet.age*22)%3,-Vector2(width*0.27,0),width,1.0,0.85)
			Art.flame(self,2,int(bullet.age*15)%4,Vector2.ZERO,width*0.49)
		else:
			var w=61 if bullet.power else 34
			aura(p,w*1.85,Color(1,0.33,0.05,0.39))
			draw_set_transform(origin+p*zoom,bullet.v.angle(),Vector2(zoom,zoom))
			magic(12,int(bullet.age*22)%3,-Vector2(w*0.24,0),w)
		world_transform()
	if b.action=="nova" and not b.fired:
		var p=b.pos-Vector2(0,64+b.elapsed*12)
		aura(p,107,Color(1,0.54,0.12,0.78))
		magic(11,mini(7,int(b.elapsed*7)),p,38+b.elapsed*37)
		for i in 23:
			var x=fmod(i*34.08+b.ticks*1.33,1)
			draw_circle(p+Vector2.from_angle(i*97.1+b.ticks*2.8)*73*(1-x),1.1+x,fade(GOLD,x))

func world_ui():
	AceArt.hud(self)
	for e in b.enemies:
		if e.hp<=0 or e.kind==2:
			continue
		var p=(origin+(e.p-Vector2(0,35 if e.kind==0 else 60))*zoom).round()
		var w=48.0 if e.kind==0 else 66.0
		draw_rect(Rect2(p-Vector2(w/2+2,4),Vector2(w+4,9)),Color("231a27"))
		draw_rect(Rect2(p-Vector2(w/2,2),Vector2(w*e.hp/e.maxhp,5)),Color("b6e456") if e.kind==0 else Color("ff9650"))
		if e.mode=="swing" and not e.struck:
			text_at("!",p-Vector2(0,22),25,Color("ffcb4e"))
	for n in b.numbers:
		var q=n.time/0.86
		var rise=1.0-pow(1-q,3)
		if n.sidebar:
			text_at(n.text,Vector2(edge+14,239-17*rise),21,fade(n.tint,minf(1,(1-q)*4)),-1,FONT,4)
			continue
		var p=origin+zoom*n.p
		# Shorten the float when a damage number approaches the boss HUD.
		if b.boss and b.boss.hp>0 and absf(p.x-size.x*0.5)<222:
			p.y=maxf(p.y,112)
			p.y-=minf(54.0,p.y-107.0)*rise
		else:
			p.y-=54*rise
		var s=(33 if n.big else 17 if n.get("burn",false) else 23)*(1+0.21*sin(minf(q*12,PI)))
		text_at(n.text,p,int(s),fade(n.tint,minf(1,(1-q)*4)),0,FONT,6)
	if b.action in ["fall","rise"] or (b.action in ["ember","meteor","nova"] and not b.fired):
		var p=origin+b.pos*zoom
		var charging=b.action in ["nova","meteor","ember"]
		var label="Kiệt sức"
		var q=(b.elapsed+(1.4 if b.action=="rise" else 0.0))/2.03
		if b.action=="ember":
			q=b.charge
			label="THẢ ĐỂ BẮN" if q>=1 else "TỤ LỬA  %d%%" % int(100*q)
		elif b.action=="meteor":
			label="MƯA THIÊN THẠCH"
			q=minf(1.0,b.elapsed/Battle.RAIN_WINDUP)
		elif b.action=="nova":
			label="EXPLOSION"
			q=minf(1.0,b.elapsed/1.33)
		var center=p+Vector2(0,35 if p.y<size.y-104 else -124)
		text_at(label,center,18,GOLD if charging else BLUE,0,FONT,5)
		draw_rect(Rect2(center+Vector2(-61,12),Vector2(122,10)),INK)
		draw_rect(Rect2(center+Vector2(-59,14),Vector2(118*q,6)),Color("ff9826") if charging else BLUE)

func weather_layer():
	if storm>0.01:
		for i in int(172*storm):
			var p=Vector2(fposmod(i*317.0-b.ticks*(127+i%8*15),size.x+32),fposmod(i*192.6+b.ticks*(455+i%9*34),size.y+30))
			draw_line(p,p+Vector2(-4,11+i%10),Color(0.66,0.81,1.0,0.24*storm),1.2)
		if thunder>0.0:
			draw_rect(Rect2(Vector2.ZERO,size),fade(Color("c8e7ff"),thunder))
	else:
		for j in 3:
			var x=fposmod(275+j*475-cam.x*0.66+sin(t*0.25+j)*19,size.x+450)-155
			draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+68,0),Vector2(x-203,size.y),Vector2(x-365,size.y)]),Color(1,0.95,0.72,0.038))
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false,Color(0.014,0.023,0.092,0.66))
	if b.flash>0.0:
		draw_rect(Rect2(Vector2.ZERO,size),fade(CREAM,b.flash*0.72))
	if b.red>0.0:
		draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false,fade(Color("f51e25"),b.red*1.92))

func paint_game():
	world_transform()
	ground()
	for f in b.effects:
		if f.name in ["scorch","crater","ghost","dust","halo","footfire","afterimage"]:
			special(f)
	spell_targets()
	objects()
	projectiles()
	for f in b.effects:
		if not f.name in ["scorch","crater","ghost","dust","halo","footfire","afterimage"]:
			special(f)
	screen_transform()
	weather_layer()
	world_ui()

