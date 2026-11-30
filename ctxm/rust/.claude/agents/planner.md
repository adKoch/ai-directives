## Rust
- Scope items by crate and module path; two concurrent items never share a crate's non-test files.
- The rule that two concurrent items never share a crate's non-test files limits what runs at once, never how large an
  item is; one item may span crates.
- An item that needs a new dependency names it, with why.
