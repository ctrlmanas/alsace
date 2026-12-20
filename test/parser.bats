#!/usr/bin/env bats
# shellcheck shell=bash disable=SC2154
load helper

ast() { run "$ALSACE" --ast -e "$1"; }

# Trees are compared without the outer "block" line, with indentation squeezed to one space per level.
tree() { printf '%s\n' "${lines[@]:1}" | sed 's/^  //; s/  / /g'; }

@test "* binds tighter than +" {
  ast '1 + 2 * 3'
  [ "$status" -eq 0 ]
  [ "$(tree)" = "$(printf '%s\n' '+' ' 1' ' *' '  2' '  3')" ]
}

@test "parentheses override precedence" {
  ast '(1 + 2) * 3'
  [ "$(tree)" = "$(printf '%s\n' '*' ' +' '  1' '  2' ' 3')" ]
}

@test "subtraction is left-associative" {
  ast '10 - 3 - 2'
  [ "$(tree)" = "$(printf '%s\n' '-' ' -' '  10' '  3' ' 2')" ]
}

@test "not is looser than ==, and is tighter than or" {
  ast 'not a == b or c and d'
  [ "$(tree)" = "$(printf '%s\n' 'or' ' not' '  ==' '   a' '   b' ' and' '  c' '  d')" ]
}

@test "unary minus, calls, indexes and fields chain" {
  ast '-f(1)[2].x'
  [ "$(tree)" = "$(printf '%s\n' 'neg' ' index' '  index' '   call' '    f' '    1' '   2' '  "x"')" ]
}

@test "named functions become let + fn" {
  ast 'fn add(a, b) { return a + b }'
  [ "${lines[1]}" = '  let add' ]
  [ "${lines[2]}" = '    fn add(a b)' ]
}

@test "if / else if / else, with else on its own line" {
  ast $'if a { 1 }\nelse if b { 2 }\nelse { 3 }'
  [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "${lines[@]}" | grep -c '^ *if$')" -eq 2 ]
  [ "$(printf '%s\n' "${lines[@]}" | grep -c '^ *else$')" -eq 2 ]
}

@test "lists and maps may span lines and end with a comma" {
  ast $'let m = {\n  name: "al",\n  "x y": [1,\n    2,],\n}'
  [ "$status" -eq 0 ]
  [[ "$output" == *'"x y"'* ]]
}

@test "compound assignment to a field" {
  ast 'm.count += 1'
  [ "${lines[1]}" = '  assign +=' ]
}

@test "syntax errors name the line and what was found" {
  ast $'let a = 1\nlet = 2'
  [ "$status" -eq 1 ]
  [ "$output" = "-e:2: syntax error: expected a name after 'let', got '='" ]
  ast 'print(1'
  [ "$output" = "-e:1: syntax error: expected ')', got end of file" ]
  ast $'if x {\n  y'
  [ "$output" = "-e:2: syntax error: missing '}' for the block opened on line 1" ]
  ast 'let x = 1 let y = 2'
  [[ "$output" == *"after the statement, got 'let'" ]]
  ast '1 = 2'
  [[ "$output" == *"can't assign to that"* ]]
}

@test "return, break and continue are checked where they appear" {
  ast 'return 1'
  [[ "$output" == *"'return' outside a function" ]]
  ast 'break'
  [[ "$output" == *"'break' outside a loop" ]]
  ast 'while x { fn f() { continue } }'
  [[ "$output" == *"'continue' outside a loop" ]]
  ast 'fn f() { while x { if y { break } }; return 1 }'
  [ "$status" -eq 0 ]
}