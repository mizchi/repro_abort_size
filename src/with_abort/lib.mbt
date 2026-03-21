// Minimal example: using abort() in unreachable code path
// This pulls in SourceLocRepr, StringBuilder, StringView, Int.to_string
// into the JS bundle even though the abort is never reached at runtime.

struct Box {
  mut value : Int?
}

pub fn get_value(box : Box) -> Int {
  box.value = Some(42)
  match box.value {
    Some(v) => v
    None => abort("unreachable: value was just set")
  }
}
