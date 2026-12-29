extends RefCounted
## The active fighter shares position, health and mana with the party. Attacks
## already in flight, scorched ground and burning targets outlive a switch.
const COST={"bolt":0,"ember":22,"dash":0,"arc":14,"fire":18,"ward":12,"nova":45,"meteor":36}
const CD={"bolt":0.28,"ember":3.6,"dash":1.1,"arc":2.8,"fire":4.0,"ward":5.2,"nova":10.0,"meteor":8.0}
const MOVES={"bolt":"jab","ember":"fist","dash":"rush","arc":"spin","fire":"flock","ward":"parry","nova":"sun","meteor":"dive"}
const TIME={"jab":0.30,"rush":0.28,"spin":0.64,"flock":0.52,"parry":0.54,"dive":0.92}
const HOLD={"fist":1.40,"sun":1.95}
const DIVE_RADIUS=116.0
const FIRE=Color("ff9331")
const AZURE=Color("5effee")
var active=false
var bench={"bolt":0.0,"ember":0.0,"dash":0.0,"arc":0.0,"fire":0.0,"ward":0.0,"nova":0.0,"meteor":0.0}
var switch_cd=0.0
var guard=0.0
var saved_shield=0.0
var saved_time=0.0
var heat=0.0
var overdrive=0.0
var streak=0
var chain=0.0
var stage=0
var charge=0.0
var released=false
var release_at=0.0
var cursor=Vector2.ZERO
var goal=Vector2.ZERO
var start=Vector2.ZERO
var bolts=[]
var marks=[]
var pools=[]
var dash_hits=[]
var buffered=""
var buffer_time=0.0
var walk=false
var fully_charged=false
var feather=0.0
var primed=false
var hit_beat=0
var series=0
var hit_series=-1
var pet=Vector2.ZERO
var rest=0.0

func perch_phase(): return fmod(maxf(0,rest-0.5),4.8)
func perching(): return rest>=0.5 and perch_phase()<1.6

func charging(b) -> bool:
	return active and b.action in HOLD and not b.fired

func switch_ok(b) -> bool:
	return b.hp>0 and b.state=="playing" and switch_cd<=0 and (b.action in ["idle","run","bolt","jab"] or (b.action in ["ember","fist","sun"] and not b.fired))

func switch(b) -> bool:
	if not switch_ok(b):
		return false
	b.cancel_charge()
	b.enter("idle")
	b.queue=""
	b.buffer=0
	b.target={}
	b.bolt_dir=Vector2.ZERO
	b.charge_dir=Vector2.ZERO
	b.charge=0
	b.preview_until=0
	b.anim=0
	buffered=""
	charge=0
	chain=0
	guard=0
	var previous=b.cooldown
	b.cooldown=bench
	bench=previous
	if not active:
		saved_shield=b.shield
		saved_time=b.shield_time
		b.shield=0
		b.shield_time=0
	else:
		b.shield=saved_shield if saved_time>0 else 0.0
		b.shield_time=saved_time
	active=not active
	switch_cd=0.56
	b.fx("tag",b.pos,0.45,76,AZURE if active else Color("ffd6a2"))
	b.sound("tag")
	return true

func add_heat(b,amount:float):
	if overdrive>0:
		return
	heat=minf(100.0,heat+amount)
	if heat>=100:
		heat=0
		overdrive=6.0
		if active:
			b.sound("charged")
			b.toast("Lam hỏa   •   +25% sát thương trong 6 giây",1.65)
			b.fx("flare_ring",b.pos,0.53,144,AZURE)

func damage(b,e,dmg:int,stacks:int=1,consume=false):
	if e.hp<=0:
		return
	var old:int=e.get("scorch",0)
	var extra=old*16 if consume else 0
	b.hurt_enemy(e,roundi((dmg+extra)*(1.25 if overdrive>0 else 1.0)),dmg>=50 or extra>0)
	if extra:
		b.fx("cinders",e.p,0.40,70)
	add_heat(b,5+stacks*2+old*(3 if consume else 0))
	if e.hp<=0:
		return
	e.scorch=mini(3,(0 if consume else old)+stacks)
	e.burn_left=2.64
	if old==0:
		e.burn_tick=0.5

func pulse(b,p:Vector2,r:float,power:int,stacks=1,consume=false):
	for e in b.enemies:
		if e.hp>0 and e.p.distance_to(p)<=r:
			damage(b,e,power,stacks,consume)

func fire_ground(p:Vector2,r:float,life:float,power:int):
	pools.append({"p":p,"r":r,"life":life,"left":life,"next":0.32,"power":power})

