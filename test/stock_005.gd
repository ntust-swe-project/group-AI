extends RefCounted

## Tests written against feature 005's opening stock (Q1: 6 food, 8 water,
## 30 materials) pin it here, so tuning Stockpile.START (feature 023) does not
## move their numbers. Not a test file: GUT only runs `test_*.gd`.

const AMOUNTS := {Stockpile.Kind.FOOD: 6, Stockpile.Kind.WATER: 8, Stockpile.Kind.MATERIALS: 30}


## Sets `stock` to 005's opening amounts and returns it.
static func pin(stock: Stockpile) -> Stockpile:
	for kind in AMOUNTS:
		stock.take(kind, stock.amount(kind))
		stock.add(kind, AMOUNTS[kind])
	return stock
