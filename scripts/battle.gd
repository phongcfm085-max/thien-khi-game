extends RefCounted
## Combat runs at a fixed 60 Hz, separately from the view and input layer.
const Ace = preload("res://scripts/ace.gd")
var ace=Ace.new()
const Forest = preload("res://scripts/forest.gd")
const COOLDOWN = {"bolt":0.34,"ember":4.0,"fire":2.35,"arc":1.65,"ward":7.0,"nova":11.0,"dash":0.85,"meteor":9.0}
const COST = {"bolt":0,"ember":32,"fire":24,"arc":14,"ward":20,"nova":72,"dash":0,"meteor":50}
const CHARGE_TIME = 1.15
const ORB_RANGE = 336.0
const HIT_RADII = [18.0,21.0,32.0]
const RAIN_WINDUP = 0.35
const MARK_RADIUS = 49.0
const MARK_TIME = 0.79
const FALL_TIME = 0.45
# Interleave the centre, flanks and back line. Each mark is locked to the
# ground at spawn, even if the caster moves, attacks or casts another spell.
const RAIN_PATTERN = [
	Vector2(0,0), Vector2(-107,65), Vector2(111,-61), Vector2(-52,-111),
	Vector2(65,41), Vector2(-146,-45), Vector2(4,132), Vector2(170,9),
	Vector2(-74,-22), Vector2(38,-141), Vector2(-121,107), Vector2(116,88),
	Vector2(-15,23), Vector2(-158,14), Vector2(53,-54), Vector2(-108,-97),
	Vector2(53,126), Vector2(-51,80), Vector2(138,-24), Vector2(-8,-152),
	Vector2(-80,-38), Vector2(96,33), Vector2(-90,137), Vector2(18,-9)
]
const MAX_HP = 150
const REACH = 237.0
const PALETTE = [Color("b9fb72"),Color("ffc689"),Color("8fedff")]
const RANKS = ["Slime rêu", "Dã thú", "Hộ vệ thạch anh"]
var map = Forest.new()
var wave=0
var drain=false
var drain_hits=0
var round_end=-1.0
var pace=1.0
var pos = Forest.START
var face = Vector2.RIGHT
var velocity = Vector2.ZERO
var dash_dir = Vector2.RIGHT
var knock = Vector2.ZERO
var shield = 0.0
var shield_time = 0.0
var dash_dest = Vector2.ZERO
var hp = MAX_HP
var mp = 100.0
var action = "idle"
var elapsed = 0.0
var anim = 0.0
var invincible = 0.0
var ticks = 0.0
var cooldown = {"bolt":0.0,"ember":0.0,"fire":0.0,"arc":0.0,"ward":0.0,"nova":0.0,"dash":0.0,"meteor":0.0}
var queue = ""
var buffer = 0.0
var target = {}
var aim = Vector2.ZERO
var fired = false
var enemies = []
var shots = []
var meteors = []
var rain_center = Vector2.ZERO
var rain_angle = 0.0
var charge_held = false
var charge_dir = Vector2.ZERO
var bolt_dir = Vector2.ZERO
var preview_end = Vector2.ZERO
var preview_dir = Vector2.ZERO
var preview_until = 0.0
var charge = 0.0
var release_time = 0.0
var hazards = []
var effects = []
var numbers = []
var drops = []
var sounds = []
var killed = 0
var boss = {}
var boss_start = -1.0
var phase = 0
var heart = Vector2.ZERO
var heart_delay = 0.0
var opened = false
var shrine_cd = 0.0
var state = "playing"
var message = ""
var message_t = 0.0
var shake = 0.0
var flash = 0.0
var red = 0.0
var freeze = 0.0
var combo = 0
var combo_time = 0.0
var best_combo = 0
var damage_dealt = 0
var trail = 0.0
var wind = Vector2.ZERO
var notice = ""
var notice_t = 0.0
var assist = Vector2.ZERO
var path_cd = 0.0
var rng = RandomNumberGenerator.new()

func _init(seed_value:int=0):
	if seed_value:
		rng.seed = seed_value
	else:
		rng.randomize()
	spawn(0,Vector2(329,548))
	spawn(0,Vector2(394,589))
	spawn(0,Vector2(451,550))
	spawn(1,Vector2(605,425))
	spawn(1,Vector2(733,390))
	pos = Forest.START
	assist = enemies[0].p

