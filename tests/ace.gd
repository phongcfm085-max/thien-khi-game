extends SceneTree
## Registration, input ownership and combat regressions for both party members.
const Battle=preload("res://scripts/battle.gd")
const Art=preload("res://scripts/ace_art.gd")
class Play:
	extends "res://scripts/main.gd"
	func save_settings(): pass

var game=Play.new()
var count=0
var errors=0

func check(result,what):
	count+=1
	if not result:
		push_error("Failed: "+what)
		errors+=1

func simulate(frames:int):
	for i in frames: game._physics_process(1.0/60)

func fresh():
	game.start_ace=true
	game.begin()
	game.b.enemies.clear()
	return game.b

func tap(key):
	game.pointer_down(2,game.skill_center(key))
	game.release(2)

func tag():
	game.pointer_down(8,game.buttons.swap.get_center())
	game.release(8)

func _initialize():
	run.call_deferred()

func frames():
	var b=Battle.new(7)
	b.ace.active=true
	var dirs=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT,
		Vector2(1,1).normalized(),Vector2(-1,-1).normalized(),
		Vector2(-1,1).normalized(),Vector2(1,-1).normalized()]
	for dir in dirs:
		b.face=dir
		var d=game.hero_row(dir)
		for key in ["idle","walk","run","jab","fist","rush","spin","flock","parry","sun","dive","hit","dead","sun_throw","fist_throw","run_jab","run_fist"]:
			b.action=key.trim_prefix("run_").trim_suffix("_throw") if key!="walk" else "run"
			b.ace.walk=key=="walk"
			b.fired=key.ends_with("_throw")
			b.velocity=dir*92 if key.begins_with("run_") else Vector2.ZERO
			var seen={}
			for index in 8:
				b.anim=index
				var pose=Art.pose(b,d,index)
				var id=pose[1]
				var atlas=pose[0]
				var size=Art.SHEETS[atlas].get_size()
				if id>=0 and id<16 and size.x==size.y and Art.ANCHOR[atlas].size()==16:
					seen[atlas+":"+str(id)]=true
			check(seen.size()==8,"%s has eight source cells in direction %s"%[key,dir])
	# Sample the real clock, including the shortest dash at the physics rate.
	for action in ["jab","fist","rush","spin","flock","parry","sun","dive","hit","dead","idle"]:
		b.fired=false
		b.velocity=Vector2.ZERO
		b.enter(action)
		var length=b.ace.TIME.get(action,0.30 if action=="hit" else 1.33)
		var seen={}
		for tick in range(1,ceili(length*60)):
			b.elapsed=tick/60.0
			b.ticks=b.elapsed
			seen[Art.timing(b)]=true
		check(seen.size()==8,"All 8 poses reach the screen at 60 Hz: "+action)
	for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		for speed in [0.40,1.0]:
			b=Battle.new(12)
			b.enemies.clear()
			b.ace.active=true
			b.pos=Vector2(670,414)
			var seen={}
			for i in 60:
				b.tick(1.0/60,dir*speed,false)
				if b.action=="run":
					var id=Art.timing(b)
					seen[id]=true
			check(seen.size()==8 and b.ace.walk==(speed<0.58),"Eight footfalls at speed %.1f %s"%[speed,dir])

