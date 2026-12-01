// Minimal example: using abort() in unreachable code path
// On older toolchains, this pulled in SourceLocRepr, StringBuilder, StringView and Int.to_string
// into the JS bundle even though the abort is never reached at runtime.

///|
struct Box {
  mut value : Int32?
}

///|
#export_name("get_value")
pub fn get_value(box : Box) -> Int32 {
  box.value = Some(42)
  match box.value {
    Some(v) => v
    None => abort("unreachable: value was just set")
  }
}