func spawn(kind:int,p:Vector2) -> Dictionary:
	var health = [54,126,540][kind]
	var e = {"kind":kind, "p":p, "home":p, "hp":health, "maxhp":health,
		"timer":rng.randf_range(0.0,0.6), "mode":"idle", "look":Vector2.DOWN,
		"alert":false, "hurt":0.0, "recovery":0.45, "move":Vector2.ZERO,
		"route":PackedVector2Array(), "next":0.0, "aim":p, "swing":0,
		"struck":false, "windup":0.0, "radius":0.0, "knock":Vector2.ZERO}
	enemies.append(e)
	return e

func toast(s:String,duration:float=2.4):
	message = s
	message_t = duration

func sound(name:String):
	sounds.append(name)

func fx(kind:String,p:Vector2,duration:float,size:float,color:Color=Color.WHITE,dir:Vector2=Vector2.ZERO):
	effects.append({"name":kind,"p":p,"time":0.0,"duration":duration,"size":size,"tint":color,"v":dir})

func sparks(p:Vector2,count:int,col:Color,power:float=72.0):
	for i in count:
		var v = Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(power*0.2,power)
		fx("spark",p,rng.randf_range(0.18,0.49),rng.randf_range(0.9,2.4),col,v)

func number(p:Vector2,value:String,c:Color,big:bool=false,sidebar:bool=false):
	numbers.append({"p":p+Vector2(rng.randf_range(-5,5),-6),"time":0.0,"text":value,"tint":c,"big":big,"sidebar":sidebar})

func focus_point() -> Vector2:
	if not heart.is_zero_approx():
		return heart
	var near = nearest(2500.0,false)
	return near.p if near else Forest.BOSS

func nearest(limit:float,visible:bool=true) -> Dictionary:
	var found = {}
	for e in enemies:
		if e.hp <= 0:
			continue
		var d = pos.distance_to(e.p)
		if d <= limit and (not visible or map.clear_way(pos,e.p,0)):
			limit = d
			found = e
	return found

func interaction() -> String:
	if wave: return ""
	if not opened and pos.distance_to(Forest.CHEST) < 56.0:
		return "chest"
	if shrine_cd <= 0 and pos.distance_to(Forest.SHRINE) < 58.0:
		return "heal"
	return ""

func interact():
	match interaction():
		"chest":
			opened = true
			sound("pickup")
			toast("Bùa Hồng Liên   •   Sát thương +25%")
			fx("halo",Forest.CHEST,0.65,87,Color("fff3a1"))
			sparks(Forest.CHEST-Vector2(0,12),22,Color("ffde6e"))
			mp = 100
		"heal":
			hp = MAX_HP
			mp = 100
			shrine_cd = 18.0
			sound("pickup")
			toast("Đền cổ đã hồi đầy máu và mana")
			fx("halo",pos,0.65,100,Color("7cffd4"))
			sparks(pos,24,Color("afffeb"))

func press(key:String):
	if state != "playing" or hp <= 0:
		return
	if key == "use":
		interact()
		return
	if ace.active:
		ace.cast(self,key)
		return
	if COOLDOWN.has(key):
		if mp < COST[key]:
			toast("Cần %d mana" % COST[key],0.95)
			return
		queue = key
		buffer = 0.65 if key=="ember" else 0.47

func begin_charge():
	if ace.active: return ace.cast(self,"ember")
	if state!="playing" or hp<=0 or action not in ["idle","run","bolt","arc","fire"]:
		return false
	if cooldown.ember>0 or mp<COST.ember:
		toast("Cần 32 MP" if mp<COST.ember else "Đang hồi chiêu",0.85)
		return false
	if action=="bolt":
		enter("idle")
	charge_dir=Vector2.ZERO
	charge_held=true
	press("ember")
	return true

func cancel_charge():
	if ace.active: ace.cancel(self)
	charge_held=false
	charge_dir=Vector2.ZERO
	if queue=="ember":
		queue=""
	if action=="ember" and not fired:
		enter("idle")

func enter(key:String):
	# Refund an interrupted cast once, even on a touch-directed dash.
	if action in ["ember","fire"] and not fired:
		mp=minf(100.0,mp+COST[action])
		cooldown[action]=0.0
		charge_held=false
	action = key
	elapsed = 0.0
	fired = false