func counter(b) -> bool:
	if not active or guard<=0:
		return false
	guard=0.0
	b.invincible=0.43
	b.mp=minf(100,b.mp+12)
	add_heat(b,19)
	feather=5.2
	b.sound("counter")
	b.number(b.pos,"PHẢN ĐÒN",AZURE,true,true)
	b.fx("flare_ring",b.pos,0.44,278,AZURE)
	b.fx("cinders",b.pos,0.39,118,AZURE)
	pulse(b,b.pos,139,52,2)
	return true

func default_point(b,reach:float) -> Vector2:
	var nearest=b.nearest(reach,false)
	return nearest.p if nearest else b.pos+b.face*minf(reach,129)

func limit_point(b,point:Vector2,reach:float) -> Vector2:
	if b.wave: return b.map.slide(b.pos,(point-b.pos).limit_length(reach))
	return (b.pos+(point-b.pos).limit_length(reach)).clamp(Vector2(35,76),Vector2(1294,694))

func cancel(b):
	buffered=""
	if charging(b):
		b.enter("idle")
		charge=0
		released=false
	b.charge_dir=Vector2.ZERO

func cast(b,key:String,point:Vector2=Vector2.ZERO) -> bool:
	if not active or b.state!="playing" or b.hp<=0 or not MOVES.has(key):
		return false
	if b.cooldown[key]>0 or b.mp<COST[key]:
		if key!="bolt":
			b.toast("Đang hồi chiêu" if b.cooldown[key]>0 else "Cần %d MP"%COST[key],0.74)
		return false
	if b.action not in ["idle","run","jab"] and not (key=="dash" and charging(b)):
		if b.action in ["spin","parry","flock"] and key in ["arc","ward","fire"]:
			buffered=key
			buffer_time=0.36
		return false
	if b.action=="jab" and key=="bolt":
		return false
	buffered=""
	var action=MOVES[key]
	start=b.pos
	stage=0
	b.target={}
	charge=0.0
	fully_charged=false
	primed=key=="ember" and feather>0
	b.charge_dir=Vector2.ZERO
	if key in ["ember","nova"]:
		# Reserve nothing until release. A roll, tag, hit or pause cancels cleanly.
		released=false
		cursor=Vector2.ZERO
		goal=default_point(b,345)
		if key=="ember":
			b.target=b.nearest(342)
		b.sound("kindle")
	else:
		b.mp-=COST[key]
		b.cooldown[key]=CD[key]
	match key:
		"bolt":
			streak=(streak%3)+1 if chain>0 else 1
			if streak==1: series+=1
			chain=0.79
			b.target=b.nearest(220)
			b.point_shot(b.bolt_dir)
		"dash":
			var target=point if point!=Vector2.ZERO else b.pos+b.face*151
			var delta=(target-b.pos).limit_length(157)
			if delta.length()<9: delta=b.face*141
			b.face=delta.normalized()
			goal=b.map.slide(start,delta)
			dash_hits.clear()
			b.invincible=0.30
			b.sound("swoop")
		"arc":
			b.sound("swoop")
		"ward":
			guard=1.32
			b.sound("counter")
		"fire":
			b.target=b.nearest(375)
			b.point_shot(Vector2.ZERO)
			b.sound("kindle")
		"meteor":
			var target=default_point(b,320) if point==Vector2.ZERO else point
			goal=limit_point(b,target,320)
			if not goal.is_equal_approx(b.pos): b.face=b.pos.direction_to(goal)
			if b.map.blocked(goal):
				goal=b.map.slide(start,goal-start)
			b.invincible=0.91
			b.sound("swoop")
	b.enter(action)
	return true

func throw_bolt(b,kind:String,angle:float=0.0,lock={}):
	var dir=b.face.rotated(angle)
	var reach=235 if kind=="jab" else 340 if kind=="fist" else 490
	var v=450 if kind=="jab" else 412 if kind=="fist" else 308
	bolts.append({"kind":kind,"p":b.pos+dir*10,"dir":dir,"left":float(reach),
		"speed":v,"age":0.0,"power":charge,"series":series,"blue":primed and kind=="fist","beat":streak,"lock":lock})