func run():
	root.add_child(game)
	game.set_physics_process(false)
	game.started=true
	game.audio.enable(false)
	game.guide_seen=true
	await process_frame
	await process_frame
	frames()
	game.pointer_down(0,game.buttons.hero_pick.get_center())
	game.release(0)
	game.pointer_down(0,game.buttons.start.get_center())
	game.release(0)
	await process_frame
	await process_frame
	var b=game.b
	check(b.ace.active and game.buttons.has("swap"),"Pick fighter from title")
	b.enemies.clear()
	game.pointer_down(0,game.stick_home())
	game.drag(0,game.stick_home()+Vector2.RIGHT*52)
	game.pointer_down(1,game.skill_center("ember"))
	simulate(88)
	check(b.ace.charge>=1.0 and b.pos.x>280 and b.mp==100,"Run while holding S1")
	tag()
	check(not b.ace.active and game.stick_id==0 and b.mp==100 and b.cooldown.ember==0,"Clean switch while charging, walking finger retained")
	game.release(1)
	check(b.action=="idle" and not b.charge_held,"Stale release ignored")
	tag()
	check(not b.ace.active,"Switch lockout")
	simulate(35)
	game.release(0)
	b.shield=77
	b.shield_time=3.0
	b.cooldown.nova=5.0
	tag()
	check(b.ace.active and b.shield==0 and b.cooldown.nova==0,"Separate defensive effects and cooldowns")
	simulate(45)
	tag()
	check(not b.ace.active and b.shield==77 and b.shield_time<2.4 and b.cooldown.nova>4 and b.cooldown.nova<4.5,"Bench timers continue")
	b=fresh()
	game.pointer_down(1,game.skill_center("ember"))
	game.drag(1,game.skill_center("ember")+Vector2.RIGHT*56)
	simulate(102)
	check(b.ace.charge==1 and b.ace.bolts.is_empty(),"No auto-release at max")
	game.release(1)
	simulate(1)
	check(b.ace.bolts.size()==1 and b.ace.bolts[0].power==1 and b.mp==78,"Full fist spends mana once")
	simulate(60)
	check(b.ace.pools.size()==1 and b.cooldown.ember>2,"Full fist creates fire field")
	b=fresh()
	tap("ember")
	simulate(12)
	check(b.ace.bolts.size()==1 and b.ace.bolts[0].power<0.20,"Quick S1")
	b=fresh()
	game.pointer_down(1,game.skill_center("nova"))
	simulate(32)
	game.release(1,true)
	check(b.action=="idle" and b.mp==100 and b.ace.marks.is_empty(),"OS cancel during S6")
	game.pointer_down(1,game.skill_center("nova"))
	simulate(26)
	game.change("pause")
	check(not b.ace.charging(b) and b.mp==100,"Pause cancels S6 for free")
	game.change("continue")
	game.pointer_down(1,game.skill_center("nova"))
	simulate(10)
	b.hurt_hero(3,b.pos-Vector2.RIGHT)
	game.release(1)
	simulate(30)
	check(b.ace.marks.is_empty() and b.mp==100 and b.cooldown.nova==0,"Interrupted hold cannot fire late")
	b=fresh()
	var aim=b.pos+Vector2(152,-45)
	game.pointer_down(1,game.skill_center("nova"))
	simulate(132)
	game.drag(1,game.origin+aim*game.zoom)
	game.release(1)
	simulate(1)
	check(b.ace.marks.size()==1 and b.ace.marks[0].p.distance_to(aim)<1 and b.ace.charge==1 and b.mp==55,"Drag full solar strike to precise target")
	simulate(22)
	await process_frame
	await process_frame
	tag()
	var e=b.spawn(2,aim)
	simulate(16)
	check(not b.ace.active and e.hp==540 and b.ace.marks.size()==1,"Red warning persists through tag before damage")
	simulate(8)
	check(e.hp==344 and e.scorch==3 and b.ace.pools.size()==1,"Delayed solar damage while benched")
	simulate(37)
	check(e.hp<337 and b.cooldown.nova==0,"Field and burn ticks keep working off-field")
	b=fresh()
	e=b.spawn(2,b.pos+Vector2(110,0))
	game.pointer_down(1,game.skill_center("bolt"))
	simulate(56)
	game.release(1)
	check(e.hp<510 and e.scorch==3,"Holding basic attack lands three-hit chain")
	b.ace.damage(b,e,1,2)
	check(e.scorch==3,"Scorch cannot exceed three")
	var hp=e.hp
	b.ace.damage(b,e,10,1,true)
	check(e.hp==hp-58 and e.scorch==1,"Dive converts three stacks to 48 bonus damage")
	b.ace.heat=99
	b.ace.add_heat(b,2)
	hp=e.hp
	b.ace.damage(b,e,40)
	check(b.ace.overdrive==6 and hp-e.hp==50,"Full heat gives 25 percent damage")
	b=fresh()
	e=b.spawn(2,b.pos+Vector2(63,0))
	tap("ward")
	b.hurt_hero(25,e.p)
	check(b.hp==150 and b.mp==100 and e.hp==488 and b.ace.guard==0,"Parry with refund and counter")
	b.invincible=0
	b.hurt_hero(25,e.p)
	check(b.hp==125,"Parry intercepts a single strike")
	b=fresh()
	e=b.spawn(2,b.pos+Vector2.RIGHT*58)
	e.hp=45
	b.hazards=[{"p":b.pos,"t":1.0,"life":1.01,"radius":44.0,"origin":e.p},{"p":b.pos,"t":1.0,"life":1.01,"radius":44.0,"origin":e.p}]
	tap("ward")
	simulate(1)
	check(b.hazards.is_empty() and e.hp==0 and b.hp==150,"A counter can safely end the boss fight")
	b=fresh()
	game.pointer_down(1,game.skill_center("ember"))
	simulate(15)
	tap("dash")
	game.release(1)
	simulate(18)
	check(b.pos.x>330 and b.ace.pools.size()>2 and b.mp==100 and b.cooldown.ember==0,"Dash cancels hold and lays fire")
	b=fresh()
	e=b.spawn(2,b.pos+Vector2(56,0))
	tap("arc")
	simulate(30)
	check(e.hp==471 and e.scorch==3,"All three spin pulses")
	b=fresh()
	tap("fire")
	simulate(25)
	check(b.ace.bolts.size()==3 and b.ace.bolts[2].kind=="bird","Three independent birds")
	b=fresh()
	aim=b.pos+Vector2(110,-21)
	game.pointer_down(1,game.skill_center("meteor"))
	game.drag(1,game.origin+aim*game.zoom)
	game.release(1)
	simulate(18)
	check(b.action=="dive" and not b.fired and Art.height(b)>40 and b.ace.pools.is_empty(),"Dive airborne before red ring ends")
	simulate(30)
	check(b.fired and b.pos.distance_to(aim)<1 and b.ace.pools.size()==1,"Dive landing matches marker")
	print(count," Ace checks, ",errors," failures")
	quit(1 if errors else 0)
