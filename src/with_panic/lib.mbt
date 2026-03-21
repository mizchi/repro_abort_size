// Same logic but using panic() instead of abort()
// panic() generates a minimal throw without pulling in
// SourceLocRepr, StringBuilder, StringView, etc.

struct Box {
  mut value : Int?
}

pub fn get_value(box : Box) -> Int {
  box.value = Some(42)
  match box.value {
    Some(v) => v
    None => panic()
  }
}