func tick_bolts(b,dt:float):
	for i in range(bolts.size()-1,-1,-1):
		var f=bolts[i]
		f.age+=dt
		if f.kind=="bird":
			if not f.lock or f.lock.hp<=0:
				f.lock={}
				var dist=340.0
				for enemy in b.enemies:
					if enemy.hp>0 and enemy.p.distance_to(f.p)<dist:
						f.lock=enemy
						dist=enemy.p.distance_to(f.p)
			if f.lock and f.age>0.12:
				f.dir=f.dir.slerp(f.p.direction_to(f.lock.p),minf(1.0,dt*15)).normalized()
		var travel=minf(f.left,f.speed*dt)
		f.p+=f.dir*travel
		f.left-=travel
		var target={}
		for e in b.enemies:
			if e.hp>0 and e.p.distance_to(f.p)<=b.HIT_RADII[e.kind]+(4 if f.kind=="bird" else 0):
				target=e
				break
		if not target and f.left>0 and not b.map.blocked(f.p,0): continue
		match f.kind:
			"jab":
				if target:
					if f.series!=hit_series:
						hit_series=f.series
						hit_beat=0
					hit_beat=f.beat if f.beat==hit_beat+1 else 0
					if hit_beat==3:
						feather=5.2
						b.sound("charged")
						b.fx("flare_ring",target.p,0.28,88,AZURE)
					damage(b,target,[12,14,23][f.beat-1])
					b.mp=minf(100,b.mp+3.0)
					b.fx("cinders",target.p,0.23,48 if f.beat==3 else 32)
					b.sound("hit")
			"fist":
				var r=52+f.power*58
				pulse(b,f.p,r,roundi(42+f.power*92),2 if f.power>0.65 else 1)
				b.fx("sunburst",f.p,0.51,r*1.72)
				b.fx("flare_ring",f.p,0.42,r*2,FIRE)
				if f.power>=0.99: fire_ground(f.p,r*0.71,2.0,7)
				b.shake=maxf(b.shake,2+3*f.power)
				b.sound("solar")
			"bird":
				pulse(b,f.p,46,19)
				b.fx("cinders",f.p,0.34,67)
				b.sound("hit")
		bolts.remove_at(i)

func update_hold(b):
	var solar=b.action=="sun"
	if b.fired:
		if b.elapsed-release_at>0.32: b.enter("idle")
		return
	charge=1.0 if primed else minf(1.0,b.elapsed/HOLD[b.action])
	if solar:
		var point=cursor if cursor!=Vector2.ZERO else goal
		goal=limit_point(b,point,345)
		if goal.distance_to(b.pos)>1: b.face=b.pos.direction_to(goal)
	else:
		b.point_shot(b.charge_dir)
		b.preview_shot()
	if charge>=1 and not fully_charged:
		fully_charged=true
		b.sound("charged")
		b.fx("flare_ring",b.pos,0.38,99,AZURE)
	if not released or b.elapsed<0.15: return
	var key="nova" if solar else "ember"
	b.mp=maxf(0,b.mp-COST[key])
	b.cooldown[key]=CD[key]
	release_at=b.elapsed
	b.fired=true
	b.sound("swoop" if solar else "punch")
	if solar:
		marks.append({"p":goal,"left":0.72,"r":84+charge*83,"q":charge,
			"start":b.pos-Vector2(0,72+charge*27)})
	else:
		throw_bolt(b,"fist")
		if primed: feather=0.0
		b.shake=maxf(b.shake,1+charge*2)
		b.fx("flare_ring",b.pos+b.face*24-Vector2(0,24),0.2,53,FIRE)

