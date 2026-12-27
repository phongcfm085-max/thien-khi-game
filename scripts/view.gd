extends Node2D
const Battle = preload("res://scripts/battle.gd")
const Forest = preload("res://scripts/forest.gd")
const LAND = preload("res://assets/forest.png")
const COVER = preload("res://assets/cover.png")
const ATLAS = preload("res://assets/interface.png")
const HERO = preload("res://assets/mage.png")
const NORTH = preload("res://assets/north.png")
const BEAST = preload("res://assets/beasts.png")
const MAGIC = preload("res://assets/magic.png")
const METEOR_SIGIL = preload("res://assets/sliced/combat_magic_circle_and_damage_numbers/circle_1.png")
const METEOR_ART = preload("res://references/meteor_shower.png")
const PORTAL_FRAMES = [
	preload("res://assets/sliced/magic_portal_and_world_props/portal_3.png"),
	preload("res://assets/sliced/magic_portal_and_world_props/portal_4.png"),
	preload("res://assets/sliced/magic_portal_and_world_props/portal_5.png")
]
const FOREST_CLEARINGS = preload("res://assets/forest_clearings.png")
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
	var dst = b.pos+b.velocity*0.15
	var wanted = 1.92 if size.y<775 else 2.0
	if b.boss and b.boss.hp>0:
		# Include the guardian's head, health bar and the warning circles.
		var delta:Vector2 = (b.boss.p-b.pos).limit_length(185)
		dst = b.pos + delta*0.36 - Vector2(0,25)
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
	draw_texture_rect(LAND,Rect2(Vector2.ZERO,Forest.SIZE),false,Color(1.09,1.10,1.09))
	for index in b.map.broken_patches:
		var patch = Forest.PATCHES[index]
		var opacity = b.map.clearing_alpha(index)
		draw_texture_rect_region(FOREST_CLEARINGS, patch[1], patch[2], Color(1.09,1.10,1.09,opacity))
		if opacity>0.18:
			var point:Vector2 = patch[0]
			ellipse(point, 13, 4.0, Color(0.14,0.10,0.08,opacity*0.7))
			draw_line(point-Vector2(4,2), point+Vector2(7,2), Color(0.52,0.35,0.23,opacity), 2.0)
	if b.killed>=5:
		var portal:Texture2D = PORTAL_FRAMES[int(b.ticks*9.0)%PORTAL_FRAMES.size()]
		draw_texture_rect(portal,Rect2(634,243,77,86),false,fade(WHITE,minf(1.0,1.5-b.boss_start)))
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
	if b.action=="nova" and not b.fired:
		draw_rect(Rect2(Vector2.ZERO,Forest.SIZE),Color(0.07,0.018,0.095,b.elapsed*0.31))

func spell_color(id:String) -> Color:
	match id:
		"nova": return Color("ffc56b")
		"meteor": return Color("ffa2b2")
		"barrage": return Color("ff5b59")
		"orb": return Color("ff9a57")
		_: return Color("8eeaff")

func paint_hero():
	var pose: String = b.action
	var d: int = b.move_row
	var release_at = 0.0
	match pose:
		"bolt": release_at=Battle.BOLT_RELEASE
		"barrage": release_at=Battle.BARRAGE_RELEASE
		"orb": release_at=Battle.ORB_RELEASE
		"fire": release_at=Battle.FIRE_RELEASE
		"meteor": release_at=Battle.METEOR_RELEASE
	if release_at>0.0:
		var stride = b.foot_speed>14.0
		if stride and (b.cast_direction.dot(b.face)<0.65 or absf(b.elapsed-release_at)>0.058):
			pose="run"
		else:
			d=b.facing_row(b.cast_direction)
	elif pose=="nova":
		d=b.facing_row(b.cast_direction)
	var i = int(b.ticks/0.14)%6
	var j = d
	var tex=HERO
	var cells = Vector2(128,144)
	var flip=false
	var p = b.pos
	var height=58.0
	var width=52.0
	var color=WHITE
	var bounce = 0.0
	var seq = [0,2,3,1][d]
	if b.invincible>0 and b.action!="nova" and b.action!="dead":
		color=Color(1.3,1.23,1.2,0.7+0.28*cos(b.ticks*42))
	match pose:
		"run","dash":
			var f = int(b.anim)%8
			if d==0:
				tex=BEAST
				cells.y=120
				j=0
				i=f
			elif d==2:
				tex=NORTH
				cells=Vector2(288,144)
				var k=int(b.anim/2.0)%4
				i=k%2
				j=k/2
				width=117.0
			else:
				j=4
				i=f
				flip=d==1
			if pose=="dash":
				bounce=3
				color=Color(1.4,1.55,1.62,0.84)
		"bolt","fire","orb","barrage","meteor":
			j=d+(5 if pose in ["bolt","barrage"] else 9)
			i=mini(3,int(4*b.elapsed/release_at)) if not b.fired else mini(6,4+int((b.elapsed-release_at)*28))
		"nova":
			j=d+9
			i=mini(3,int(b.elapsed*6)) if not b.fired else mini(6,4+int((b.elapsed-Battle.EXPLOSION_RELEASE)*9))
			color=Color(1.35,1.12,1.04)
		"hit":
			j=13+seq
			i=mini(3,int(b.elapsed/0.075))
			if j==16 and i==3:
				i=2
			width=67
		"fall","dead":
			j=17+seq
			i=mini(7,int(b.elapsed/0.11))
			if i==7:
				i=6+int(b.elapsed*3.2)%2
			bounce=0
		"rise":
			j=21+seq
			i=mini(5,int(b.elapsed/0.105))
			if j==24 and i==5:
				i=4
			bounce=0
	p.y-=height*0.5+bounce-2
	cut(tex,i,j,cells,p,Vector2(width,height),color,flip)

