extends Node2D
const Battle = preload("res://scripts/battle.gd")
const Forest = preload("res://scripts/forest.gd")
const LAND = preload("res://assets/forest.png")
const COVER = preload("res://assets/cover.png")
const ATLAS = preload("res://assets/interface.png")
const HERO = preload("res://assets/mage.png")
const MOVE = preload("res://assets/hero_movement.png")
const NORTH = preload("res://assets/north.png")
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

# Local knee, ankle and boot angle for one leg. Phase 0 is ground contact.
# The other leg is half a stride ahead, including while firing on the move.
const KNEE = [Vector2(-11,12),Vector2(-6,14),Vector2(6,14),Vector2(11,12),
	Vector2(5,13),Vector2(-7,12),Vector2(-15,7),Vector2(-16,6)]
const ANKLE = [Vector2(-20,26),Vector2(-2,25),Vector2(15,25),Vector2(25,18),
	Vector2(19,11),Vector2(8,13),Vector2(-7,18),Vector2(-20,21)]
const TOE = [0.13,0.0,-0.34,-1.08,-1.20,-0.90,-0.39,0.16]
const STEP_LIFT = [0.0,-1.0,0.0,1.7]
const ARM_SWING = [1,2,3,4,5,3,1,0]

func stride_leg(hip:Vector2,k:int,near_leg:bool,scale_xy:Vector2):
	var knee=KNEE[k]
	var ankle=ANKLE[k]
	var outline=Color("211221")
	var cloth=Color("d1bec0") if near_leg else Color("322534")
	var foot=Color("995234") if near_leg else Color("6a3729")
	var bend=PackedVector2Array([Vector2.ZERO,knee,ankle])
	draw_set_transform(hip,0,scale_xy)
	draw_polyline(bend,outline,12.0)
	draw_circle(knee,6,outline)
	draw_polyline(bend,cloth,8.8)
	draw_circle(knee,4.4,cloth)
	if near_leg:
		var side=knee.direction_to(ankle).orthogonal()*4.0
		for f in [0.0,0.37,0.72]:
			var at=knee.lerp(ankle,f)
			draw_line(at-side,at+side,Color("997e87"),1.5)
	draw_set_transform(hip+ankle*scale_xy,TOE[k]*signf(scale_xy.x),scale_xy)
	draw_line(Vector2(0,-4),Vector2(0,3),outline,12.5)
	draw_line(Vector2(-10,3),Vector2(5,3),outline,8)
	draw_line(Vector2(0,-4),Vector2(0,3),foot,9.2)
	draw_line(Vector2(-9,2),Vector2(4,2),foot,5.8)
	draw_line(Vector2(-5,-3),Vector2(5,-3),Color("bd7142") if near_leg else Color("80422c"),2)

func paint_stride(d:int,i:int,j:int,tint:Color,offset:Vector2):
	var k=int(b.anim)%8
	var facing=-1.0 if d==1 else 1.0
	var lift=STEP_LIFT[k%4]
	var hip=(origin+(b.pos-Vector2(0,13+lift))*zoom).round()
	var scale_xy=Vector2(facing,1)*zoom*0.41
	# Compose in sprite pixels around the hip instead of scaling the full
	# character between poses. The cape and casting arm come from the atlas.
	for side in 2:
		var phase=(k+4)%8 if side==0 else k
		stride_leg(hip,phase,side==1,scale_xy)
	draw_set_transform(hip+offset*zoom,0,scale_xy)
	draw_texture_rect_region(HERO,Rect2(-63,-107,126,111),Rect2(128*i+1,144*j+1,126,111),tint)
	world_transform()

