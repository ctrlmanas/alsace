#!/usr/bin/env bats
# shellcheck shell=bash disable=SC2154
load helper

tokens() { run "$ALSACE" --tokens -e "$1"; }

@test "numbers, names and keywords" {
  tokens 'let x1- 42'
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = $'1\tlet' ]
  [ "${lines[1]}" = $'1\tid\tx1' ]
  [ "${lines[2]}" = $'1\t=' ]
  [ "${lines[3]}" = $'1\tnum\t42' ]
}

@test "leading zeros are decimal, not octal" {
  tokens '08 007'
  [ "${lines[0]}" = $'1\tnum\t8' ]
  [ "${lines[1]}" = $'1\tnum\t7' ]
}

@test "two-character operators win over one-character ones" {
  tokens 'a == b != c <= d >= e += f -= g'
  [[ "$output" == *$'\t==\n'* ]]
  [[ "$output" == *$'\t!=\n'* ]]
  [[ "$output" == *$'\t<=\n'* ]]
  [[ "$output" == *$'\t>=\n'* ]]
  [[ "$output" == *$'\t+=\n'* ]]
  [[ "$output" == *$'\t-=\n'* ]]
}

@test "string escapes" {
  tokens '"a\tb" "say \"hi\"" "back\\slash" "odd\q"'
  [ "${lines[0]}" = $'1\tstr\t"a\tb"' ]
  [ "${lines[1]}" = $'1\tstr\t"say "hi""' ]
  [ "${lines[2]}" = $'1\tstr\t"back\\slash"' ]
  [ "${lines[3]}" = $'1\tstr\t"odd\\q"' ]
}

@test "comments are skipped, lines are counted" {
  tokens $'# just a comment\nx # trailing\n\ny'
  [ "${lines[0]}" = $'1\tnl' ]
  [ "${lines[1]}" = $'2\tid\tx' ]
  [ "${lines[4]}" = $'4\tid\ty' ]
}

@test "unterminated string is a syntax error with a line number" {
  tokens $'let a = 1\nlet s = "oops'
  [ "$status" -eq 1 ]
  [ "$output" = '-e:2: syntax error: string never ends (strings can'\''t span lines)' ]
}

@test "unknown characters are reported" {
  tokens 'x @ y'
  [ "$status" -eq 1 ]
  [[ "$output" == *"unexpected character '@'"* ]]
}