func start_move(key:String,move:Vector2):
	if key=="ward":
		queue=""
		raise_ward()
		return
	if cooldown[key] > 0 or mp < COST[key]:
		return
	if action in ["fall","rise","nova","meteor","dash","dead"]:
		return
	if not action in ["idle","run"] and key != "dash":
		return
	if key == "dash":
		dash_dir = move.normalized() if move.length() > 0.05 else face
		dash_dest = pos + dash_dir*153.0
		face = dash_dir
		invincible = 0.33
		sound("dash")
		trail = 0.0
	else:
		var reach=ORB_RANGE if key=="ember" else REACH
		target = nearest(REACH+360,false) if key in ["nova","meteor"] else nearest(reach)
		if not target and key not in ["nova","meteor"]:
			target = nearest(reach,false)
		aim = target.p if target else pos+face*128.0
		if pos.distance_to(aim) > 0.5:
			face = pos.direction_to(aim)
		if key in ["nova","meteor"]:
			sound("charge" if key=="nova" else "light")
			wind = pos
			invincible = 1.78 if key=="nova" else 0.96
		elif key=="ember":
			charge=0.0
			sound("light")
		elif key=="fire":
			sound("light")
		elif key=="arc":
			sound("flare")
	if key == queue:
		queue = ""
	mp = maxf(0,mp-COST[key])
	cooldown[key] = 0.0 if key=="ember" else COOLDOWN[key]
	enter(key)

func point_shot(direction:Vector2):
	if not direction.is_zero_approx():
		target={}
		face=direction.normalized()
		return
	if not target or target.hp<=0:
		target=nearest(340.0 if action=="fist" else ORB_RANGE if action=="ember" else REACH)
	if target and target.hp>0:
		aim=target.p
		if not pos.is_equal_approx(aim):
			face=pos.direction_to(aim)

# A short-lived forecast for the ground indicator. Skip the repeated terrain
# queries between updates unless the player changes aim.
func preview_shot():
	if ticks<preview_until and face.dot(preview_dir)>0.999 and elapsed>0.0:
		return
	preview_until=ticks+0.066
	preview_dir=face
	var length=9.0+(ORB_RANGE if action=="ember" else REACH+32.0)
	if ace.active: length=350.0 if action=="fist" else 245.0
	for e in enemies:
		if e.hp<=0:
			continue
		var delta:Vector2=e.p-pos
		var along=delta.dot(face)
		var side=delta.cross(face)
		var radius=HIT_RADII[e.kind]
		if along>0 and absf(side)<radius:
			length=minf(length,maxf(9.0,along-sqrt(radius*radius-side*side)+3.0))
	for distance in range(9,ceili(length),8):
		if map.blocked(pos+face*distance,0.0):
			length=distance
			break
	preview_end=pos+face*length

func shoot(key:String):
	var orb=key=="ember"
	var power=key!="bolt"
	var speed=lerpf(360.0,475.0,charge) if orb else (303.0 if power else 412.0)
	var energy=charge if orb else 0.0
	shots.append({"p":pos+face*9,"v":face*speed,"power":power,"age":0.0,
		"remaining":ORB_RANGE if orb else REACH+32,"locked":target,"orb":orb,"energy":energy,
		"direction":face,"step":anim if velocity.length_squared()>1 else -1.0})
	if orb:
		release_time=elapsed
		cooldown.ember=COOLDOWN.ember
		fx("ring",pos+face*21-Vector2(0,24),0.24,46+44*charge)
		sparks(pos+face*22-Vector2(0,24),8,Color("ffe299"),104)
		shake=maxf(shake,charge*2.1)
	sound("flare" if power else "bolt")
	fired=true

func tick_shots(dt:float):
	for i in range(shots.size()-1,-1,-1):
		var b = shots[i]
		b.age += dt
		if b.locked and b.locked.hp>0:
			var dir:Vector2 = b.p.direction_to(b.locked.p)
			if dir.dot(b.v)>0:
				b.v = dir*b.v.length()
		b.p += b.v*dt
		b.remaining -= b.v.length()*dt
		var hit = {}
		for e in enemies:
			if e.hp>0 and b.p.distance_to(e.p)<HIT_RADII[e.kind]:
				hit = e
				break
		if hit or b.remaining <= 0 or map.blocked(b.p,0.0):
			var loc = b.p - Vector2(0,15)
			if b.orb:
				var r=lerpf(54.0,114.0,b.energy)
				area(b.p,r,roundi(58.0+128.0*b.energy),0.0)
				fx("scorch",b.p,2.8,r*1.4)
				fx("blast",loc,0.56+0.15*b.energy,r*1.85)
				fx("ring",b.p,0.43,r*2.2)
				sparks(loc,10+int(15*b.energy),Color("ffc35b"),r*1.7)
				shake=maxf(shake,2.6+4.8*b.energy)
				sound("burst" if b.energy>=0.9 else "blast")
			elif b.power:
				area(b.p,76,61)
				fx("blast",loc,0.53,121)
				fx("ring",b.p,0.39,150)
				shake = maxf(shake,3.5)
				sound("blast")
			elif hit:
				hurt_enemy(hit,18,false)
				mp = minf(100,mp+4.0)
				fx("impact",loc,0.26,47)
				sound("hit")
			else:
				fx("impact",loc,0.21,29)
			shots.remove_at(i)

