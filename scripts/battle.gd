extends RefCounted
## Combat runs at a fixed 60 Hz, separately from the view and input layer.
const Forest = preload("res://scripts/forest.gd")
const COOLDOWN = {"bolt":0.34,"barrage":0.43,"orb":2.35,"fire":2.35,"meteor":8.0,"ward":7.0,"nova":11.0,"dash":0.85}
const COST = {"bolt":4,"barrage":8,"orb":24,"fire":24,"meteor":40,"ward":20,"nova":72,"dash":0}
const MAX_HP = 150
const REACH = 237.0
const RUN_SPEED = 135.0
const EXPLOSION_RELEASE = 1.33
const BOLT_RELEASE = 0.10
const BARRAGE_RELEASE = 0.16
const BARRAGE_LENGTH = 332.0
const BARRAGE_HALF_WIDTH = 27.0
const FIRE_RELEASE = 0.19
const ORB_RELEASE = 0.12
const METEOR_RELEASE = 0.28
const GROUND_CASTS = ["nova","meteor"]
const PALETTE = [Color("b9fb72"),Color("ffc689"),Color("8fedff")]
const RANKS = ["Slime rêu", "Dã thú", "Hộ vệ thạch anh"]
var map = Forest.new()
var pos = Forest.START
var face = Vector2.RIGHT
var velocity = Vector2.ZERO
var foot_speed = 0.0
var move_row = 1
var cast_direction = Vector2.RIGHT
var barrage_direction = Vector2.ZERO
var barrage_held = false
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
var cooldown = {"bolt":0.0,"barrage":0.0,"orb":0.0,"fire":0.0,"meteor":0.0,"ward":0.0,"nova":0.0,"dash":0.0}
var queue = ""
var buffer = 0.0
var queued_aim = {}
var target = {}
var aim = Vector2.ZERO
var fired = false
var enemies = []
var shots = []
var hazards = []
var meteors = []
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
var red_pickups = 0
var blue_pickups = 0
var stored_hp = 0
var stored_mp = 0
var trail = 0.0
var cast_power = 0.0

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

func number(p:Vector2,value:String,c:Color,big:bool=false):
	numbers.append({"p":p+Vector2(rng.randf_range(-5,5),-6),"time":0.0,"text":value,"tint":c,"big":big})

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

func aim_range(key:String) -> float:
	match key:
		"nova": return REACH+360.0
		"meteor": return 430.0
		"orb": return 300.0
		_: return 153.0

func spell_radius(key:String, power:float) -> float:
	if key=="nova":
		return 246.0+power*70.0
	return meteor_spread(power)+meteor_radius(power)

func meteor_spread(power:float) -> float:
	return 108.0+42.0*power

func meteor_radius(power:float) -> float:
	return 48.0+12.0*power

func orb_radius(power:float) -> float:
	return 14.0+17.0*power

func orb_height(direction:Vector2) -> float:
	return 20.0-10.0*direction.y

func orb_muzzle(direction:Vector2, power:float) -> Vector2:
	var distance = 22.0+orb_radius(power)*0.85
	var muzzle = pos+direction*distance
	if map.blocked(muzzle,0.0) or not map.clear_way(pos,muzzle,0.0):
		return pos
	return muzzle

func facing_row(direction:Vector2, previous:int=-1) -> int:
	var x = absf(direction.x)
	var y = absf(direction.y)
	if previous in [1,3]:
		x *= 1.2
	elif previous in [0,2]:
		y *= 1.2
	if x>y:
		return 1 if direction.x>0 else 3
	return 0 if direction.y>=0 else 2

func press(key:String):
	if state!="playing" or hp<=0:
		return
	if key=="use":
		interact()
		return
	if not COOLDOWN.has(key) or key=="orb":
		return
	if mp<COST[key]:
		toast("Cần %d mana" % COST[key],0.95)
		return
	queue=key
	queued_aim={}
	buffer=0.47

func enter(key:String):
	action=key
	elapsed=0.0
	fired=false

func clear_queue():
	queue=""
	queued_aim={}

