extends RefCounted
## Original Ace art. A pose is [sheet, cell, mirrored]. Time and distance
## select one of eight cells, independently of the display refresh rate.
const WHITE=Color.WHITE
const HOT=Color("ff812c")
const GOLD=Color("ffe590")
const BLUE=Color("60fff0")
const RED=Color("ff3832")
const ICONS=preload("res://assets/ace_icons.png")
const FLAMES=[preload("res://assets/ace_pyre.png"),preload("res://assets/ace_pyre2.png")]
const SOLAR=[preload("res://assets/ace_solar.png"),preload("res://assets/ace_solar2.png")]
const SHEETS={
	"rising":preload("res://assets/ace_rising.png"),
	"stroll":preload("res://assets/ace_stroll.png"),
	"summon":preload("res://assets/ace_summon.png"),
	"hold":preload("res://assets/ace_hold.png"),
	"run":preload("res://assets/ace_run.png"),
	"back":preload("res://assets/ace_back.png"),
	"walk":preload("res://assets/ace_walk.png"),
	"walkback":preload("res://assets/ace_walkback.png"),
	"idle":preload("res://assets/ace_idle.png"),
	"diagonal":preload("res://assets/ace_diagonal.png"),
	"combo":preload("res://assets/ace_combo.png"),
	"attack":preload("res://assets/ace_attack.png"),
	"dash":preload("res://assets/ace_dash.png"),
	"spin":preload("res://assets/ace_spin.png"),
	"sun":preload("res://assets/ace_sun.png"),
}
const SCALE={"rising":0.38,"stroll":0.358,"summon":0.375,"hold":0.367,"run":0.354,"back":0.366,"walk":0.356,"walkback":0.375,"idle":0.358,"diagonal":0.364,"combo":0.358,"attack":0.377,"dash":0.398,"spin":0.375,"sun":0.38}
# Stable hips and soles, including different margins on each row.
const ANCHOR={
	"rising":[Vector2(77,148),Vector2(77,148),Vector2(79,148),Vector2(81,149),Vector2(82,141),Vector2(77,136),Vector2(75,146),Vector2(78,149),Vector2(80,147),Vector2(80,148),Vector2(75,147),Vector2(72,148),Vector2(73,148),Vector2(73,148),Vector2(72,148),Vector2(71,148)],
	"stroll":[Vector2(91,150),Vector2(92,150),Vector2(93,150),Vector2(92,150),Vector2(93,149),Vector2(92,148),Vector2(93,149),Vector2(93,149),
		Vector2(85,149),Vector2(85,149),Vector2(85,149),Vector2(86,148),Vector2(85,149),Vector2(85,148),Vector2(84,149),Vector2(86,149)],
	"summon":[Vector2(83,151),Vector2(83,151),Vector2(84,150),Vector2(79,150),Vector2(80,150),Vector2(76,150),Vector2(75,150),Vector2(79,150),
		Vector2(84,143),Vector2(84,143),Vector2(83,143),Vector2(78,147),Vector2(79,148),Vector2(77,148),Vector2(82,148),Vector2(85,148)],
	"hold":[Vector2(83,148),Vector2(81,148),Vector2(80,148),Vector2(81,148),Vector2(79,147),Vector2(81,147),Vector2(82,147),Vector2(83,147),
		Vector2(83,148),Vector2(80,148),Vector2(79,148),Vector2(79,148),Vector2(80,148),Vector2(81,148),Vector2(79,148),Vector2(79,148)],
	"run":[Vector2(87,144),Vector2(87,151),Vector2(87,151),Vector2(87,139),Vector2(87,145),Vector2(87,150),Vector2(87,150),Vector2(87,141),
		Vector2(82,150),Vector2(82,148),Vector2(82,151),Vector2(82,145),Vector2(82,151),Vector2(82,149),Vector2(82,149),Vector2(82,143)],
	"back":[Vector2(83,149),Vector2(83,149),Vector2(83,144),Vector2(83,149),Vector2(83,148),Vector2(83,148),Vector2(83,148),Vector2(83,148),
		Vector2(83,146),Vector2(83,146),Vector2(83,146),Vector2(83,146),Vector2(83,147),Vector2(83,147),Vector2(83,147),Vector2(83,147)],
	"walk":[Vector2(87,148),Vector2(87,150),Vector2(87,150),Vector2(87,147),Vector2(87,149),Vector2(87,150),Vector2(87,150),Vector2(87,145),
		Vector2(82,150),Vector2(82,150),Vector2(82,149),Vector2(82,146),Vector2(82,149),Vector2(82,149),Vector2(82,149),Vector2(82,148)],
	"walkback":[Vector2(90,149),Vector2(89,149),Vector2(86,149),Vector2(83,149),Vector2(90,145),Vector2(88,147),Vector2(86,147),Vector2(82,145),
		Vector2(87,141),Vector2(82,141),Vector2(78,140),Vector2(82,142),Vector2(85,136),Vector2(81,136),Vector2(78,136),Vector2(78,132)],
	"idle":[Vector2(96,150),Vector2(91,150),Vector2(87,150),Vector2(86,150),Vector2(99,150),Vector2(97,150),Vector2(91,150),Vector2(86,150),
		Vector2(86,147),Vector2(82,147),Vector2(79,147),Vector2(77,147),Vector2(88,147),Vector2(84,147),Vector2(80,147),Vector2(76,147)],
	"diagonal":[Vector2(84,152),Vector2(84,149),Vector2(84,149),Vector2(84,145),Vector2(84,151),Vector2(84,148),Vector2(84,149),Vector2(84,147),
		Vector2(79,150),Vector2(79,147),Vector2(79,146),Vector2(79,150),Vector2(79,148),Vector2(79,144),Vector2(79,146),Vector2(79,146)],
	"combo":[Vector2(82,144),Vector2(85,150),Vector2(85,150),Vector2(83,143),Vector2(78,144),Vector2(79,148),Vector2(80,148),Vector2(78,144),
		Vector2(84,150),Vector2(83,150),Vector2(82,145),Vector2(82,149),Vector2(78,148),Vector2(78,148),Vector2(78,147),Vector2(78,147)],
	"attack":[Vector2(86,150),Vector2(82,149),Vector2(80,149),Vector2(81,149),Vector2(85,145),Vector2(81,145),Vector2(80,145),Vector2(82,145),
		Vector2(87,146),Vector2(82,146),Vector2(80,146),Vector2(79,146),Vector2(85,146),Vector2(82,146),Vector2(80,145),Vector2(80,146)],
	"dash":[Vector2(83,146),Vector2(83,145),Vector2(83,145),Vector2(83,145),Vector2(83,146),Vector2(83,146),Vector2(83,146),Vector2(83,145),
		Vector2(75,135),Vector2(76,135),Vector2(76,135),Vector2(76,136),Vector2(77,130),Vector2(78,137),Vector2(77,133),Vector2(78,134)],
	"spin":[Vector2(79,145),Vector2(82,147),Vector2(82,149),Vector2(78,149),Vector2(83,148),Vector2(80,148),Vector2(68,146),Vector2(76,147),
		Vector2(82,151),Vector2(82,136),Vector2(80,141),Vector2(81,138),Vector2(82,145),Vector2(78,133),Vector2(73,146),Vector2(77,146)],
	"sun":[Vector2(83,145),Vector2(83,145),Vector2(83,145),Vector2(83,145),Vector2(83,145),Vector2(83,145),Vector2(83,145),Vector2(83,145),
		Vector2(83,145),Vector2(83,145),Vector2(83,145),Vector2(83,145),Vector2(83,146),Vector2(83,146),Vector2(83,146),Vector2(83,146)],
}