func paint_enemy(e:Dictionary):
	var k:int=e.kind
	var row=1+5*k
	var i=int(e.timer/0.11)%8
	var w=[43,63,100][k]
	var tall=[41,58,96][k]
	var p=e.p
	var flip=false
	var col=WHITE
	var d=b.facing_row(e.look)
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
	for e in b.enemies:
		queue.append({"id":"mob","y":e.p.y,"actor":e})
		if e.hp>0:
			ellipse(e.p, [14,17,29][e.kind], [5,6,10][e.kind],Color(0.05,0.08,0.08,0.40))
		if e.mode=="swing" and not e.struck:
			telegraph(e.aim,e.radius,e.timer/e.windup,e.kind==2)
	for zone in b.hazards:
		telegraph(zone.p,zone.radius,zone.t/zone.life,true)
	for meteor in b.meteors:
		var progress = clampf(meteor.t/meteor.life,0.0,1.0)
		var extent:float = meteor.radius+10.0
		draw_circle(meteor.p,extent,Color(0.80,0.09,0.29,0.13+progress*0.16))
		draw_arc(meteor.p,extent,0,TAU,42,Color(1,0.28,0.45,0.50+progress*0.42),2.0)
		draw_arc(meteor.p,extent-4.0,-PI/2,-PI/2+progress*TAU,42,Color("ffdbab"),2.5)
		draw_texture_rect(METEOR_SIGIL, Rect2(meteor.p-Vector2(extent,extent*0.70),
			Vector2(extent*2,extent*1.4)),false,Color(1,0.52,0.67,0.28+progress*0.53))
	ellipse(b.pos,15,5.4,Color(0.05,0.08,0.09,0.50))
	if b.shield>0:
		var ward_alpha=clampf(b.shield/95.0,0.35,1.0)*(0.60+0.10*sin(t*6))
		draw_arc(b.pos-Vector2(0,27),39,0,TAU,42,Color(0.40,0.88,1.0,ward_alpha),3.0)
		draw_arc(b.pos-Vector2(0,27),46,t*1.5,t*1.5+PI*1.5,32,Color(0.74,0.96,1.0,ward_alpha*0.68),1.8)
		for i in 6:
			var angle=t*1.4+i*TAU/6
			diamond(b.pos-Vector2(0,27)+Vector2.from_angle(angle)*43,3.0,Color(0.67,0.95,1.0,ward_alpha))
	if b.action=="nova" and not b.fired:
		var ratio=minf(1,b.elapsed/Battle.EXPLOSION_RELEASE)
		var extent = b.spell_radius("nova",b.cast_power)
		draw_circle(b.aim,extent,Color(0.92,0.30,0.12,0.09+ratio*0.12))
		draw_arc(b.aim,extent,0,TAU,96,Color(1,0.64,0.2,0.47+ratio*0.43),2.0+ratio*2.0)
		magic(10,mini(5,1+int(ratio*6)),b.aim,extent*1.65,0.62+0.34*ratio,0.83)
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
	# Draw the upper part of the stone arch over passing actors.
	if b.pos.y<321 and absf(b.pos.x-672)<68 and not (b.boss and b.boss.hp>0):
		draw_texture_rect_region(LAND,Rect2(637,242,72,39),Rect2(1274,484,144,78),Color(1.09,1.1,1.09,0.66))
	for tr in [[117,590,136,156],[431,461,138,152],[515,342,102,131],[826,341,108,136],[898,502,108,145],[834,589,108,129],[973,209,141,152],[1265,143,104,132]]:
		var base=Vector2(tr[0],tr[1])
		if b.pos.y<base.y-11 and b.pos.y>base.y-tr[3]-36 and absf(b.pos.x-base.x)<tr[2]*0.6:
			var src=Rect2(base-Vector2(tr[2]*0.47,tr[3]),Vector2(tr[2],tr[3]*0.78))
			var opacity = 0.46
			for index in b.map.broken_patches:
				if Forest.PATCHES[index][0] == base:
					opacity *= 1.0-b.map.clearing_alpha(index)
					break
			draw_texture_rect_region(LAND,src,Rect2(src.position*2,src.size*2),Color(1.09,1.1,1.09,opacity))