func start_move(key:String, move:Vector2, placement:Dictionary={}) -> bool:
	if action in ["nova","fall","rise","dead"] or cooldown[key]>0 or mp<COST[key]:
		return false
	if key=="ward":
		raise_ward()
		clear_queue()
		return true
	if not action in ["idle","run"] and key!="dash":
		return false
	if key=="dash":
		var direction = move.normalized() if move.length()>0.05 else face
		return move_dash_to(pos+direction*153.0)
	target={}
	if key=="barrage":
		var direction = barrage_direction if not barrage_direction.is_zero_approx() else (move.normalized() if not move.is_zero_approx() else face)
		aim=pos+direction*BARRAGE_LENGTH
	elif placement.is_empty():
		target=nearest(REACH+20,false) if key in GROUND_CASTS else nearest(REACH)
		if target.is_empty() and key not in GROUND_CASTS:
			target=nearest(REACH,false)
		aim=target.p if target else pos+(move.normalized() if not move.is_zero_approx() else face)*128.0
	else:
		aim=pos+(Vector2(placement.point)-pos).limit_length(aim_range(key))
		if key in GROUND_CASTS:
			aim=aim.clamp(Vector2(68,79),Vector2(1276,685))
	cast_direction=direction_to_aim(face)
	cast_power=placement.get("power",0.0)
	if key=="nova":
		velocity=Vector2.ZERO
		invincible=maxf(invincible,1.78)
		sound("charge")
	elif key=="meteor":
		sound("warn")
	elif key in ["fire","orb"]:
		sound("light")
	if key==queue:
		clear_queue()
	mp-=COST[key]
	cooldown[key]=COOLDOWN[key]
	enter(key)
	return true

func direction_to_aim(fallback:Vector2) -> Vector2:
	return pos.direction_to(aim) if pos.distance_squared_to(aim)>0.25 else fallback

func shoot(spell:String):
	var charged = spell=="orb"
	var power = spell!="bolt"
	if target and target.hp>0:
		aim=target.p
	cast_direction=direction_to_aim(cast_direction)
	var speed = (205.0-cast_power*45.0) if charged else (303.0 if power else 412.0)
	var muzzle = orb_muzzle(cast_direction,cast_power) if charged else pos+cast_direction*9.0
	shots.append({"p":muzzle,"v":cast_direction*speed,
		"power":power,"orb":charged,"charge":cast_power if charged else 0.0,"age":0.0,
		"remaining":300.0 if charged else REACH+32.0,"locked":target})
	var tint = Color("ff923b") if charged else Color("ffe6ae")
	fx("spark",muzzle-Vector2(0,orb_height(cast_direction) if charged else 16),0.13,2.1,tint,cast_direction*70.0)
	sound("flare" if power else "bolt")
	fired=true

func barrage_length(origin:Vector2, direction:Vector2) -> float:
	for distance in range(8,int(BARRAGE_LENGTH),8):
		if map.blocked(origin+direction*distance,0.0):
			return distance-4.0
	return BARRAGE_LENGTH

func fire_barrage():
	var length = barrage_length(pos,cast_direction)
	fx("barrage",pos,0.27,length,Color("ff5548"),cast_direction)
	for enemy in enemies:
		var offset:Vector2 = enemy.p-pos
		var forward = offset.dot(cast_direction)
		if enemy.hp>0 and forward>=0.0 and forward<=length and absf(offset.cross(cast_direction))<=BARRAGE_HALF_WIDTH and map.clear_way(pos,enemy.p,0.0):
			hurt_enemy(enemy,30,false)
			fx("impact",enemy.p-Vector2(0,17),0.26,49)
	fired=true
	sound("flare")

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
		var charged: bool = b.orb
		var ratio: float = b.charge
		var contact_radius = orb_radius(ratio) if charged else 0.0
		for e in enemies:
			if e.hp>0 and b.p.distance_to(e.p)<[18,21,32][e.kind]+contact_radius:
				if not charged or map.clear_way(b.p,e.p,0.0):
					hit=e
					break
		if hit or b.remaining <= 0 or map.blocked(b.p,0.0):
			var loc = b.p - Vector2(0,15)
			if b.power:
				var radius=(58.0+ratio*64.0) if charged else 76.0
				var damage=(36+roundi(ratio*29.0)) if charged else 61
				area(b.p,radius,damage)
				fx("charged_fire_impact" if charged else "blast",loc,0.53,121+ratio*90.0)
				if charged:
					fx("halo",b.p,0.45,radius*2.0,Color("ff9e41"))
					sparks(loc,9+roundi(ratio*15.0),Color("ffc470"),85.0+ratio*55.0)
				else:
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