static func icon(c,id:int,p:Vector2,w:float,tint:Color=WHITE):
	c.cut(ICONS,id%3,id/3,ICONS.get_size()/3.0,p,Vector2.ONE*w,tint)
	c.draw_arc(p,w*0.474,0,TAU,48,Color("e8aa51")*tint,1.3,true)

# Alternate the principal frames and the in-betweens on two four-column sheets.
static func effect(c,row:int,frame:int,p:Vector2,w:float,alpha:float=1.0,sy:float=1.0,tint:Color=WHITE):
	var tex=(FLAMES if row<4 else SOLAR)[frame%2]
	c.cut(tex,(frame%8)/2,row%4,tex.get_size()/4.0,p,Vector2(w,w*sy),c.fade(tint,alpha))

static func rotate_fx(c,row:int,frame:int,p:Vector2,angle:float,w:float,alpha:float=1.0,sy:float=1.0,tint:Color=WHITE):
	c.draw_set_transform(c.origin+p*c.zoom,angle,Vector2.ONE*c.zoom)
	effect(c,row,frame,Vector2.ZERO,w,alpha,sy,tint)
	c.world_transform()

static func sprite(c,pose:Array,p:Vector2,tint:Color=WHITE):
	var key=pose[0]
	var id=pose[1]
	var tex=SHEETS[key]
	var side=tex.get_width()/4.0
	var pivot=ANCHOR[key][id]
	var scale=SCALE[key]
	if pose[2]:
		pivot.x=side-pivot.x
	var start=p-(pivot-Vector2.ONE)*scale
	var wh=Vector2(-1 if pose[2] else 1,1)*(side-2)*scale
	var region=Rect2(Vector2(id%4,id/4)*side+Vector2.ONE,Vector2.ONE*(side-2))
	# On the second vertical stride the opposite foot leads. Reflect the
	# boots below the sash only, so the scarf keeps trailing on the same side.
	if (key in ["run","walk","stroll"] and id>=12) or (key in ["walkback","back"] and id in [4,5,6,7]):
		var line=94.0
		var half=line*scale
		c.draw_texture_rect_region(tex,Rect2(start,Vector2(wh.x,half)),Rect2(region.position,Vector2(region.size.x,line)),tint)
		var base=Vector2(p.x-(side-pivot.x-1)*scale,start.y+half)
		var boots=Rect2(region.position+Vector2(0,line),region.size-Vector2(0,line))
		c.draw_texture_rect_region(tex,Rect2(base,Vector2(-wh.x,wh.y-half)),boots,tint)
		return
	c.draw_texture_rect_region(tex,Rect2(start,wh),region,tint)

