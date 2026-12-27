extends RefCounted
## Small playtest driver using only movement and the same skills available to the player.
var last=-1
var cast=false
var next_dir=Vector2.ZERO
var fire_count=0
func controls(b,n):
	var dir=Vector2.ZERO
	var attack=false
	var key=""
	var target=b.nearest(2600,false)
	if b.killed!=last:
		last=b.killed
		print("t=%.2f Kills=%s HP=%s MP=%d pos=%s" % [b.ticks,b.killed,b.hp,b.mp,b.pos])
	if b.ticks<0.5:
		return [dir,false,""]
	if b.heart!=Vector2.ZERO:
		dir=b.pos.direction_to(b.assist)
		if b.pos.distance_to(b.heart)<15:
			dir=Vector2.ZERO
	elif target:
		var d=b.pos.distance_to(target.p)
		var can=b.nearest(b.REACH)
		if not can or d>158.0:
			dir=b.pos.direction_to(b.assist)
		elif d<73.0 and b.killed<5:
			dir=target.p.direction_to(b.pos)
		if can:
			attack=true
			if b.action in ["idle","run"] and b.mp>=14 and b.cooldown.arc<=0 and b.killed>1 and target.kind<2:
				key="arc"
			elif b.action in ["idle","run"] and b.mp>=72 and b.cooldown.nova<=0 and (b.killed in [0,3] or b.killed>=5):
				key="nova"
			elif b.action in ["idle","run"] and b.mp>=24 and b.cooldown.fire<=0 and b.killed>0:
				key="fire"
				fire_count+=1
			if target.mode=="swing" and not target.struck and target.windup-target.timer<0.11 and b.cooldown.dash<=0.0:
				dir=Vector2.DOWN if b.pos.y<403 else Vector2.UP
				key="dash"
			if target.kind==2 and target.mode=="swing" and target.windup-target.timer<0.35 and b.shield<=0 and b.cooldown.ward<=0 and b.mp>=20:
				key="ward"
	return [dir,attack,key]

