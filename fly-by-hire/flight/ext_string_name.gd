trait ExtStringName

func into_aircraft() -> Result[Aircraft, String] 

impl for StringName {
	func into_aircraft() -> Result[Aircraft, String] {
		match self {
			&"Sk-47": return Result.ok(load("res://res/aircraft_data/sk47/sk47.tscn").instantiate())
			_: assert(false); return Result.err(self + " is not a valid plane!!")
		}
	}
}