func special(f:Dictionary):
	var q:float=f.time/f.duration
	var p:Vector2=f.p
	var w:float=f.size
	match f.name:
		"debris":
			var travel:Vector2 = f.v*f.time*(1.0-q*0.3)
			var center = p+travel-Vector2(0,44.0*sin(q*PI))
			var angle:float = f.v.angle()+f.time*9.0
			var corners = PackedVector2Array()
			for offset in [Vector2(-0.8,-0.2),Vector2(0.12,-0.65),Vector2(0.85,0.3),Vector2(-0.45,0.58)]:
				corners.append(center+offset.rotated(angle)*w)
			draw_colored_polygon(corners,fade(f.tint,1.0-q*q))
		"charged_fire_impact":
			var frame = mini(6,int(q*7.0))
			aura(p,w*1.15,Color(1.0,0.31,0.07,0.66*(1.0-q)))
			magic(4,frame,p,w,1.0-q*q,0.92)
			magic(13,4+mini(3,int(q*4.0)),p+Vector2(0,15),w*(0.50+q*0.75),1.0-q,0.61)
		"meteor_impact":
			var frame = mini(7, int(q*8.0))
			draw_texture_rect_region(METEOR_ART,Rect2(p-Vector2(w,w)*0.5,Vector2(w,w)),
				Rect2(frame*256,256,256,256),fade(WHITE,1.0-q*q))
		"ghost":
			var d=b.facing_row(f.v)
			cut(HERO,0,d,Vector2(128,144),p-Vector2(0,26),Vector2(52,58),fade(f.tint,0.52*(1-q)))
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
		"shockwave":
			var radius = w*(1.0-pow(1.0-q,2.2))
			draw_arc(p,radius,0,TAU,112,fade(f.tint,1.0-q),maxf(2.0,11.0*(1.0-q)))
			draw_arc(p,radius*0.91,0,TAU,112,fade(CREAM,(1.0-q)*0.72),2.0)
			draw_arc(p,radius*0.76,0,TAU,96,fade(Color("ff6749"),(1.0-q)*0.70),3.0)
		"barrage":
			var end = p+Vector2(f.v)*w
			var side = Vector2(f.v).orthogonal()*Battle.BARRAGE_HALF_WIDTH
			draw_colored_polygon(PackedVector2Array([p+side,end+side,end-side,p-side]),fade(f.tint,0.33*(1.0-q)))
			var lift = Vector2(0,-14)
			draw_line(p+lift,end+lift,fade(f.tint,1.0-q),maxf(1.0,10.0*(1.0-q)))
			draw_line(p+lift,end+lift,fade(CREAM,1.0-q),maxf(1.0,3.0*(1.0-q)))
			for lane in [-1,1]:
				var offset = side*0.56*lane+lift
				var streak = p.lerp(end,minf(1.0,q*1.9))+offset
				draw_line(streak-Vector2(f.v)*minf(w*q,61.0),streak,fade(Color("ffb568"),1.0-q),2.5)
		"ward":
			aura(p,w*(0.9+q*0.45),fade(Color("71e9ff"),0.52*(1.0-q)))
			draw_arc(p,w*(0.42+q*0.30),-PI/2+q*TAU,PI/2+q*TAU,32,fade(Color("d2fbff"),1.0-q*0.75),3.2*(1.0-q)+0.7)
		"halo","quake":
			if f.name=="quake":
				cut(BEAST,4,13,Vector2(128,120),p-Vector2(0,w*0.22),Vector2(w,w*0.62),fade(f.tint,1-q*q))
				aura(p,w*1.45,fade(f.tint,0.52*(1-q)))
			draw_arc(p,(0.32+q*0.68)*w*0.5,0,TAU,48,fade(f.tint,1-q),2.6*(1-q)+0.4)

func draw_charged_fireball(center:Vector2, power:float):
	var diameter:float = b.orb_radius(power)*2.0
	var width = diameter*1.42
	aura(center,width*1.55,Color(1.0,0.27,0.04,0.49+power*0.22))
	draw_circle(center,diameter*0.32,Color("ef621f"))
	magic(11,2+mini(5,int(power*6.0)),center,width,1.0,1.0)
	var orbit = diameter*(0.49+power*0.18)
	for i in 3+int(power*5.0):
		var angle = b.ticks*(5.0+power*2.5)+float(i)*2.4
		var dir = Vector2.from_angle(angle)
		var ember = center+dir*orbit
		draw_line(ember,ember-dir.orthogonal()*(2.5+power*4.0),Color(1.0,0.64,0.23,0.83),1.3+power,true)