func area(p:Vector2,radius:float,power:int):
	for e in enemies:
		if e.hp>0 and p.distance_to(e.p)<=radius+10:
			hurt_enemy(e,power,true)

func explode():
	fired = true
	sound("boom")
	flash = 0.92
	shake = 13.5 + cast_power*5.0
	freeze = 0.065
	var radius = spell_radius("nova",cast_power)
	var damage = 318 + roundi(cast_power*70.0)
	fx("shockwave", aim, 0.85, radius, Color("ffbd62"))
	fx("scorch", aim, 7.2, radius*1.4)
	fx("blast", aim-Vector2(0, 40), 0.85, radius*1.45)
	for e in enemies:
		var distance:float = aim.distance_to(e.p)
		if e.hp>0 and distance<=radius+10:
			hurt_enemy(e, damage, true)
			if e.kind<2:
				e.knock = aim.direction_to(e.p)*lerpf(290.0, 140.0, minf(1.0, distance/radius))
	for point in map.shatter(aim, radius):
		fx("dust", point, 0.85, 24, Color("b7a68d"), aim.direction_to(point)*35.0)
		for fragment in 7:
			var direction = aim.direction_to(point).rotated(rng.randf_range(-1.0, 1.0))
			fx("debris", point, rng.randf_range(0.55, 1.1), rng.randf_range(3.0, 8.0),
				Color("97805a") if fragment%2==0 else Color("5d7438"), direction*rng.randf_range(50,135))

func summon_meteors():
	fired=true
	var angle = rng.randf()*TAU
	var spread = meteor_spread(cast_power)
	var radius = meteor_radius(cast_power)
	for i in 7:
		var offset = Vector2.ZERO
		if i in [1,2,3]:
			offset=Vector2.from_angle(angle+(i-1)*TAU/3.0)*spread*0.48
		elif i>=4:
			offset=Vector2.from_angle(angle+(i-4)*TAU/3.0+PI/3.0)*spread
		var point = (aim+offset).clamp(Vector2(68,79),Vector2(1276,685))
		var delay = [0.68,0.99,1.15,1.31,1.67,1.86,2.05][i]
		meteors.append({"p":point,"radius":radius,"t":0.0,"life":delay,
			"damage":48+roundi(cast_power*22.0)})
	sound("light")

func tick_meteors(delta:float):
	for meteor in meteors.duplicate():
		meteor.t += delta
		if meteor.t < meteor.life:
			continue
		meteors.erase(meteor)
		area(meteor.p, meteor.radius, meteor.damage)
		for enemy in enemies:
			if enemy.hp>0 and enemy.kind<2 and enemy.p.distance_to(meteor.p)<=meteor.radius+10:
				enemy.knock=meteor.p.direction_to(enemy.p)*56.0
		fx("meteor_impact", meteor.p-Vector2(0,25), 0.55, meteor.radius*2.1)
		fx("scorch", meteor.p, 7.2, meteor.radius*1.45)
		fx("ring", meteor.p, 0.6, meteor.radius*3.0)
		sparks(meteor.p-Vector2(0,24), 22, Color("ffb530"), 180.0)
		shake = maxf(shake, 4.0)
		sound("blast")

