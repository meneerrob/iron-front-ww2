class_name QueuedOrder
extends RefCounted
## Eén bevel dat een unit later uitvoert.

enum Kind { MOVE, ADVANCE, ATTACK, UNLOAD, ENTER }

var kind: Kind
## Eigen plek van deze unit bij MOVE en ADVANCE.
var cell: Vector2i
## Plek die de speler aanwees, gelijk voor de hele groep.
var goal: Vector2i
var order_id: int = 0
## Bij ADVANCE het tempo en het nummer van de groep, of nul. Zie MarchSystem.
var pace: float = 0.0
var march_id: int = 0
## Bij ATTACK de vijand, bij ENTER het huis.
var target: Entity