func projectiles():
	for meteor in b.meteors:
		var remaining:float = meteor.life-meteor.t
		if remaining>0.36:
			continue
		var height = pow(maxf(0.0,remaining/0.36),0.8)
		var head:Vector2 = meteor.p+Vector2(92,-166)*height
		var width:float = meteor.radius*1.18
		var frame = mini(7, 3+int((1.0-height)*5.0))
		draw_texture_rect_region(METEOR_ART,
			Rect2(head-Vector2(width*0.34,width*0.7),Vector2(width,width)),
			Rect2(frame*256,0,256,256))
	for bullet in b.shots:
		var airborne = Vector2(0,b.orb_height(Vector2(bullet.v).normalized()) if bullet.orb else 16)
		var p:Vector2 = bullet.p-airborne
		var w = 61.0 if bullet.power else 34.0
		if bullet.orb:
			w=50.0+64.0*float(bullet.charge)
			aura(p,36.0+65.0*float(bullet.charge),Color(1.0,0.31,0.04,0.54))
		else:
			aura(p,w*1.85,Color(1,0.33,0.05,0.39))
		draw_set_transform(origin+p*zoom,bullet.v.angle(),Vector2(zoom,zoom))
		if bullet.orb:
			var frame = mini(7,2+roundi(float(bullet.charge)*5.0))
			magic(0,frame,Vector2(-w*0.28,0.0),w*1.46,0.92,0.78)
		else:
			magic(12,int(bullet.age*22)%3,-Vector2(w*0.24,0),w)
		world_transform()
		if bullet.orb:
			draw_charged_fireball(p,bullet.charge)
	if b.action=="orb" and not b.fired:
		var muzzle: Vector2 = b.orb_muzzle(b.cast_direction,b.cast_power)
		draw_charged_fireball(muzzle-Vector2(0,b.orb_height(b.cast_direction)),b.cast_power)
	if b.action=="nova" and not b.fired:
		var p=b.pos-Vector2(0,64+b.elapsed*12)
		aura(p,107,Color(1,0.54,0.12,0.78))
		magic(11,mini(7,int(b.elapsed*7)),p,38+b.elapsed*37)
		for i in 23:
			var x=fmod(i*34.08+b.ticks*1.33,1)
			draw_circle(p+Vector2.from_angle(i*97.1+b.ticks*2.8)*73*(1-x),1.1+x,fade(GOLD,x))

func world_ui():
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
		var p=origin+zoom*n.p-Vector2(0,54*(1-pow(1-q,3)))
		var s=(33 if n.big else 23)*(1+0.21*sin(minf(q*12,PI)))
		text_at(n.text,p,int(s),fade(n.tint,minf(1,(1-q)*4)),0,FONT,6)
	if b.action in ["fall","rise","nova"]:
		var p=origin+b.pos*zoom
		var charging=b.action=="nova"
		var label="EXPLOSION" if charging else "Kiệt sức"
		var q=minf(1.0,b.elapsed/Battle.EXPLOSION_RELEASE) if charging else (b.elapsed+(1.4 if b.action=="rise" else 0.0))/2.03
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

func paint_barrage_warning():
	var winding: bool = b.action=="barrage" and not b.fired
	if not winding and (not b.barrage_held or b.mp<Battle.COST.barrage or b.action not in ["idle","run","barrage"]):
		return
	var direction: Vector2 = b.cast_direction if b.action=="barrage" else b.barrage_direction
	if direction.is_zero_approx():
		direction=b.face
	var start: Vector2 = b.pos
	var end = start+direction*b.barrage_length(start,direction)
	var side = direction.orthogonal()*Battle.BARRAGE_HALF_WIDTH
	var progress = clampf(b.elapsed/Battle.BARRAGE_RELEASE,0.0,1.0) if winding else 0.0
	var color = spell_color("barrage")
	draw_colored_polygon(PackedVector2Array([start+side,end+side,end-side,start-side]),fade(color,0.18+progress*0.17))
	draw_polyline(PackedVector2Array([start-side,start+side,end+side,end-side,start-side]),fade(color,0.78),1.6)
	if winding:
		var mark = start.lerp(end,progress)
		draw_line(mark-side,mark+side,fade(Color("ffd4a5"),0.92),2.3)

func paint_game():
	world_transform()
	ground()
	paint_barrage_warning()
	for f in b.effects:
		if f.name in ["scorch","ghost","dust","halo"]:
			special(f)
	objects()
	projectiles()
	for f in b.effects:
		if not f.name in ["scorch","ghost","dust","halo"]:
			special(f)
	screen_transform()
	weather_layer()
	world_ui()