func hurt_enemy(e:Dictionary,amount:int,strong:bool):
	if e.hp<=0:
		return
	var dmg = roundi(amount*(1.25 if opened else 1.0))
	combo += 1
	best_combo = maxi(combo,best_combo)
	combo_time = 2.25
	damage_dealt += mini(dmg,e.hp)
	e.hp = maxi(0,e.hp-dmg)
	e.hurt = 0.20
	e.alert = true
	e.knock = pos.direction_to(e.p)*(92.0 if strong else 39.0) if e.kind < 2 else Vector2.ZERO
	number(e.p-Vector2(0,[30,51,74][e.kind]),str(dmg),Color("ffda72") if strong else Color("fff9da"),strong)
	sparks(e.p-Vector2(0,12),8 if strong else 4,Color("ffbb60"))
	if e.hp<=0:
		e.mode = "dead"
		e.timer = 0.0
		killed += 1
		sound("break")
		sparks(e.p,14,PALETTE[e.kind])
		if e.kind<2:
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
		notice = "Thạch anh nổi giận"
		notice_t = 1.9
		fx("halo",e.p,0.56,166,Color("be95ff"))
		sound("warn")

func hurt_hero(value:int,source:Vector2):
	if hp<=0 or invincible>0:
		return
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
		enter("dead")
		queue = ""
	elif not action in ["fall","rise"]:
		if action == "fire" and not fired:
			mp = minf(100,mp+COST.fire)
			cooldown.fire = 0.1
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


func tick_hero(dt:float,move:Vector2,holding:bool,holding_barrage:bool):
	foot_speed=0.0
	barrage_held=holding_barrage
	elapsed += dt
	invincible = maxf(0.0,invincible-dt)
	for k in cooldown:
		cooldown[k] = maxf(0,cooldown[k]-dt)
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
	if queue and buffer>0.0:
		start_move(queue,move,queued_aim)
		buffer-=dt
	else:
		clear_queue()
		if holding_barrage:
			start_move("barrage",move)
		elif holding:
			start_move("bolt",move)
	var desired = move*RUN_SPEED
	match action:
		"bolt","fire","orb":
			var release_at = BOLT_RELEASE if action=="bolt" else FIRE_RELEASE if action=="fire" else ORB_RELEASE
			var recovery = 0.13 if action=="fire" else 0.095
			desired *= 0.86 if action=="fire" else 0.94
			if elapsed>=release_at and not fired:
				shoot(action)
			if elapsed>=release_at+recovery:
				enter("idle")
		"barrage":
			desired *= 0.90
			if elapsed>=BARRAGE_RELEASE and not fired:
				fire_barrage()
			if elapsed>=0.31:
				enter("idle")
		"meteor":
			desired *= 0.76
			if elapsed>=METEOR_RELEASE and not fired:
				summon_meteors()
			if elapsed>=0.46:
				enter("idle")
		"nova":
			desired=Vector2.ZERO
			if elapsed<1.05 and target and target.hp>0:
				aim=target.p
				cast_direction=direction_to_aim(cast_direction)
			if elapsed>=EXPLOSION_RELEASE and not fired:
				explode()
			if elapsed>=1.68:
				enter("fall")
		"dash":
			desired=Vector2.ZERO
			var before = pos
			var speed = 153.0/0.18
			pos=map.slide(pos,(dash_dest-pos).limit_length(speed*dt))
			anim+=before.distance_to(pos)/64.0*8.0
			if trail<=0:
				fx("ghost",pos,0.23,53,Color("b5efff"),dash_dir)
				sparks(pos,2,Color("dcf5ff"),47)
				trail=0.037
			if elapsed>=0.18:
				enter("idle")
		"fall":
			desired=Vector2.ZERO
			if elapsed>=1.40:
				enter("rise")
		"rise":
			desired=Vector2.ZERO
			if elapsed>=0.63:
				enter("idle")
		"hit":
			desired=Vector2.ZERO
			if elapsed>=0.23:
				enter("idle")
	if velocity.dot(desired)<0.0:
		velocity=Vector2.ZERO
	var acceleration = 2450.0 if desired.length_squared()<velocity.length_squared() else 1870.0
	velocity=velocity.move_toward(desired,acceleration*dt)
	var previous_pos = pos
	pos=map.slide(pos,velocity*dt)
	var traveled = pos-previous_pos
	# Keep only movement the collision step actually allowed.
	velocity=traveled/dt
	foot_speed=velocity.length()
	if foot_speed>2.0:
		face=velocity.normalized()
		move_row=facing_row(face,move_row)
		anim+=traveled.length()/64.0*8.0
		if trail<=0 and foot_speed>62.0:
			fx("dust",pos,0.29,3.2,Color("f0d296"),-face*16.0+Vector2(0,-7))
			trail=0.19
	elif not move.is_zero_approx() and action not in ["dash","nova","fall","rise","hit"]:
		face=move.normalized()
		move_row=facing_row(face,move_row)
	if action in ["idle","run"]:
		action="run" if foot_speed>2.0 else "idle"

