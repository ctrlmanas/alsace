#!/usr/bin/env bats
# shellcheck shell=bash disable=SC2154
load helper
@test "arithmetic follows precedence and bash's integer rules" {
  alsace 'print(2 + 3 * 4, (2 + 3) * 4, 10 - 3 - 2, -7 / 2, 7 % -3, -(4))'
  [ "$status" -eq 0 ]
  [ "$output" = '14 20 5 -3 1 -4' ]
  }

@test "strings join with +, repeat with *, compare alphabetically" {
  alsace 'print("n = " + 3, 1 + "x", "ab" * 3, "apple" < "banana", "b" <= "a", "x" >= "x")'
  [ "$output" = 'n = 3 1x ababab true false true' ]
  }

@test "equality never converts types" {
  alsace 'print(1 == 1, 1 == "1", "a" != "a", nil == nil, true == 1)'
  [ "$output" = 'true false false true false' ]
  }

@test "truthiness: false, nil, 0 and empty string are false" {
  alsace 'print(not false, not nil, not 0, not "", not "0", not 1, !true)'
  [ "$output" = 'true true true true false false false' ]
  }

@test "and / or short-circuit and return the deciding value" {
  alsace 'print(nil or "default", 0 and crash(), 3 and 4, false or nil)'
  [ "$output" = 'default 0 4 nil' ]
  }

@test "variables, assignment and compound assignment" {
  alsace $'let x = 5\nx = x * 2\nx += 3\nx -= 1\nlet s = "a"\ns += "b"\nprint(x, s)'
  [ "$output" = '12 ab' ]
  }

@test "if / else if / else" {
  alsace $'let x = 14\nif x > 100 { print("big") } else if x > 10 { print("medium") } else { print("small") }'
  [ "$output" = 'medium' ]
  }

@test "while with break and continue" {
  alsace $'let i = 0\nlet total = 0\nwhile i < 10 {\n  i += 1\n  if i % 2 == 0 { continue }\n  if i > 7 { break }\n  total += i\n}\nprint(total, i)'
  [ "$output" = '16 9' ]
  }

@test "let inside a block stays in the block" {
  alsace $'let x = 1\nif true {\n  let x = 2\n  let inner = 3\n  print(x)\n}\nprint(x)\nprint(inner)'
  [ "$status" -eq 1 ]
  [ "${lines[0]}" = 2 ]
  [ "${lines[1]}" = 1 ]
  [ "${lines[2]}" = "-e:8: error: 'inner' isn't defined" ]
  }

@test "assignment changes the outer variable" {
  alsace $'let n = 0\nif true { n = 5 }\nprint(n)'
  [ "$output" = 5 ]
  }

@test "type, str and num" {
  alsace 'print(type(1), type("s"), type(true), type(nil), type(print), str(12) + 3, num(" -042 "), num("4x"))'
  [ "$output" = 'number string bool nil function 123 -42 nil' ]
  }

@test "runtime errors stop the program and give the line" {
  alsace $'print("before")\nprint(1 / 0)\nprint("after")'
  [ "$status" -eq 1 ]
  [ "$output" = $'before\n-e:2: error: division by zero' ]
  }

@test "runtime error messages" {
  alsace 'print(y)';           [ "$output" = "-e:1: error: 'y' isn't defined" ]
  alsace 'z = 3';              [ "$output" = "-e:1: error: 'z' isn't defined (create it with 'let z = ...')" ]
  alsace 'print("a" - 1)';     [ "$output" = "-e:1: error: can't use '-' on a string and a number" ]
  alsace 'print(-"s")';        [ "$output" = "-e:1: error: can't negate a string" ]
  alsace 'type(1, 2)';         [ "$output" = '-e:1: error: type() takes 1 argument, got 2' ]
  alsace 'print(1)(2)';        [ "$output" = $'1\n-e:1: error: can\'t call a nil' ]
  }

@test "a failed argument stops the call" {
  alsace 'print("never", nope)'
  [ "$output" = "-e:1: error: 'nope' isn't defined" ]
  }