func paint_hero():
	var d = hero_row(b.face)
	# Avoid the two edge frames: the generated sheet has stray pixels there.
	var idle_cycle = [1,2,3,4,5,6,5,4,3,2]
	var i = idle_cycle[int(b.ticks*3.0)%idle_cycle.size()]
	var j = d
	var tex=HERO
	var cells = Vector2(128,144)
	var flip=false
	var p = b.pos
	var height=58.0
	var width=52.0
	var color=WHITE
	var bounce = sin(b.ticks*2.2)*0.85
	var seq = [0,2,3,1][d]
	if b.invincible>0 and b.action not in ["nova","meteor","dead","dash"]:
		color=Color(1.3,1.23,1.2,0.7+0.28*cos(b.ticks*42))
	match b.action:
		"run","dash":
			var f = int(b.anim)%8
			tex=MOVE
			cells=Vector2(128,144)
			j=d
			i=f
			bounce=absf(sin(b.anim*TAU/8.0))*2.0
			if d in [1,3]:
				if b.action=="run":
					paint_stride(d,ARM_SWING[f],4,color,Vector2.ZERO)
					return
				# Leave the legs extended in the air during a dash.
				i=2
			elif d==0:
				tex=BEAST
				cells=Vector2(128,120)
				j=0
			elif d==2:
				tex=NORTH
				cells=Vector2(288,144)
				var k=int(b.anim/2.0)%4
				i=k%2
				j=k/2
				width=116
			if b.action=="dash":
				bounce+=3
				color=Color(1.4,1.55,1.62,0.84)
		"idle":
			tex=MOVE
			bounce=0
			# A slow breath anchored at the feet, with embers at the staff tip.
			height+=0.90*sin(b.ticks*2.6)
			j=d+4
			var tip=b.pos+[Vector2(-14,-36),Vector2(14,-35),Vector2(14,-36),Vector2(-14,-35)][d]
			aura(tip,11+sin(b.ticks*4.0)*3,Color(1,0.53,0.06,0.37))
			var wispy=fposmod(b.ticks*0.7,1.0)
			diamond(tip+Vector2(2*sin(5*wispy),-17*wispy),1.12,fade(GOLD,sin(wispy*PI)))
		"bolt","fire","arc":
			j=d+(5 if b.action=="bolt" else 9)
			var cadence={"bolt":0.053,"fire":0.079,"arc":0.058}[b.action]
			i=mini(7,int(b.elapsed/cadence))
			if d==3 and i==7:
				i=6
			if b.action=="arc":
				p+=b.face*sin(b.elapsed/0.42*PI)*4.0
			elif b.fired:
				p-=b.face*maxf(0.0,1.0-(b.elapsed-(0.17 if b.action=="bolt" else 0.32))*6.0)*2.7
		"ember":
			j=d+9
			if not b.fired:
				i=mini(3,int(b.elapsed*11))
				bounce=-1.6*b.charge+sin(b.ticks*8.0)*0.55
				p-=b.face*2.3*b.charge
				color=Color(1.0+0.38*b.charge,1.0+0.1*b.charge,1)
			else:
				var recovery=(b.elapsed-b.release_time)/0.28
				i=mini(6,4+int(recovery*3))
				p-=b.face*(1.0-recovery)*(2+4*b.charge)
				bounce=sin(PI*recovery)*2.2
		"nova":
			j=d+9
			i=mini(3,int(b.elapsed*6)) if not b.fired else mini(6,4+int((b.elapsed-1.33)*9))
			bounce=clampf(b.elapsed*4,0,4)
			color=Color(1.35,1.12,1.04)
		"meteor":
			j=9 if d!=2 else 11
			i=mini(3,int(b.elapsed*10.0)) if not b.fired else mini(5,4+int((b.elapsed-Battle.RAIN_WINDUP)*4))
			bounce=sin(PI*clampf(b.elapsed/0.91,0,1))*7
			color=Color(1.3,1.08,1.0)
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
	if b.action in ["bolt","fire","ember"] and absf(b.velocity.x)>12 and d in [1,3]:
		paint_stride(d,mini(i,6),8 if b.action=="bolt" else 12,color,p-b.pos)
		return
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
	# Draw the upper part of the stone arch over passing actors.
	if b.pos.y<321 and absf(b.pos.x-672)<68 and not (b.boss and b.boss.hp>0):
		draw_texture_rect_region(LAND,Rect2(637,242,72,39),Rect2(1274,484,144,78),Color(1.09,1.1,1.09,0.66))
	for tr in [[117,590,136,156],[431,461,138,152],[515,342,102,131],[826,341,108,136],[898,502,108,145],[834,589,108,129],[973,209,141,152],[1265,143,104,132]]:
		var base=Vector2(tr[0],tr[1])
		if b.pos.y<base.y-11 and b.pos.y>base.y-tr[3]-36 and absf(b.pos.x-base.x)<tr[2]*0.6:
			var src=Rect2(base-Vector2(tr[2]*0.47,tr[3]),Vector2(tr[2],tr[3]*0.78))
			draw_texture_rect_region(LAND,src,Rect2(src.position*2,src.size*2),Color(1.09,1.1,1.09,0.46))


