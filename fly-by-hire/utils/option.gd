##a class that represents conditional existence of T. T can either be something, or nothing.
class_name Option[T]

var _value_held: T
var _is_some := false

##forms an option carrying some T.
static func some[A](val: A) -> Option[A] {
	var opt: Option[A] = Option.new()
	opt._value_held = val
	opt._is_some = true
	return opt
}

##forms an option carrying nothing.
static func none[A]() -> Option[A] {
	var opt: Option[A] = Option.new()
	opt._is_some = false
	return opt
}

##forms an option from the given input, and if the input null, converts it into a none.
static func wrap_nullable[A](arg: A) -> Option[A] {
	if arg == null {
		return Option.none()
	}

	return Option.some(arg)
}

##true if the option carries something.
func is_some() -> bool {
	return _is_some
}

##true if the option carries nothing. opposite of [code]is_some()[code].
func is_none() -> bool {
	return not _is_some
}

##get the hopefully present T inside this option. if nothing is present, it blows up execution.
func unwrap() -> T {
	if _is_some {
		return _value_held
	}

	assert(false, "Panic! Value access on a None Option!")
	return _value_held
}

##get the hopefully present T inside this option. if nothing is present, it blows up execution, 
##with a custom error message.
func expect(msg: String) -> T {
	if _is_some {
		return _value_held
	}

	assert(false, "Panic! "+msg)
	return _value_held
}

##get the hopefully present T inside this option. if nothing is present, it does not error but instead returns null.
func unwrap_unchecked() -> T {
	return _value_held
}

##get the T present in this option, but if there is no T, get the default supplied instead.
func unwrap_or(default: T) -> T {
	if _is_some {
		return _value_held
	}

	return default
}

##get the T present in this option, but if there is no T, returns the result of the closure supplied instead.
func unwrap_or_else(default_callable: Callable[] -> T) -> T {
	if _is_some {
		return _value_held
	}
	
	return default_callable.call() as T
}

##take the value out of this hopefully non-empty Option, leaving None behind
func take() -> T {
	if not _is_some {
		print_stack()
		assert(false, "Panic! Tried to take from an Option with nothing in it!")
	}

	_is_some = false
	return _value_held
}

##try to insert a value into this hopefully empty Option.
func insert(value: T) -> void {
	if _is_some {
		print_stack()
		assert(false, "Panic! Tried to insert into an Option that already had something!")
	}

	_is_some = true
	_value_held = value
}

##if this option carries a T, runs the closure.
func also[U](op: Callable[] -> Option[U]) -> Option[U] {
	if not _is_some {
		return Option.none()
	}

	return op.call()
}

##if this option carries a T, returns the result of the closure with T as input.
##returns the callable's output.
func and_then[U](op: Callable[T] -> Option[U]) -> Option[U] {
	if not _is_some {
		return Option.none()
	}
	
	return op.call(_value_held)
}


##returns the result of the closure if this option has something.
func then_try(op: Callable[T] -> Variant) -> Option[T] {
	if not _is_some {
		return Option.none()
	}
	op.call(_value_held)
	return Option.some(_value_held)
}

##turns the option into None if the given condition is not met.
func filter(op: Callable[T] -> bool) -> Option[T] {
	if not _is_some {
		return Option.none()
	}

	if op.call(_value_held) == false {
		return Option.none()
	}

	return Option.some(_value_held)
}

##turns this option into a result. some(T) becomes ok(T) and none becomes err(E)
func into_result[E](err: E) -> Result[T, E] {
	if not _is_some {
		return Result.err(err)
	}

	return Result.ok(_value_held)
}

##turns this option into a result. however, some(T) becomes err(T) and none becomes ok(U).
func express_as_err[U](if_none: U) -> Result[U, T] {
	if _is_some {
		return Result.err(_value_held)
	}

	return Result.ok(if_none)
}

##turns this option into a result. some(T) becomes ok(U) and none becomes err(E).
func into_mapped_result[U, E](mapped: U, err: E) -> Result[U, E] {
	if not _is_some {
		return Result.err(err)
	}

	return Result.ok(mapped)
}

##true if the option has something and the closure returns true.
func is_some_and(op: Callable[T] -> bool) -> bool {
	if not _is_some {
		return false
	}

	return op.call(_value_held)
}

func _to_string() -> String {
	if not _is_some {
		return "[color=gray]None[/color]"
	}

	return "[color=white]Some("+str(_value_held)+")[/color]"
}