func area(p:Vector2,radius:float,power:int,margin:float=10.0):
	for e in enemies:
		if e.hp>0 and p.distance_to(e.p)<=radius+margin:
			hurt_enemy(e,power,true)

func mark_position(center:Vector2,index:int) -> Vector2:
	var offset:Vector2=RAIN_PATTERN[index].rotated(rain_angle)
	# Rotate back into the arena instead of stacking marks on the edge.
	for attempt in 8:
		if Rect2(45,60,1254,645).has_point(center+offset):
			return center+offset
		offset=offset.rotated(PI/4)
	return center

func call_rain():
	fired=true
	rain_center=aim
	sound("rain")
	# Eight small groups of three with slightly offset landings. The last
	# stones are still falling after the player regains control.
	for i in RAIN_PATTERN.size():
		var point=mark_position(rain_center,i)
		var delay=(i/3)*0.39+(i%3)*0.080
		meteors.append({"p":point,"left":MARK_TIME+delay,"drift":rng.randf_range(-33,33),
			"scale":rng.randf_range(0.9,1.1),"lead":i%3==0})
	rain_angle=rng.randf_range(-0.28,0.28)

func tick_rain(dt:float):
	for i in range(meteors.size()-1,-1,-1):
		var m=meteors[i]
		m.left-=dt
		if m.left>0:
			continue
		area(m.p,MARK_RADIUS,68,0.0)
		fx("crater",m.p,2.45,MARK_RADIUS*1.48)
		fx("falling_hit",m.p,0.43,MARK_RADIUS*1.75)
		sparks(m.p,6,Color("ffc962"),116)
		shake=maxf(shake,2.4 if m.lead else 1.2)
		if m.lead:
			sound("stone")
		meteors.remove_at(i)

func explode():
	fired = true
	sound("boom")
	flash = 0.92
	shake = 13.5
	freeze = 0.065
	area(aim,246,318)
	fx("scorch",aim,7.2,324)
	fx("pillar",aim,1.35,504)
	fx("ring",aim,0.84,556)
	fx("blast",aim-Vector2(0,50),1.12,408)
	sparks(aim-Vector2(0,36),74,Color("ffb530"),350.0)

func hurt_enemy(e:Dictionary,amount:int,strong:bool,burn:bool=false):
	if e.hp<=0:
		return
	var dmg = roundi(amount*(1.25 if opened else 1.0))
	if drain:
		drain_hits+=1
		if drain_hits%4==0: hp=mini(MAX_HP,hp+5)
	combo += 1
	best_combo = maxi(combo,best_combo)
	combo_time = 2.25
	damage_dealt += mini(dmg,e.hp)
	e.hp = maxi(0,e.hp-dmg)
	e.hurt = 0.20
	e.alert = true
	e.knock = pos.direction_to(e.p)*(92.0 if strong else 39.0) if e.kind < 2 else Vector2.ZERO
	var label=e.p-Vector2(0,[30,51,74][e.kind])
	if burn:
		number(label+Vector2(23,10),str(dmg),Color("ff9c51"))
		numbers.back().burn=true
	else:
		number(label,str(dmg),Color("ffda72") if strong else Color("fff9da"),strong)
	sparks(e.p-Vector2(0,12),8 if strong else 4,Color("ffbb60"))
	if e.hp<=0:
		e.mode = "dead"
		e.timer = 0.0
		killed += 1
		sound("break")
		sparks(e.p,14,PALETTE[e.kind])
		if wave:
			if not nearest(3000,false):
				hazards.clear()
				round_end=0.65
				invincible=1.0
				fx("phoenix",e.p,0.60,160 if wave==3 else 82)
		elif e.kind<2:
			drops.append({"p":e.p,"name":"red" if killed%2==1 else "blue","time":0.0})
			if killed == 5:
				boss_start = 1.3
				toast("Phong ấn tại cổng đá đã vỡ",1.55)
		else:
			hazards.clear()
			heart = e.p
			heart_delay = 1.12
			toast("Nhặt Lõi thạch anh để hoàn thành",3.8)
	elif e.kind==2 and phase==1 and e.hp<=e.maxhp/2.0:
		phase = 2
		notice = "Lân Vương cuồng nộ" if wave else "Thạch anh nổi giận"
		notice_t = 1.9
		fx("halo",e.p,0.56,166,Color("be95ff"))
		sound("warn")