static func timing(b) -> int:
	var a=b.ace
	match b.action:
		"idle": return mini(7,int(a.perch_phase()*5)) if a.perching() else int(b.ticks*6.5)%8
		"run": return int(b.anim)%8
		"hit": return mini(7,int(b.elapsed*8/0.30))
		"dead": return mini(7,int(b.elapsed*8/0.85))
		"fist","sun":
			if b.fired: return clampi(int((b.elapsed-a.release_at)*8/0.32),0,7)
			return int(b.elapsed*8)%8
	return clampi(int(b.elapsed*8/a.TIME.get(b.action,1)),0,7)

static func pose(b,d:int,frame:int) -> Array:
	var side=d==1 or d==3
	var flip=d==3
	var offset=8 if d==0 else 0
	var attack="dash" if d==2 else "attack"
	var rest="back" if d==2 else "idle"
	var base=0 if side else 8
	var a=b.ace
	match b.action:
		"idle":
			if a.perching(): return ["rising",8+frame,b.face.x<0]
		"run":
			if a.walk:
				return ["walkback" if d==2 else "stroll",offset+frame,flip]
			if d!=2 and b.velocity.length()>0 and b.velocity.length()<116 and minf(absf(b.face.x),absf(b.face.y))<=0.37:
				return ["walk",offset+frame,flip]
			if minf(absf(b.face.x),absf(b.face.y))>0.37:
				return ["diagonal",(8 if b.face.y<0 else 0)+frame,b.face.x<0]
			return ["back" if d==2 else "run",offset+frame,flip]
		"hit": return ["walkback",8+frame,flip] if frame<4 else [rest,base+frame,flip]
		"dead": return ["walkback",8+frame,flip]
		"jab","fist":
			if b.action=="jab" and a.streak==2: return ["spin",frame,b.face.x<0]
			if b.action=="jab" and a.streak==3: return ["rising",frame,b.face.x<0]
			if b.velocity.length()>5 and not (b.action=="fist" and b.fired):
				# Keep the opposite foot passing while throwing a punch.
				var step=int(b.anim)%8
				if side:
					return ["combo",step,flip]
				if step<4: return ["combo",(12 if d==2 else 8)+step,false]
				return ["back" if d==2 else "run",offset+step,false]
			if b.action=="jab": return [attack,offset+frame,flip]
			if b.fired:
				if side: return ["summon",8+frame,flip]
				if frame<4: return [attack,offset+4+frame,flip]
				return [rest,base+frame,flip]
			if side: return ["hold",8+frame,flip]
			if frame<4: return [rest,base+frame,flip]
			return [attack,offset+frame-4,flip]
		"rush":
			if not side: return ["back" if d==2 else "run",offset+frame,false]
			return ["dash",8+frame,flip]
		"spin": return ["spin",frame,b.face.x<0]
		"flock": return ["summon",frame,b.face.x<0]
		"parry": return ["sun",8+frame,b.face.x<0]
		"sun":
			if b.fired:
				return ["sun",[5,4,3,2,6,7,1,0][frame],b.face.x<0]
			return ["hold",frame,b.face.x<0]
		"dive": return ["spin",8+frame,b.face.x<0]
	return [rest,base+frame,flip]

