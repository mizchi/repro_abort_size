# JS bundle size comparison for `abort()` and `panic()`

## Original report

A single `abort("msg")` call in MoonBit code compiled to JS (`--release`) pulled in **~4.8KB minified** dead code on the original compiler. Formatting source locations at runtime pulled in these dependencies:

```
abort("msg")
  └─ SourceLocRepr.parse()          -- parses "file.mbt:42:5" string
       └─ StringBuilder              -- builds formatted output
            └─ Logger trait impls    -- write_string, write_char, write_view, write_substring
                 └─ StringView       -- string slicing
                      └─ abort()!    -- StringView bounds check uses abort() too
  └─ Int.to_string                   -- formats line/column numbers
       └─ Compare impls             -- op_ge, op_le for Int
```

The core issue: **`moonbitlang/core` uses `abort()` internally** in `StringView` constructor (`stringview.mbt:399`) and `Array` bounds checks. Even if user code never calls `abort()`, using standard library types that reference these code paths indirectly pulls in the entire SourceLoc/StringBuilder chain.

## Reproduction

```bash
bash compare.sh
```

Two packages with identical logic — only error handling differs:

```moonbit
// src/with_abort/lib.mbt
match box.value {
  Some(v) => v
  None => abort("unreachable")  // pulls in ~4.8KB
}

// src/with_panic/lib.mbt
match box.value {
  Some(v) => v
  None => panic()               // only 136 bytes
}
```

## Results

MoonBit 1.0 RC1 and esbuild 0.28.2 produce 173 bytes for `abort()` and 140 bytes for `panic()` after minification. The difference is 33 bytes.

The original compiler produced the following results.

```
=== Minified (esbuild --bundle --minify) ===
  abort: 4,897 bytes
  panic:   136 bytes
  diff:  +4,761 bytes (36x overhead)
```

24 extra functions included by abort:

- `SourceLocRepr` (constructor, parse, Show::output)
- `StringBuilder` (constructor, new, Logger impls x 4)
- `StringView` (constructor, Show::to_string)
- `String` (sub, view, view_inner)
- `UInt16.is_trailing_surrogate`
- `Int.to_string`, `Compare.op_ge/le`
- abort wrapper functions x 4

## Impact on the original compiler

In [mizchi/luna](https://github.com/mizchi/luna.mbt) (reactive UI library), a single `abort()` in the signals package caused:
- `signals-only` bundle: 5,915 → 11,175 bytes (+89%)
- All entry points: +4,000–5,800 bytes each

We work around this with a post-processing script that replaces `return abort(...)` with `return $panic()` in the compiled JS, but this is fragile (the mangled function names change across compiler versions).

## Original moonbitlang/core call sites

`moonbitlang/core` uses `abort()` in:
- `StringView` bounds check (`stringview.mbt:399`)
- `Array` bounds check (`arraycore_js.mbt:251`)
- `ArrayView` bounds check (`arrayview.mbt:135`)

Any code path that exercises these checks will pull in the same overhead, even in `--release` builds.

## Suggestions

1. **Release mode optimization**: Compile `abort(msg)` as `throw new Error(msg)` in `--release` without the SourceLoc formatting machinery
2. **Replace `abort()` with `panic()` in core bounds checks**: Since bounds check messages are only useful during development, `--release` builds could use `panic()` instead
3. **Separate source locations**: Make SourceLoc formatting a dev-only feature that gets stripped in release builds