func use_potion(red_flask:bool) -> bool:
	if hp<=0 or state!="playing":
		return false
	if red_flask:
		if stored_hp<=0 or hp>=MAX_HP:
			return false
		stored_hp-=1
		hp=mini(MAX_HP,hp+26)
	else:
		if stored_mp<=0 or mp>=100.0:
			return false
		stored_mp-=1
		mp=minf(100.0,mp+32)
	return true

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
			var filled:bool = hp>=MAX_HP if red_flask else mp>=100.0
			if red_flask:
				red_pickups += 1
				stored_hp += 1
			else:
				blue_pickups += 1
				stored_mp += 1
			if filled:
				toast("Đã cất bình hồi phục vào túi",1.3)
			else:
				use_potion(red_flask)
				number(pos-Vector2(0,35),"+26 HP" if red_flask else "+32 MP",Color("8dffac") if red_flask else Color("89dfff"))
			sound("pickup")
			drops.remove_at(i)
	if not heart.is_zero_approx():
		heart_delay -= dt
		if heart_delay<=0 and pos.distance_to(heart)<33.0:
			state = "won"
			sound("win")

func tick(dt:float,move:Vector2,holding:bool,holding_barrage:bool=false):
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
	tick_hero(dt,move.limit_length(1.0),holding,holding_barrage)
	tick_shots(dt)
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		tick_enemy(e,dt)
		if e.mode=="dead" and e.timer>0.78:
			enemies.remove_at(i)
	tick_meteors(dt)
	if not map.broken_patches.is_empty():
		var occupied = PackedVector2Array([pos])
		for enemy in enemies:
			if enemy.hp>0:
				occupied.append(enemy.p)
		map.regrow(dt, occupied)
	# A guardian death can clear hazards while they are being resolved.
	for zone in hazards.duplicate():
		if not hazards.has(zone):
			continue
		zone.t += dt
		if zone.t>=zone.life:
			hazards.erase(zone)
			fx("quake",zone.p,0.4,zone.radius*2.4,Color("b5a0ff"))
			if zone.p.distance_to(pos)<=zone.radius:
				hurt_hero(24,zone.origin)
	tick_pickups(dt)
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

func cast_world(key:String,point:Vector2,charge:float=0.0) -> bool:
	if key not in ["nova","meteor","orb"] or state!="playing" or hp<=0:
		return false
	if action in ["nova","fall","rise","dash","hit","dead"] or cooldown[key]>0:
		return false
	if mp<COST[key]:
		toast("Cần %d mana" % COST[key],0.95)
		return false
	var placement = {"point":point,"power":clampf(charge/3.0,0.0,1.0)}
	if start_move(key,Vector2.ZERO,placement):
		clear_queue()
		return true
	queue=key
	queued_aim=placement
	buffer=0.47
	return true

func move_dash_to(point:Vector2) -> bool:
	if state!="playing" or hp<=0 or cooldown.dash>0 or action in ["nova","fall","rise","dead"]:
		return false
	var delta=point-pos
	if delta.length()<10:
		return false
	dash_dir=delta.normalized()
	face=dash_dir
	move_row=facing_row(face)
	velocity=Vector2.ZERO
	var reachable=pos+delta.limit_length(153.0)
	var path_length=pos.distance_to(reachable)
	var safe=map.slide(pos,dash_dir*path_length)
	dash_dest=safe
	invincible=maxf(invincible,0.33)
	if action=="fire" and not fired:
		mp+=COST.fire
		cooldown.fire=0.0
	sound("dash")
	cooldown.dash=COOLDOWN.dash
	trail=0.0
	fx("dash_ring",pos,0.32,50,Color("c3edff"))
	enter("dash")
	clear_queue()
	return true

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

