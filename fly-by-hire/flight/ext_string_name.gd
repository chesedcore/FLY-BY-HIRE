trait ExtStringName

func into_aircraft() -> Result[Aircraft, String] 

impl for StringName {
	func into_aircraft() -> Result[Aircraft, String] {
		match self {
			&"Sk-47": return load("res://res/aircraft_data/sk47/sk47.tres").instantiate()
			_: assert(false); return
		}
	}
}