func hurt_hero(value:int,source:Vector2):
	if hp<=0 or invincible>0:
		return
	if ace.counter(self): return
	if shield>0:
		var absorbed=minf(shield,value)
		shield-=absorbed
		value-=roundi(absorbed)
		fx("ward",pos,0.42,104,Color("99edff"))
		sound("hit")
		if value<=0:
			number(pos-Vector2(0,55),"HẤP THỤ",Color("a3efff"),true)
			invincible=0.16
			return
	hp = maxi(0,hp-value)
	number(pos-Vector2(0,55),"−"+str(value),Color("ff787b"),true)
	shake = maxf(5.0,shake)
	red = 0.55
	invincible = 0.78
	knock = source.direction_to(pos)*158.0
	sparks(pos-Vector2(0,23),9,Color("ff6767"))
	sound("hurt")
	if hp <= 0:
		meteors.clear()
		enter("dead")
		queue = ""
	elif not action in ["fall","rise"]:
		enter("hit")

func enemy_windup(e:Dictionary):
	e.mode = "swing"
	e.timer = 0.0
	e.swing += 1
	e.struck = false
	e.aim = pos
	e.look = e.p.direction_to(pos)
	e.windup = [0.56,0.71,1.02][e.kind]
	e.radius = [30,43,59][e.kind]
	if e.kind==2:
		if phase==2:
			e.windup = 0.78
		if e.swing%3==0:
			e.aim = e.p
			e.radius = 116.0
			e.windup = 1.04
		elif phase==2 or e.swing%3==2:
			var side:Vector2 = e.look.orthogonal()
			for s in [-1,1]:
				hazards.append({"p":pos+side*84*s,"t":0.0,"life":e.windup+0.18,"radius":44.0,"origin":e.p})
		if wave and phase==2 and e.swing%3==0:
			# Telegraph the outer paws first, then the centre. The gaps stay open.
			for i in [-1,0,1]:
				var at=map.slide(pos,e.look.orthogonal()*i*106.0)
				hazards.append({"p":at,"t":0.0,"life":e.windup+0.24+(0.32 if i==0 else 0.0),"radius":34.0,"origin":e.p})
		sound("warn")

func tick_enemy(e:Dictionary,dt:float):
	e.timer += dt
	e.hurt = maxf(0,e.hurt-dt)
	e.recovery = maxf(0,e.recovery-dt)
	e.next -= dt
	if e.mode=="dead" or hp<=0:
		return
	if e.knock.length_squared()>1:
		e.p = map.slide(e.p,e.knock*dt,8)
		e.knock *= exp(-dt*12)
	var dist = pos.distance_to(e.p)
	if e.mode=="swing":
		if e.timer>=e.windup and not e.struck:
			e.struck = true
			var col = PALETTE[e.kind]
			if e.kind==2:
				fx("quake",e.aim,0.46,e.radius*2.4,col if phase==1 else Color("d794ff"))
				sound("quake")
				shake = maxf(4.0,shake)
			else:
				e.p = map.slide(e.p,e.p.direction_to(e.aim)*minf(19,e.p.distance_to(e.aim)),8)
				fx("halo",e.aim,0.21,e.radius*1.85,col)
				sound("thud")
			sparks(e.aim,12,col,113)
			if pos.distance_to(e.aim)<e.radius+4.0:
				hurt_hero([11,19,29][e.kind],e.p)
		if e.timer>=e.windup+0.39:
			e.recovery = [1.1,1.0,0.76 if phase==2 else 1.23][e.kind]
			e.mode = "idle"
			e.timer = 0.0
		return
	if not e.alert and dist < [99.0,157.0,261.0][e.kind]:
		e.alert = true
		e.next = 0
	if not e.alert:
		return
	if e.recovery<=0 and dist < [42.0,53.0,208.0][e.kind] and (e.kind==2 or map.clear_way(e.p,pos,0)):
		enemy_windup(e)
		return
	if dist < [28.0,35.0,68.0][e.kind]:
		e.mode="idle"
		return
	if e.next<=0.0 or e.route.size()==0:
		e.route = map.route(e.p,pos)
		e.next = 0.32
	if e.route.size()==0:
		return
	if e.p.distance_to(e.route[0])<6.0 and e.route.size()>1:
		e.route.remove_at(0)
	var want:Vector2 = e.p.direction_to(e.route[0])
	for other in enemies:
		if other==e or other.hp<=0:
			continue
		var gap = e.p.distance_to(other.p)
		if gap<36 and gap>0:
			want += other.p.direction_to(e.p)*(1.0-gap/36.0)*1.4
	e.look = want.normalized()
	e.mode = "move"
	var speed = [51.0,69.0,58.0 if phase==2 else 44.0][e.kind]
	if e.hurt>0.09 and e.kind==0:
		speed *= 0.48
	e.p = map.slide(e.p,e.look*speed*dt,8)


