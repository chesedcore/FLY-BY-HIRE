##a value that contains either a successful T or an error E
class_name Result[T, E]

var _ok_value: T
var _error_value: E
var _is_ok := false

##forms a successful result.
static func ok[A, B] (val: A) -> Result[A, B] {
	var res: Result[A, B] = Result.new()
	res._ok_value = val
	res._is_ok = true
	return res
}

##forms a failed result.
static func err[A, B](err_val: B) -> Result[A, B] {
	var res: Result[A, B] = Result.new()
	res._error_value = err_val
	res._is_ok = false
	return res
}

##forms a successful result with no input.
static func success[A, B]() -> Result[A, B] {
	return Result.ok::[A, B](null)
}

##true if this result was successful.
func is_ok() -> bool {
	return _is_ok
}

##true if this result failed.
func is_err() -> bool {
	return not _is_ok
}

##get the T (success) held. if E (error) instead, crash with a custom error message.
func expect(msg: String) -> T {
	if is_ok() {
		return _ok_value
	}

	print_stack()
	assert(false, "Panic! "+msg)
	return _ok_value
}

##get the T (success) held. if E (error) instead, crash.
func unwrap() -> T {
	if is_ok() {
		return _ok_value
	}

	print_stack()
	assert(false, "Panic! Tried to access T on a failed Result!")
	return _ok_value
}

##get the E (error) held. if T (success) instead, crash with a custom error message.
func expect_err(msg: String) -> E {
	if self.is_err() {
		return _error_value
	}

	print_stack()
	assert(false, "Panic! "+msg)
	return _error_value
}

##get the E (error) held. if T (success) instead, crash.
func unwrap_err() -> E {
	if self.is_err() {
		return _error_value
	}

	print_stack()
	assert(false, "Panic! Tried to access E on a successful Result!")
	return _error_value
}

##get the T (success) held. if E, get the default value supplied instead.
func unwrap_or(default: T) -> T {
	if self.is_ok() {
		return _ok_value
	}

	return default
}

##get the T (success) held. if E (error) instead, results in undefined behaviour.
func unwrap_unchecked() -> T {
	return _ok_value
}

##get the E (error) held. if T (success) instead, results in undefined behaviour.
func unwrap_err_unchecked() -> E {
	return _error_value
}

##returns the result of the closure if this result was successful.
func also[U](op: Callable[] -> Result[U, E]) -> Result[U, E] {
	if self.is_err() {
		return Result.err(_error_value)
	}

	return op.call()
}

##runs the closure if the result was successful, wrapping its output into a Result[U, E].
func also_transform[U](op: Callable[] -> U) -> Result[U, E] {
	if self.is_err() {
		return Result.err(_error_value)
	}

	return Result.ok::[U, E](op.call())
}

##returns the result the closure if the result was successful, routing the T (success) into the closure.
func and_then[U](op: Callable[T] -> Result[U, E]) -> Result[U, E] {
	if self.is_err() {
		return Result.err(_error_value)
	}

	return op.call(_ok_value)
}

##returns the result of the closure if the result failed, routing the E (error) into the closure.
func or_else[U](op: Callable) -> Result[T, U] {
	if self.is_ok() {
		return Result.ok(_ok_value)
	}

	return op.call(_error_value)
}

##runs the closure, wrapping its output into a Result[T, U] if this result was E (error).
func else_transform[U](op: Callable[] -> U) -> Result[T, U] {
	if self.is_ok() {
		return Result.ok::[T, U](_ok_value)
	}

	return Result.err::[T, U](op.call())
}

##turns this result into an option, turning ok(T) into some(T), and err(E) into none.
func into_option() -> Option[T] {
	if self.is_err() {
		return Option.none()
	}

	return Option.some(_ok_value)
}

##turns this result into an option, turning ok(T) into some(U), and err(E) into none.
func into_mapped_option[U](val: U) -> Option[U] {
	if self.is_err() {
		return Option.none()
	}

	return Option.some(val)
}

func _to_string() -> String {
	if self.is_err() {
		return "[color=red]Err("+str(_error_value)+")[/color]"
	}
	return "[color=green]Ok("+str(_ok_value)+")[/color]"
}