static func height(b) -> float:
	if b.action=="jab" and b.ace.streak==3: return 12*sin(PI*smoothstep(0.08,0.29,b.elapsed))
	if b.action=="dive":
		return sin(PI*smoothstep(0.1,0.68,b.elapsed))*86.0
	if b.action=="spin": return 12*sin(PI*b.elapsed/0.64)
	if b.action=="rush": return 5*sin(PI*b.elapsed/b.ace.TIME.rush)
	if b.action=="run" and not b.ace.walk:
		return 2.25*maxf(0.0,cos(b.anim*PI*0.5+0.54))
	return 0.0

static func hero(c):
	var b=c.b
	var a=b.ace
	var p=b.pos-Vector2(0,height(b))
	var tint=WHITE
	if b.invincible>0 and b.action not in ["rush","dive","dead"]:
		tint=Color(1.32,1.22,1.22,0.82+0.15*cos(b.ticks*39))
	var fire=BLUE if a.overdrive>0 else HOT
	if b.action=="dive" and not b.fired:
		effect(c,5,timing(b),p-Vector2(0,33),123+height(b)*0.53,0.92)
	if a.overdrive>0 and b.hp>0:
		c.aura(p-Vector2(0,24),80,c.fade(BLUE,0.64))
		wisps(c,p,20,52,9,BLUE)
	if a.charging(b) or b.action in ["rush","parry","flock"]:
		c.aura(p-Vector2(0,21),87,c.fade(fire,0.49))
	if a.overdrive>0: effect(c,5,timing(b),p-Vector2(0,30),94,0.77,1.0,BLUE)
	sprite(c,pose(b,c.hero_row(b.face),timing(b)),p,tint)
	if b.hp>0 and not a.pet.is_zero_approx():
		effect(c,5,int(b.ticks*14)%8,a.pet,31,0.95,1.0,BLUE if a.feather>0 else WHITE)
		if a.feather>0: c.draw_arc(a.pet,16,0,TAU,24,BLUE,1.2)

static func mark(c,p:Vector2,r:float,q:float,opacity:float=1.0):
	# Red stays on the damage boundary. The moving inner ring times the hit.
	c.draw_circle(p,r,c.fade(Color("fa1022"),opacity*(0.095+0.07*q)))
	c.draw_arc(p,r,0,TAU,64,c.fade(Color("800d22"),opacity),3.9,true)
	c.draw_arc(p,r,0,TAU,64,c.fade(RED,opacity),2.4,true)
	c.draw_arc(p,r*(0.12+q*0.85),0,TAU,56,c.fade(Color("fff0a4"),opacity*0.79),1.45,true)
	for i in 8:
		var angle=i*PI/4+c.t*0.48
		c.draw_arc(p,r*0.91,angle-0.15,angle+0.15,9,c.fade(Color("ff6648"),opacity),1.75,true)
		c.diamond(p+Vector2.from_angle(angle)*r,3.1,c.fade(GOLD,opacity))
	c.draw_arc(p,5,0,TAU,16,c.fade(RED,opacity),2)

static func wisps(c,p:Vector2,w:float,h:float,count:int,tint:Color):
	for i in count:
		var ratio=fposmod(i*0.741+c.b.ticks*(1.2+(i%4)*0.14),1.0)
		var point=p+Vector2(sin(i*13.7+ratio*3.0)*w*(1-ratio*0.36),-ratio*h)
		c.diamond(point,(0.9+0.55*(i%3))*(1-0.3*ratio),c.fade(GOLD if i%3==0 else tint,1-ratio*ratio))