func tick_hero(dt:float,move:Vector2,holding:bool):
	var foot_start=pos
	elapsed += dt
	invincible = maxf(0.0,invincible-dt)
	for k in cooldown:
		cooldown[k] = maxf(0,cooldown[k]-dt*pace)
	if hp<=0:
		if elapsed>=1.3:
			state="lost"
		return
	if not action in ["nova","fall"]:
		mp = minf(100.0,mp+dt*6.5)
	shield_time=maxf(0.0,shield_time-dt)
	if shield_time<=0.0:
		shield=0.0
	if knock.length_squared()>1:
		pos = map.slide(pos,knock*dt)
		knock *= exp(-dt*10.0)
	if ace.active:
		ace.control(self,dt,move,holding)
		return
	if queue and buffer>0.0:
		start_move(queue,move)
		buffer -= dt
	else:
		queue = ""
		if holding and action in ["idle","run"]:
			start_move("bolt",move)
	var desired = move*135.0
	match action:
		"idle","run":
			if not move.is_zero_approx():
				action = "run"
				face = move.normalized()
			else:
				action = "idle"
		"ember":
			desired*=0.48 if not fired else 0.28
			if not fired:
				point_shot(charge_dir)
				var before=charge
				charge=clampf(elapsed/CHARGE_TIME,0.0,1.0)
				if charge==1.0 and before<1.0:
					sound("charged")
					fx("halo",pos,0.33,82,Color("ffcc58"))
				if not charge_held and elapsed>=0.16:
					shoot("ember")
			elif elapsed>=release_time+0.28:
				enter("idle")
		"bolt","fire":
			var power = action=="fire"
			desired *= 0.55 if not power else 0.23
			if not fired:
				point_shot(Vector2.ZERO if power else bolt_dir)
				if elapsed >= (0.32 if power else 0.17):
					shoot(action)
			if elapsed >= (0.62 if power else 0.415):
				enter("idle")
				if holding and not queue:
					start_move("bolt",move)
					point_shot(bolt_dir)
		"arc":
			desired=Vector2.ZERO
			if elapsed>=0.24 and not fired:
				arc()
			if elapsed>=0.42:
				enter("idle")
		"nova":
			desired = Vector2.ZERO
			if elapsed < 1.05 and target and target.hp>0:
				aim = target.p
			if elapsed >= 1.33 and not fired:
				explode()
			if elapsed >= 1.68:
				enter("fall")
		"meteor":
			desired=Vector2.ZERO
			if not fired:
				if target and target.hp>0:
					aim=target.p
				if elapsed>=RAIN_WINDUP:
					call_rain()
			if elapsed>=0.91:
				enter("idle")
		"dash":
			desired = Vector2.ZERO
			var remaining=pos.distance_to(dash_dest)
			if remaining>1.0:
				var distance=minf(remaining,153.0*dt/0.18)
				pos=map.slide(pos,dash_dir*distance)
				if pos.distance_to(dash_dest)<2.0:
					dash_dest=pos
			if trail<=0:
				fx("ghost",pos,0.23,53,Color("b5efff"),dash_dir)
				sparks(pos,2,Color("dcf5ff"),47)
				trail = 0.037
			if elapsed>=0.18:
				enter("idle")
		"fall":
			desired = Vector2.ZERO
			if elapsed>=1.40:
				enter("rise")
		"rise":
			desired = Vector2.ZERO
			if elapsed>=0.63:
				enter("idle")
		"hit":
			desired *= 0.1
			if elapsed>=0.30:
				enter("idle")
	if desired.is_zero_approx():
		velocity = Vector2.ZERO
	else:
		velocity = velocity.move_toward(desired,1750*dt)
		pos = map.slide(pos,velocity*dt)
	if action=="bolt" or (action=="ember" and not fired):
		preview_shot()
	if action in ["run","dash","bolt","fire","ember"]:
		var distance=pos.distance_to(foot_start)
		if distance>0.08:
			# One foot stays planted for roughly 15 world units of travel.
			if action=="dash":
				anim+=distance/153.0*3.0
			else:
				# Reverse the cycle when backing away with the staff aimed.
				var step=distance/7.5
				anim=fposmod(anim+(-step if velocity.dot(face)<0 else step),8.0)
			if action=="run" and trail<=0:
				fx("dust",pos,0.30,3.2,Color("f0d296"),-face*16.0+Vector2(0,-7))
				trail=0.19

