extends SceneTree
const Main=preload("res://scripts/main.gd")
func _init(): call_deferred("run")
func run():
 var g=Main.new()
 root.add_child(g)
 g.begin()
 g.b.enemies.clear()
 var center=g.skill_center("bolt")
 g.pointer_down(7,center)
 g.drag(7,center+Vector2(45,0))
 assert(g.bolt_pointer==7 and g.bolt_direction.dot(Vector2.RIGHT)>0.99)
 g.b.manual_aim=g.bolt_direction
 for i in 15: g.b.tick(1.0/60.0,Vector2.ZERO,true)
 assert(g.b.shots.size()>0 and g.b.shots[0].v.x>0 and abs(g.b.shots[0].v.y)<1)
 g.drag(7,center+Vector2(0,-45))
 g.b.manual_aim=g.bolt_direction
 g.b.tick(1.0/60.0,Vector2.ZERO,true)
 assert(g.b.face.dot(Vector2.UP)>0.99)
 g.release(7)
 assert(g.bolt_pointer==-99 and g.b.manual_aim.is_zero_approx() and not g.pressed.has(7))
 print("PASS: hold, drag direction, fire and release")
 quit()
