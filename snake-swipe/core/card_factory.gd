class_name CardFactory
extends RefCounted
## Generates placeholder "blank" cards so we can build and test the draft +
## combat loop before real cards exist. Deterministic given a seed.

const _WEIGHTS: Array[int] = [1, 1, 2, 2, 3, 3, 4, 5]


static func make_blank(index: int, weight: int) -> Card:
	var c := Card.new()
	c.id = StringName("blank_%d" % index)
	c.display_name = "Card %d" % index
	c.weight = weight
	c.type = Enums.CardType.MISC
	c.tags = ["blank"]
	return c


## A deterministic hand of `count` blank cards with varied weights.
static func make_hand(count: int, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var hand: Array = []
	for i in count:
		var w: int = _WEIGHTS[rng.randi() % _WEIGHTS.size()]
		hand.append(make_blank(i, w))
	return hand
