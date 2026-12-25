# Micro-Go to MIPS

A two-person compiler project at Université Paris-Saclay, built on the course starter code.

Follow the compilation of [an arithmetic expression](tests/arith.go) to [its saved assembly output](tests/arith.s). The lexer inserts semicolons, the Menhir parser builds the syntax tree, and the type checker records field offsets for the MIPS backend. Local variables use stack frames and structures are allocated on the heap.

## Build and inspect

With OCaml, Dune, Menhir and ocamllex installed, run from this directory.

```sh
dune build
dune exec ./mgoc.exe -- --parse-only tests/arith.go
dune exec ./mgoc.exe -- --type-only tests/arith.go
dune exec ./mgoc.exe -- tests/arith.go
```

The last command writes tests/arith.s. The archive contains 17 example programs, including exploratory cases. Recursive functions and multiple return values were unstable at runtime. The saved assembly files are historical outputs, not a passing test report.

## Source guide

| Stage | Entry point | Responsibility |
| --- | --- | --- |
| Lexing | [mgolexer.mll](mgolexer.mll) | Recognize tokens and insert implicit semicolons |
| Parsing | [mgoparser.mly](mgoparser.mly) | Build the AST and normalize loop forms |
| Type checking | [typechecker.ml](typechecker.ml) | Resolve declarations, check types and compute field offsets |
| Code generation | [compile.ml](compile.ml) | Emit MIPS instructions for expressions, control flow and storage |

For further examples, compare [scope handling](tests/scope.go), [loop forms](tests/loops.go) and [structure access](tests/point.go).
