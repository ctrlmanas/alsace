
#!/usr/bin/env bats
# shellcheck shell=bash disable=SC2154
load helper
@test "named functions and recursion" {
  alsace $'fn fib(n) {\n  if n < 2 { return n }\n  return fib(n - 1) + fib(n - 2)\n}\nprint(fib(10))'
  [ "$status" -eq 0 ]
  [ "$output" = 55 ]
  }

@test "falling off the end or a bare return gives nil" {
  alsace $'fn a() { let z = 1 }\nfn b() { return }\nprint(a(), b())'
  [ "$output" = 'nil nil' ]
  }

@test "return leaves loops inside the function" {
  alsace $'fn first_even(n) {\n  let i = 1\n  while true {\n    if i % 2 == 0 and i > n { return i }\n    i += 1\n  }\n}\nprint(first_even(5))'
  [ "$output" = 6 ]
  }

@test "closures keep their own state" {
  alsace $'fn counter() {\n  let n = 0\n  return fn() { n += 1; return n }\n}\nlet a = counter()\nlet b = counter()\na(); a()\nprint(a(), b())'
  [ "$output" = '3 1' ]
  }

@test "functions are values" {
  alsace $'fn twice(f, x) { return f(f(x)) }\nlet triple = fn(v) { return v * 3 }\nprint(twice(triple, 2), triple, twice, print)'
  [ "$output" = '18 <fn anonymous> <fn twice> <builtin print>' ]
  }

@test "parameters shadow outer names without changing them" {
  alsace $'let x = 1\nfn f(x) { x = 99; return x }\nprint(f(5), x)'
  [ "$output" = '99 1' ]
  }

@test "a function sees variables defined after it (late binding)" {
  alsace $'fn show() { return later }\nlet later = "ok"\nprint(show())'
  [ "$output" = ok ]
  }

@test "wrong number of arguments" {
  alsace $'fn add(a, b) { return a + b }\nadd(1)'
  [ "$status" -eq 1 ]
  [ "$output" = '-e:2: error: add() takes 2 arguments, got 1' ]
  alsace 'fn(x) { return x }()'
  [ "$output" = '-e:1: error: fn() takes 1 argument, got 0' ]
  }

@test "runaway recursion is an error, not a bash segfault" {
  ALSACE_MAX_FRAMES=300 run "$ALSACE" -e $'fn f() { return f() }\nf()'
  [ "$status" -eq 1 ]
  [[ "$output" == '-e:1: error: too much recursion ('*' calls deep)' ]]
  }