static func ground(c):
	var b=c.b
	var a=b.ace
	var tick=int(16*b.ticks)
	for pool in a.pools:
		var opacity=minf(1,pool.left*2.9)
		c.aura(pool.p,pool.r*2.5,c.fade(HOT,0.66*opacity),0.82)
		c.draw_circle(pool.p,pool.r,Color(0.66,0.13,0.01,0.19*opacity))
		effect(c,3,tick,pool.p-Vector2(0,pool.r*0.32),pool.r*2.24,opacity*0.86)
		wisps(c,pool.p,pool.r*0.84,pool.r*0.8,6,HOT)
	for m in a.marks:
		mark(c,m.p,m.r,1-m.left/0.72)
	if not a.active: return
	match b.action:
		"sun":
			if not b.fired:
				mark(c,a.goal,84+a.charge*83,a.charge)
		"dive":
			if not b.fired: mark(c,a.goal,a.DIVE_RADIUS,b.elapsed/0.68)
		"spin":
			mark(c,b.pos,105,fmod(b.elapsed/0.16,1.0),0.79)
			effect(c,6,tick*2,b.pos,225,0.90,1.4)
		"rush":
			c.draw_line(a.start,a.goal,Color("ff6c2d72"),12)
		"jab","fist":
			if (b.fired and b.action=="fist") or b.elapsed==0: return
			var end=b.preview_end
			var start=b.pos+b.face*13
			if b.action=="jab" and b.fired:
				# Retain a steady lane while a held attack is recovering.
				end=b.pos+b.face*maxf(0.0,(end-b.pos).dot(b.face))
			var side=b.face.orthogonal()*(7+9*a.charge)
			if (end-start).dot(b.face)>1:
				var pts=PackedVector2Array([start-side*0.5,end-side,end+b.face*10,end+side,start+side*0.5])
				c.draw_colored_polygon(pts,Color("ff201538"))
				c.draw_polyline(pts,Color("ff4936dc"),1.3,true)
			if b.action=="fist": mark(c,end,52+a.charge*58,a.charge)

static func orb(c,p:Vector2,r:float,q:float):
	var t=c.b.ticks
	c.aura(p,r*2.3,Color(1,0.38,0.05,0.77))
	rotate_fx(c,4,int(t*15),p,t*1.7,r)
	for i in 12:
		var d=fposmod(i*0.427+t*1.25,1.0)
		var vec=Vector2.from_angle(t*1.1+i*2.65-d*0.82)
		var v=p+vec*(0.39+0.55*(1-d))*r
		c.diamond(v,1+d*2,c.fade(BLUE if q>=1 and i%2==1 else GOLD,sin(d*PI)))
	if q>=1:
		for i in 3:
			var angle=-t*3+i*TAU/3
			c.draw_arc(p,r*0.51,angle,angle+1.02,16,BLUE,1.2,true)

static func effects(c):
	var b=c.b
	var a=b.ace
	var tick=int(18*b.ticks)
	for e in b.enemies:
		var n=e.get("scorch",0)
		if e.hp<=0 or n<=0: continue
		var w=25+6*n+e.kind*11
		c.aura(e.p-Vector2(0,10),w*1.6,Color("ff622780"))
		effect(c,0,tick+e.kind,e.p-Vector2(0,w*0.40),w,0.76)
		wisps(c,e.p,w*0.35,w,5,HOT)
		for i in n:
			var p=e.p+Vector2((i-(n-1)*0.5)*6,4)
			c.diamond(p,3.65,Color("8e2313"))
			c.diamond(p,2.31,GOLD)
	for f in a.bolts:
		var p=f.p-Vector2(0,18)
		var w=50+48*f.power if f.kind=="fist" else 42 if f.beat==3 else 32
		if f.blue:
			c.aura(p,111,c.fade(BLUE,0.8))
			rotate_fx(c,5,int(f.age*21),p,f.dir.angle()+PI*0.5,84,1,1,BLUE)
		elif f.kind=="bird":
			p.y-=7+sin(f.age*18)*4.0
			c.aura(p,58,Color("ff7b29c0"))
			rotate_fx(c,5,int(f.age*21),p,f.dir.angle()+PI*0.5,54)
		else:
			c.aura(p,w,Color("ff9226aa"))
			rotate_fx(c,2,int(f.age*22),p-f.dir*w*0.20,f.dir.angle(),w)
	for m in a.marks:
		var x=1.0-m.left/0.72
		var p=m.start.lerp(m.p,x)-Vector2(0,sin(PI*x)*70)
		orb(c,p,65+72*m.q+23*x,m.q)
	if not a.active: return
	var p=b.pos-Vector2(0,24+height(b))
	if a.guard>0:
		c.aura(p,106,Color("35d7e448"))
		for i in 4:
			var angle=b.ticks*3.5+i*PI/2
			c.draw_arc(p,38,angle,angle+1.32,21,BLUE,2.1,true)
			c.diamond(p+Vector2.from_angle(angle)*38,4,GOLD)
		c.draw_arc(p,43,-PI/2,-PI/2+TAU*a.guard/1.32,40,Color("a3fffbb0"),1.3,true)
	match b.action:
		"fist","jab":
			if b.fired:
				if b.action=="jab" and b.elapsed<0.24:
					effect(c,1,timing(b),p+b.face*14,38,0.88)
			elif b.action=="fist":
				orb(c,p+b.face*(14+10*a.charge),19+a.charge*29,a.charge)
		"sun":
			if not b.fired:
				orb(c,b.pos-Vector2(0,72+a.charge*27),48+82*a.charge,a.charge)
				wisps(c,b.pos,28,78,13,GOLD)
		"flock":
			wisps(c,b.pos,22,64,10,GOLD)
			if a.stage<3: effect(c,5,timing(b),p-Vector2(0,30),65,0.92)
		"spin":
			rotate_fx(c,1,timing(b),p,b.elapsed*TAU*3,148,0.78)
		"rush":
			rotate_fx(c,1,timing(b),p-b.face*14,b.face.angle(),85,0.91)

