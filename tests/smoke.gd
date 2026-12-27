extends SceneTree
const Battle = preload("res://scripts/battle.gd")
func _init():
	var b = Battle.new(18)
	var checkpoints = [b.pos, b.Forest.CHEST+Vector2.DOWN*32, b.Forest.SHRINE+Vector2.DOWN*32, b.Forest.BOSS,Vector2(230,129),Vector2(1150,460)]
	for e in b.enemies:
		checkpoints.append(e.p)
	for p in checkpoints:
		print("Goal ", p, " blocked ", b.map.blocked(p), " route ", b.map.route(b.pos,p).size())
	for i in 320:
		b.tick(1.0/60.0,Vector2.ZERO,true)
	print("Kills ", b.killed," / HP ",b.hp," / MP ",b.mp)
	quit()