func tick_pickups(dt:float):
	if hp<=0:
		return
	for i in range(drops.size()-1,-1,-1):
		var d = drops[i]
		d.time += dt
		var dist = pos.distance_to(d.p)
		if dist<74 and d.time>0.38:
			d.p = d.p.move_toward(pos,dt*230.0)
		if dist<17 and d.time>0.38:
			var red_flask = d.name=="red"
			if red_flask:
				hp = mini(MAX_HP,hp+26)
			else:
				mp = minf(100.0,mp+32)
			number(pos-Vector2(0,35),"+26 HP" if red_flask else "+32 MP",Color("8dffac") if red_flask else Color("89dfff"))
			sound("pickup")
			drops.remove_at(i)
	if not heart.is_zero_approx():
		heart_delay -= dt
		if heart_delay<=0 and pos.distance_to(heart)<33.0:
			state = "won"
			sound("win")

func tick(dt:float,move:Vector2,holding:bool):
	if state!="playing":
		return
	freeze -= dt
	if freeze>0:
		return
	ticks += dt
	trail -= dt
	message_t -= dt
	notice_t -= dt
	shrine_cd -= dt
	combo_time -= dt
	if combo_time<=0:
		combo = 0
	shake = maxf(0,shake-dt*21.0)
	flash = maxf(0,flash-dt*2.65)
	red = maxf(0,red-dt*1.65)
	for i in range(effects.size()-1,-1,-1):
		var f = effects[i]
		f.time += dt
		if f.time>=f.duration:
			effects.remove_at(i)
	for i in range(numbers.size()-1,-1,-1):
		numbers[i].time += dt
		if numbers[i].time>0.86:
			numbers.remove_at(i)
	if boss_start>0:
		boss_start -= dt
		if boss_start<=0:
			boss = spawn(2,Forest.BOSS)
			boss.alert = true
			phase = 1
			notice = "Hộ vệ thạch anh thức tỉnh"
			notice_t = 2.34
			sound("warn")
			fx("halo",Forest.BOSS,0.62,164,Color("85dbff"))
	tick_hero(dt,move.limit_length(1.0),holding)
	tick_shots(dt)
	ace.tick(self,dt)
	if not meteors.is_empty():
		tick_rain(dt)
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		tick_enemy(e,dt)
		if e.mode=="dead" and e.timer>0.78:
			enemies.remove_at(i)
	for i in range(hazards.size()-1,-1,-1):
		var zone = hazards[i]
		zone.t += dt
		if zone.t>=zone.life:
			fx("quake",zone.p,0.4,zone.radius*2.4,Color("b5a0ff"))
			hazards.remove_at(i)
			if zone.p.distance_to(pos)<=zone.radius:
				hurt_hero(24,zone.origin)
				# A successful counter may kill the guardian and clear all marks.
				if hazards.is_empty(): break
	tick_pickups(dt)
	if wave and round_end>=0:
		round_end-=dt
		if round_end<=0:
			state="won" if wave==3 else "boon"
			sound("win" if wave==3 else "pickup")
	path_cd -= dt
	if path_cd<=0:
		path_cd = 0.25
		var dest = focus_point()
		assist = dest
		var route = map.route(pos,dest)
		for i in range(route.size()-1,-1,-1):
			if map.clear_way(pos,route[i],7):
				assist = route[i]
				break