func control(b,dt:float,move:Vector2,hold:bool):
	var old=b.pos
	if b.action in ["idle","run"]:
		if buffered and buffer_time>0:
			cast(b,buffered)
		elif hold: cast(b,"bolt")
	var s=b.elapsed
	var desired=move*151
	match b.action:
		"idle","run":
			b.action="run" if move.length()>0.05 else "idle"
			if b.action=="run": b.face=move.normalized()
		"hit":
			desired*=0.1
			if s>=0.30: b.enter("idle")
		"jab":
			desired*=0.68
			if not b.fired: b.point_shot(b.bolt_dir)
			b.preview_shot()
			if not b.fired:
				if s>=0.117:
					b.fired=true
					throw_bolt(b,"jab")
					b.sound("punch")
		"fist","sun":
			desired*=0.33 if b.action=="sun" else 0.54
			update_hold(b)
		"rush":
			desired=Vector2.ZERO
			var p=start.lerp(goal,1.0-pow(1.0-minf(1,s/TIME.rush),2))
			b.pos=b.map.slide(b.pos,p-b.pos)
			if stage==0 or b.pos.distance_to(start)>stage*29.0:
				stage+=1
				b.fx("afterimage",b.pos,0.21,0,FIRE,b.face)
				fire_ground(b.pos,24,0.91,3)
			for e in b.enemies:
				if e.hp>0 and e.p.distance_to(b.pos)<36 and e not in dash_hits:
					dash_hits.append(e)
					damage(b,e,21)
		"spin":
			desired*=0.62
			if stage<3 and s>=0.14+stage*0.16:
				stage+=1
				pulse(b,b.pos,105,19 if stage<3 else 31)
				b.fx("flare_ring",b.pos,0.25,210,FIRE if stage<3 else AZURE)
				b.sound("swoop" if stage<3 else "punch")
		"parry": desired*=0.5
		"flock":
			desired*=0.27
			if stage<3 and s>=0.16+stage*0.105:
				throw_bolt(b,"bird",[0.0,0.63,-0.63][stage],b.target)
				b.sound("wing")
				stage+=1
		"dive":
			desired=Vector2.ZERO
			var q=smoothstep(0.13,0.68,s)
			b.pos=start.lerp(goal,q)
			if not b.fired and s>=0.68:
				b.fired=true
				b.sound("solar")
				b.shake=6
				pulse(b,goal,DIVE_RADIUS,96,1,true)
				b.fx("phoenix",goal,0.79,218)
				b.fx("flare_ring",goal,0.48,DIVE_RADIUS*2,AZURE)
				fire_ground(goal,86,2.0,5)
	if TIME.has(b.action) and b.elapsed>=TIME[b.action]:
		b.enter("run" if desired.length()>5 else "idle")
	b.velocity=Vector2.ZERO if desired.is_zero_approx() else b.velocity.move_toward(desired,1900*dt)
	if not b.velocity.is_zero_approx():
		b.pos=b.map.slide(b.pos,b.velocity*dt)
	var distance=b.pos.distance_to(old)
	walk=move.length()<0.58
	if b.action=="run" and distance<0.025:
		b.action="idle"
	if distance>0.01 and b.action in ["run","jab","fist","sun","flock"]:
		var phase=distance/(5.65 if walk else 8.1)
		b.anim=fposmod(b.anim+(-phase if b.velocity.dot(b.face)<0 else phase),8.0)
		if b.trail<=0 and not walk:
			b.fx("footfire",old,0.24,12,FIRE,-b.face)
			b.trail=0.123

func tick(b,dt:float):
	feather=maxf(0,feather-dt)
	if active:
		var side=1 if b.face.x>=0 else -1
		rest=rest+dt if b.action=="idle" else 0.0
		var perch=perching() and perch_phase()>0.4 and perch_phase()<1.35
		var dest=b.pos+Vector2(side*(18 if perch else -30),-42 if perch else -52+sin(b.ticks*5)*4)
		pet=dest if pet.distance_to(dest)>125 else pet.lerp(dest,1-exp(-dt*11))
	switch_cd=maxf(0,switch_cd-dt)
	for k in bench: bench[k]=maxf(0,bench[k]-dt*b.pace)
	saved_time=maxf(0,saved_time-dt)
	guard=maxf(0,guard-dt)
	overdrive=maxf(0,overdrive-dt)
	chain-=dt
	buffer_time-=dt
	if b.hp<=0: return
	if bolts: tick_bolts(b,dt)
	for i in range(marks.size()-1,-1,-1):
		var m=marks[i]
		m.left-=dt
		if m.left>0: continue
		pulse(b,m.p,m.r,roundi(74+122*m.q),3)
		b.fx("sunburst",m.p,0.78,m.r*1.92)
		b.fx("flare_ring",m.p,0.62,m.r*2,FIRE)
		fire_ground(m.p,m.r*0.78,2.5+m.q,8)
		b.sound("solar")
		b.shake=4+5*m.q
		b.flash=0.15+0.22*m.q
		marks.remove_at(i)
	for i in range(pools.size()-1,-1,-1):
		var pool=pools[i]
		pool.left-=dt
		pool.next-=dt
		if pool.left<=0:
			pools.remove_at(i)
		elif pool.next<=0:
			pool.next+=0.6
			pulse(b,pool.p,pool.r,pool.power)
	for e in b.enemies:
		if e.hp<=0 or not e.get("scorch",0): continue
		e.burn_left-=dt
		e.burn_tick-=dt
		if e.burn_left<=0:
			e.scorch=0
		elif e.burn_tick<=0:
			e.burn_tick+=0.5
			b.hurt_enemy(e,2*e.scorch,false,true)