const FX=["tag","flare_ring","cinders","sunburst","phoenix","afterimage","footfire"]
static func special(c,f):
	var q=f.time/f.duration
	var frame=mini(7,int(q*8))
	var p=f.p
	var w=f.size
	var opacity=minf(1.0,3.25*(1-q))
	match f.name:
		"tag":
			effect(c,6,frame,p,w*(1+q),opacity)
			wisps(c,p,29,80,17,f.tint)
		"footfire":
			effect(c,0,frame,p-Vector2(0,5),w*(1+q),0.85*(1-q))
		"afterimage":
			var shadow=["dash",8+frame,f.v.x<0]
			if absf(f.v.y)>absf(f.v.x):
				shadow=["back",frame,false] if f.v.y<0 else ["run",8+frame,false]
			sprite(c,shadow,p,Color(1.5,0.61,0.23,(1.0-q)*0.66))
		"flare_ring":
			var r=w*0.5*(1-pow(1-q,3))
			c.draw_arc(p,maxf(1.0,r),0,TAU,54,c.fade(f.tint,1-q),1.0+3*(1-q),true)
			for i in 12:
				c.diamond(p+Vector2.from_angle(i*PI/6+q*0.46)*r,2.3,c.fade(GOLD,1-q))
		"cinders":
			effect(c,7,frame,p-Vector2(0,w*0.33),w,opacity)
			wisps(c,p,w*0.28,w*0.81,9,HOT)
		"sunburst","phoenix":
			c.aura(p,w*1.74,c.fade(HOT,opacity*0.92))
			effect(c,6,frame,p,w*(1.08+q*0.38),opacity,1.2)
			effect(c,7,frame,p-Vector2(0,w*0.31),w*1.16,opacity)
			if f.name=="phoenix":
				effect(c,5,frame,p-Vector2(0,55+q*87),w*1.12,opacity)
			for i in 26:
				var v=Vector2.from_angle(i*2.4)*w*(0.27+0.08*(i%4))
				var end=p+v*(1-pow(1-q,2))-Vector2(0,30*sin(q*PI))
				c.draw_line(end,end-v*0.075,c.fade(GOLD if i%2==0 else HOT,opacity),1.8,true)

static func hud(c):
	var b=c.b
	if not b.ace.charging(b): return
	var q=b.ace.charge
	var label="ĐẠI NHẬT" if b.action=="sun" else "HỎA QUYỀN"
	label="THẢ ĐỂ TUNG CHIÊU" if q>=1 else label+"  %d%%"%int(100*q)
	var p=c.origin+b.pos*c.zoom
	var center=p+Vector2(0,36 if p.y<c.size.y-79 else -124)
	center.x=clampf(center.x,112,c.size.x-112)
	c.text_at(label,center,18,BLUE if q>=1 else GOLD)
	c.draw_rect(Rect2(center+Vector2(-71,12),Vector2(142,11)),Color("2a1424"))
	c.draw_rect(Rect2(center+Vector2(-69,14),Vector2(138*q,7)),BLUE if q>=1 else HOT)