func cast_world(key:String,point:Vector2) -> bool:
	if ace.active: return ace.cast(self,key,point)
	if key not in ["nova","meteor"]:
		press(key)
		return true
	if state!="playing" or hp<=0 or action not in ["idle","run","bolt"]:
		return false
	if cooldown[key]>0 or mp<COST[key]:
		toast("Cần %d MP hoặc chờ hồi chiêu" % COST[key],0.95)
		return false
	if pos.distance_to(point)>REACH+360:
		point=pos+pos.direction_to(point)*(REACH+360)
	if wave: point=map.slide(pos,point-pos)
	point.x=clampf(point.x,68,1276)
	point.y=clampf(point.y,79,685)
	target={}
	aim=point
	if not pos.is_equal_approx(point):
		face=pos.direction_to(point)
	mp-=COST[key]
	cooldown[key]=COOLDOWN[key]
	queue=""
	invincible=1.78 if key=="nova" else 0.96
	enter(key)
	sound("charge" if key=="nova" else "light")
	return true

func move_dash_to(point:Vector2) -> bool:
	if ace.active: return ace.cast(self,"dash",point)
	if state!="playing" or hp<=0 or cooldown.dash>0 or action in ["nova","meteor","fall","rise","dead"]:
		return false
	var delta=point-pos
	if delta.length()<10:
		return false
	dash_dir=delta.normalized()
	face=dash_dir
	var reachable=pos+delta.limit_length(153.0)
	var path_length=pos.distance_to(reachable)
	var safe=map.slide(pos,dash_dir*path_length)
	dash_dest=safe
	invincible=maxf(invincible,0.33)
	if queue=="ember":
		cancel_charge()
	sound("dash")
	cooldown.dash=COOLDOWN.dash
	trail=0.0
	fx("dash_ring",pos,0.32,50,Color("c3edff"))
	enter("dash")
	return true

func arc():
	fired=true
	sound("flare")
	var center=pos+face*165.0
	var count=0
	for e in enemies:
		if e.hp<=0:
			continue
		var delta=e.p-pos
		var forward=delta.dot(face)
		var lateral=absf(delta.cross(face))
		if forward>0 and forward<320 and lateral<54+forward*0.37 and map.clear_way(pos,e.p,0):
			hurt_enemy(e,93,false)
			e.knock=face*164.0 if e.kind<2 else Vector2.ZERO
			count+=1
			fx("impact",e.p-Vector2(0,20),0.32,74,Color("ffbd53"))
	# Stagger short, outward fire bursts across the fan, without a beam.
	for i in 3:
		var depth=62.0+i*95.0
		for j in range(-i,i+1):
			var point=pos+face*depth+face.orthogonal()*j*60
			if map.clear_way(pos,point,0):
				fx("fan_burst",point,0.40+i*0.065,74+i*10,Color.WHITE,Vector2(i*0.065,0))
	sparks(center,19,Color("ffca72"),133.0)
	shake=maxf(shake,2.1)
	if count>0:
		number(center,"HỎA LIÊN",Color("fff0b1"),true,true)

func raise_ward():
	if cooldown.ward>0 or mp<COST.ward:
		if mp<COST.ward:
			toast("Cần %d mana" % COST.ward,0.95)
		return
	mp-=COST.ward
	cooldown.ward=COOLDOWN.ward
	shield=95.0
	shield_time=4.8
	invincible=maxf(invincible,0.12)
	fx("ward",pos,0.66,120,Color("72dff8"))
	fx("ring",pos,0.82,104,Color("9fefff"))
	sparks(pos,20,Color("9fefff"),82.0)
	sound("light")
	toast("Khiên ma pháp đã bật",1.4)


func arena_round():
	if wave==0: map=preload("res://scripts/arena.gd").new()
	wave+=1
	round_end=-1
	ace.chain=0
	ace.guard=0
	ace.buffered=""
	for key in ace.bench: ace.bench[key]=0
	state="playing"
	for list in [enemies,hazards,shots,meteors,drops,effects,numbers,ace.bolts,ace.marks,ace.pools]: list.clear()
	pos=map.CENTER+Vector2(-62,30)
	enter("idle")
	target={}
	mp=100
	velocity=Vector2.ZERO
	knock=Vector2.ZERO
	invincible=0.65
	for key in cooldown: cooldown[key]=0
	var kinds=[[0,0,0,1],[1,1,0,0,1],[2]][wave-1]
	for i in kinds.size():
		var point=map.CENTER+Vector2.from_angle(i*TAU/kinds.size()-0.7)*Vector2(180,100)
		var e=spawn(kinds[i],point)
		e.alert=true
		e.hp=[85,175,970][e.kind]
		e.maxhp=e.hp
		if e.kind==2:
			boss=e
			phase=1
	notice=["Cổng trời","Bão tinh thạch","Lân Vương"][wave-1]
	notice_t=1.6