func special(f:Dictionary):
	var q:float=f.time/f.duration
	var p:Vector2=f.p
	var w:float=f.size
	match f.name:
		"ghost":
			var d=hero_row(f.v)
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
		"dash_ring":
			ellipse(p,w*(0.25+q*0.4),w*(0.08+q*0.11),fade(f.tint,0.28*(1-q)))
			draw_arc(p,w*(0.2+q*0.35),0,TAU,32,fade(f.tint,0.65*(1-q)),1.4)
		"fan_burst":
			if f.time>=f.v.x:
				var a=(f.time-f.v.x)/0.40
				magic(2,2+int(a*6),p-Vector2(0,13),w,1-0.3*a)
		"falling_hit":
			var radius=(0.24+0.76*(1.0-pow(1-q,3)))*Battle.MARK_RADIUS
			draw_arc(p,radius,0,TAU,44,fade(Color("ff421e"),1.0-q*q),2.6)
			draw_arc(p,radius-2,0,TAU,44,fade(Color("ffe598"),1.0-q),1.4)
			aura(p,w*1.42,Color(1,0.43,0.05,0.82*(1-q)))
			magic(4,mini(6,1+int(q*6)),p-Vector2(0,5),w*0.89,1.0)
			if q<0.5:
				magic(2,2+int(q*5),p-Vector2(0,6),w*0.84,1.0-q)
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

func fire_stone(p:Vector2,angle:float,w:float,scale_factor:float,frame:int):
	# Anchor the rock (rather than the middle of its tail) to the landing.
	draw_set_transform(p,angle,Vector2.ONE*scale_factor)
	aura(Vector2.ZERO,w*1.4,Color(1.0,0.43,0.07,0.45))
	magic(0,frame,Vector2(-w*0.29,0),w,1.0,0.67)
	var r=w*0.16
	draw_circle(Vector2.ZERO,r,Color("39171d"))
	draw_circle(Vector2(-0.08*r,0),r*0.84,Color("ac3415"))
	draw_circle(Vector2(0.12*r,0.14*r),r*0.69,Color("4a1c1e"))
	var seam=PackedVector2Array([Vector2(-0.8*r,0.19*r),Vector2(-0.28*r,0.35*r),
		Vector2(-0.09*r,-0.15*r),Vector2(0.27*r,-0.32*r),Vector2(0.4*r,-0.76*r)])
	draw_polyline(seam,Color("ff7023"),r*0.25)
	draw_line(seam[1],seam[2],Color("ffe06b"),r*0.15)
	draw_circle(Vector2(0.43*r,0.4*r),r*0.14,Color("ffb22b"))

func projectiles():
	for m in b.meteors:
		if m.left>Battle.FALL_TIME:
			continue
		var q=1.0-m.left/Battle.FALL_TIME
		var v=Vector2(m.drift,-282)
		var pos:Vector2=m.p+v*(1.0-0.54*q-0.46*q*q)
		if pos.y*zoom+origin.y< -20:
			continue
		fire_stone(origin+pos*zoom,(-v).angle(),58*m.scale,zoom,5+int(q*18)%3)
		world_transform()
		for k in 3:
			var step=fposmod(b.ticks*4+k*0.33,1.0)
			var c=pos+v*(step*0.22)+Vector2(8*sin(k*4.7+b.ticks*9),0)
			diamond(c,1.8-step,fade(GOLD,1.0-step))
	if b.action=="ember" and not b.fired:
		var q=b.charge
		var center=b.pos+b.face*(20+q*11)-Vector2(0,28)
		var width=18+q*33+sin(b.ticks*10.0)*1.8
		aura(center,width*2.55,Color(1,0.36,0.04,0.67))
		magic(7,3+int(b.ticks*14)%5,center,width,1.0,1.0)
		draw_circle(center,2+q*4,Color("fff5a2"))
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
		var p=bullet.p-Vector2(0,16)
		if bullet.orb:
			var q=bullet.energy
			var a=clampf(bullet.age/0.11,0,1)
			p+=(bullet.v.normalized()*(11+q*11)-Vector2(0,12))*(1-a)
			var width=47+q*47
			aura(p,width*1.7,Color(1,0.33,0.04,0.64))
			draw_set_transform(origin+p*zoom,bullet.v.angle(),Vector2(zoom,zoom))
			magic(0,5+int(bullet.age*22)%3,-Vector2(width*0.27,0),width,1.0,0.85)
			magic(7,4+int(bullet.age*15)%4,Vector2.ZERO,width*0.48,1.0,1.0)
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
		if f.name in ["scorch","crater","ghost","dust","halo"]:
			special(f)
	spell_targets()
	objects()
	projectiles()
	for f in b.effects:
		if not f.name in ["scorch","crater","ghost","dust","halo"]:
			special(f)
	screen_transform()
	weather_layer()
	world_ui()

