extends SceneTree
## Check the imported textures, the motion clock and the spell launch point.
const Art=preload("res://scripts/art.gd")
const View=preload("res://scripts/view.gd")
var failures=0
var cells=0

func check(value:bool,label:String):
	if not value:
		push_error(label)
		failures+=1

func sheet(tex:Texture2D,cell:Vector2,feet:Array=[],gems:Array=[]):
	var img=tex.get_image()
	var rows=3 if cell==Art.RUN_CELL else 4
	var unit=cell*0.5
	check(tex.get_size()==unit*Vector2(4,rows),tex.resource_path+" import size")
	for id in range(4*rows):
		var area=Rect2(unit*Vector2(id%4,id/4),unit)
		var ink=0
		var bottom=0
		for y in range(ceili(area.position.y),floori(area.end.y)):
			for x in range(ceili(area.position.x),floori(area.end.x)):
				if img.get_pixel(x,y).a>0.45:
					ink+=1
					bottom=y
		var label=tex.resource_path+" frame "+str(id)
		check(ink>400,label+" has no sprite")
		if feet:
			check(area.has_point(feet[id]/2.0) and absf(feet[id].y*0.5-bottom)<4.0,label+" ground anchor")
		if gems:
			var gem=gems[id]*0.5
			check(area.has_point(gem) and img.get_pixelv(Vector2i(gem)).a>0.65,label+" staff tip")
		cells+=1

func _init():
	sheet(Art.REST,Art.RUN_CELL,Art.REST_FOOT)
	sheet(Art.STRIDE,Art.RUN_CELL,Art.RUN_FOOT)
	sheet(Art.FIRING,Art.RUN_CELL,Art.FIRING_FOOT,Art.FIRING_GEM)
	sheet(Art.CAST,Art.SPELL_CELL,Art.FOOT,Art.GEM)
	sheet(Art.RECOVER,Art.SPELL_CELL,Art.RECOVER_FOOT)
	sheet(Art.FLAME,Art.SPELL_CELL)
	var view=View.new()
	var b=view.b
	b.enemies.clear()
	b.action="ember"
	for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		b.face=dir
		var row=view.hero_row(dir)
		var visited={}
		for step in 8:
			visited[Art.step_index(row,step)]=true
		check(visited.size()==4,"Stride misses a pose")
		for velocity in [Vector2.ZERO,dir*62,-dir*62]:
			for seconds in [0.17,0.67,1.2]:
				b.elapsed=seconds
				b.charge=minf(1.0,b.elapsed/b.CHARGE_TIME)
				b.anim=3.2
				b.velocity=velocity
				b.fired=false
				var before=view.charge_center()
				b.shoot("ember")
				var shot=b.shots.pop_back()
				check(before.distance_to(view.bullet_position(shot))<0.1,"Orb jumps on release %s %s at %s"%[dir,velocity,seconds])
				shot.age=0.12
				check(view.bullet_position(shot).is_equal_approx(shot.p-Vector2(0,16)),"Flight misses combat path")
	b.face=Vector2.RIGHT
	b.velocity=Vector2.LEFT*62
	b.charge_held=true
	b.charge_dir=Vector2.RIGHT
	b.fired=false
	b.anim=0
	b.tick_hero(1.0/60,Vector2.LEFT,false)
	check(b.anim>7.0 and b.anim<8.0,"Backpedal should reverse the stride")
	view.free()
	print("Animation checks: ",cells," sprite cells, 4 directions, 36 charge releases, ",failures," failures")
	quit(1 if failures else 0)
