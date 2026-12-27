extends SceneTree
const Battle=preload("res://scripts/battle.gd")
const Forest=preload("res://scripts/forest.gd")
const DT=1.0/60
var fails=0
var count=0
func expect(value:bool,title:String):
	count+=1
	if not value:
		fails+=1
		push_error("FAIL — "+title)
	else:
		print("PASS — "+title)

func run_frames(b,steps:int,move:Vector2=Vector2.ZERO,fire=false):
	for n in steps:
		b.tick(DT,move,fire)
		b.sounds.clear()

func _init():
	var b=Battle.new(90)
	for p in [Forest.CHEST+Vector2(0,32),Forest.SHRINE+Vector2(0,32),Forest.BOSS,Vector2(230,110),Vector2(1162,461)]:
		var path=b.map.route(b.pos,p)
		expect(not path.is_empty() and not b.map.blocked(p) and path[-1].distance_to(p)<16, "Map route "+str(p))
	for e in b.enemies:
		expect(not b.map.blocked(e.p) and b.map.route(b.pos,e.p).size()>0, "Reachable enemy "+str(e.p))
	expect(b.map.blocked(Vector2(1150,414)) and not b.map.blocked(Vector2(1150,462)), "Pond and stones")
	expect(b.map.slide(Vector2(979,568),Vector2(198,0)).x<1040, "Fast dash cannot cross water")
	expect(b.map.slide(Vector2(222,397),Vector2(0,-275)).y<=125, "Two flights of stairs")
	b.press("nova")
	run_frames(b,62)
	expect(b.killed==0 and b.mp==28 and b.action=="nova","Charge phase and cost")
	run_frames(b,53)
	expect(b.killed==3 and b.action=="fall","Blast and exhaustion")
	var feet=b.pos
	run_frames(b,61,Vector2.RIGHT)
	expect(b.pos.is_equal_approx(feet),"No movement while exhausted")
	run_frames(b,35)
	expect(b.action=="rise","Recovery animation")
	run_frames(b,22)
	expect(b.action=="idle" and b.cooldown.nova>5,"Recovery and cooldown")
	b.press("nova")
	run_frames(b,12)
	expect(b.action!="nova","Not enough mana")
	b.press("dash")
	run_frames(b,4,Vector2.RIGHT)
	b.hurt_hero(55,Vector2.ZERO)
	expect(b.hp==150 and b.pos.x>feet.x+20,"Dash dodges attack")
	run_frames(b,30)
	b.hurt_hero(32,Vector2.ZERO)
	expect(b.hp==118 and b.action=="hit","Hit and damage")
	run_frames(b,90)
	b.pos=Forest.CHEST+Vector2.DOWN*35
	b.press("use")
	expect(b.opened and b.interaction()=="","Chest opens once")
	b.pos=Forest.SHRINE+Vector2.DOWN*32
	b.press("use")
	expect(b.hp==150 and b.mp==100 and b.shrine_cd>0,"Shrine heals and recharges")
	b=Battle.new(2)
	run_frames(b,330,Vector2.ZERO,true)
	expect(b.killed==3, "Basic attacks and auto aim")
	b=Battle.new(3)
	b.press("fire")
	run_frames(b,63)
	expect(b.killed>=1 and b.mp<100 and b.cooldown.fire>0,"Area fireball and cooldown")
	b=Battle.new(1)
	b.pos=Vector2(350,562)
	run_frames(b,2400)
	expect(b.state=="lost" and b.hp==0,"Mobs can defeat an idle player")
	b=Battle.new(4)
	b.enemies.clear()
	b.pos=Vector2(640,385)
	b.boss=b.spawn(2,Vector2(690,374))
	b.phase=1
	run_frames(b,44)
	expect(b.boss.mode=="swing" and not b.boss.struck and b.hp==150,"Boss telegraph before damage")
	run_frames(b,58)
	expect(b.hp<150,"Boss deals damage")
	b.hurt_enemy(b.boss,306,true)
	expect(b.phase==2,"Second boss phase")
	b=Battle.new(7)
	var cast_point=Vector2(397,557)
	expect(b.cast_world("nova",cast_point) and b.aim.is_equal_approx(cast_point) and b.target.is_empty(),"Manually aimed ultimate uses selected ground point")
	expect(b.mp==28 and b.invincible>1.7,"Aimed ultimate spends mana and protects its charge")
	run_frames(b,110)
	expect(b.damage_dealt>=160 and b.effects.any(func(f): return f.name=="scorch"),"Wide ultimate damages a group and makes a large impact")
	b=Battle.new(8)
	b.enemies.clear()
	var start = b.pos
	run_frames(b,14,Vector2.RIGHT)
	var turn = b.pos
	run_frames(b,1,Vector2.LEFT)
	expect(b.pos.x<turn.x and b.move_row==3,"Reverse immediately without sliding the old way")
	run_frames(b,5)
	expect(b.velocity.is_zero_approx(),"Release the stick and stop within five ticks")
	b.pos=start
	run_frames(b,5,Vector2.RIGHT,true)
	var stride = b.anim
	run_frames(b,19,Vector2.RIGHT,true)
	expect(b.pos.x>start.x+43 and b.anim>stride and b.move_row==1,"Basic attack preserves running speed and foot cycle")
	b=Battle.new(9)
	b.enemies.clear()
	var in_lane=b.spawn(1,b.pos+Vector2(105,0))
	var outside=b.spawn(1,b.pos+Vector2(105,-46))
	b.barrage_direction=Vector2.RIGHT
	b.press("barrage")
	run_frames(b,9)
	expect(in_lane.hp==126 and b.action=="barrage" and not b.fired,"Red lane winds up before dealing damage")
	run_frames(b,3)
	expect(in_lane.hp==96 and outside.hp==126 and b.shots.is_empty(),"Skill 1 damages only enemies inside the lane and fires separately from basic shots")
	b.enemies.clear()
	for i in 36:
		b.tick(DT,Vector2.ZERO,false,true)
	expect(b.effects.any(func(f): return f.name=="barrage") and b.cooldown.bolt==0 and b.mp<94,"Holding Skill 1 consumes mana for repeated volleys")
	b=Battle.new(11)
	b.pos=Vector2(340,550)
	var dash_goal=Vector2(479,550)
	expect(b.move_dash_to(dash_goal),"Point-directed dash starts")
	run_frames(b,14)
	expect(b.pos.x>dash_goal.x-5 and b.pos.x<dash_goal.x+5 and b.action=="idle","Point-directed dash reaches its destination")
	b=Battle.new(12)
	b.raise_ward()
	run_frames(b,10)
	b.hurt_hero(70,Vector2.ZERO)
	expect(b.hp==150 and b.shield==25,"Shield absorbs most incoming damage")
	run_frames(b,10)
	b.hurt_hero(110,Vector2.ZERO)
	expect(b.hp==65 and b.shield==0,"Damage over shield remainder reaches player")
	b=Battle.new(14)
	for n in 210:
		b.tick(DT,Vector2.ZERO,true)
		b.sounds.clear()
	expect(b.damage_dealt>=54 and b.cooldown.bolt>0,"Holding basic spell repeatedly fires on cooldown")
	var contacts = []
	for charge in [0.0,3.0]:
		b=Battle.new(15)
		b.enemies.clear()
		var edge_target = b.spawn(1,b.pos+Vector2(109,-40))
		b.cast_world("orb",b.pos+Vector2.RIGHT*200.0,charge)
		b.shoot("orb")
		for i in 32:
			b.tick_shots(DT)
		contacts.append(edge_target.hp)
	expect(contacts==[126,61],"Fully charged orb catches an enemy beyond the small orb's contact radius")
	b=Battle.new(19)
	b.enemies.clear()
	var ground=Vector2(115,402)
	expect(b.map.blocked(ground,0.0),"Rock blocks the trail before impact")
	b.aim=ground
	b.explode()
	expect(b.meteors.is_empty() and not b.map.blocked(ground,0.0) and not b.map.broken_patches.is_empty(),
		"Shockwave clears the destructible rock")
	b.map.regrow(90.0,PackedVector2Array([ground]))
	expect(not b.map.blocked(ground,0.0),"Rock does not trap a character during regrowth")
	b.map.regrow(0.1,PackedVector2Array())
	expect(b.map.blocked(ground,0.0),"Rock collision returns after regrowth")
	var meteor_target=b.spawn(1,ground)
	b.pos=ground
	expect(b.cast_world("meteor",ground,3.0) and b.mp==60.0 and b.cooldown.nova==0,
		"Meteor uses its own mana cost and cooldown")
	b.summon_meteors()
	expect(meteor_target.hp==126 and b.meteors.size()==7 and b.map.blocked(ground,0.0),
		"Meteor places seven warnings without an initial blast or terrain damage")
	b.tick_meteors(0.67)
	expect(meteor_target.hp==126 and b.meteors.size()==7,"Meteor warning has no impact damage")
	b.tick_meteors(0.02)
	expect(meteor_target.hp==56 and b.hp==150 and b.meteors.size()==6,
		"First meteor lands and only damages enemies")
	b.tick_meteors(1.5)
	expect(b.meteors.is_empty() and b.map.broken_patches.is_empty(),"All waves land without shattering terrain")
	b.drops.append({"p":b.pos,"name":"red","time":1.0})
	b.tick_pickups(DT)
	expect(b.stored_hp==1 and b.hp==150,"A potion is stored when HP is full")
	b.hp=102
	expect(b.use_potion(true) and b.hp==128 and b.stored_hp==0,"Use a potion from inventory")
	print(count," checks, ",fails," failures")
	quit(1 if fails else 0)

