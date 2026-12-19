#!/usr/bin/env bash
# alsace: a tiny scripting language. written in bash.

set -o nounset -o pipefail

ALSACE_VERSION=0.1.0
SRC_NAME=-          # file name for error messages
MODE=run            # run | tokens | ast | repl

Usage() {
  cat <<'EOF'
Usage: alsace [options] [FILE [ARGS...]]

  -e CODE     Run CODE instead of a file
  --tokens    Print the tokens and stop
  --ast       Print the syntax tree and stop
  -h, --help  This help
  --version   Print this version

With no FILE, alsace starts a REPL (or reads the program from stdin when it isn't a terminal).
EOF
}

# ----- tokenizer
# turns source text into three parallel arrays. for keywords and operators the type is the text itself ("let", "=="", "{"), so the parser can just compare types.
# at least that's the running idea.

T_TYPE=() T_VAL=() T_LINE=()
KEYWORDS=' let fn if else while for in return break continue true false nil and or not '

RE_SPACE='^[[:space:]]+'
RE_NUM='^[0-9]+'
RE_ID='^[A-Za-z_][A-Za-z0-9_]*'
RE_STR='^"(([^"\\]|\\.)*)"'
RE_OP2='^(==|!=|<=|>=|\+=|-=)'
RE_OP1='^[][(){},.:;+*/%<>=!-]'

syntax_error() { # line message
 printf '%s:%s: syntax error: %s\n' "$SRC_NAME" "$1" "$2" >&2
 exit 1
}

add_token() { T_TYPE+=("$1") T_VAL+=("$2") T_LINE+=("$3"); }

# \n \t \" \\ inside string literals. anything else keeps its backslash
unescape() {
  local s=$1 out='' c
  while [[ $s == *\\* ]]; do
    out+=${s%%\\*}
    s=${s#*\\}
    c=${s:0:1} s=${s:1}
    case $c in
      n) out+=$'\n' ;;
      t) out+=$'\t' ;;
      '"') out+='"' ;;
      \\) out+=\\ ;;
      *) out+="\\$c" ;;
    esac
  done
  REPLY=$out$s
}

tokenize() { # source
  local line rest word lineno=0
  T_TYPE=() T_VAL=() T_LINE=()
  while IFS= read -r line || [[ -n $line ]]; do
    ((++lineno))
    rest=$line
    while [[ -n $rest ]]; do
      if [[ $rest =~ $RE_SPACE ]]; then
        :
      elif [[ $rest == '#'* ]]; then
        break
      elif [[ $rest =~ $RE_NUM ]]; then
        add_token num "$((10#${BASH_REMATCH[0]}))" "$lineno"
      elif [[ $rest =~ $RE_ID ]]; then
        word=${BASH_REMATCH[0]}
        if [[ $KEYWORDS == *" $word "* ]]; then
          add_token "$word" "$word" "$lineno"
        else
          add_token id "$word" "$lineno"
        fi
      elif [[ $rest =~ $RE_STR ]]; then
        unescape "${BASH_REMATCH[1]}"
        add_token st "$REPLY" "$lineno"
      elif [[ $rest == '"'* ]]; then
        syntax_error "$lineno" "string never ends (strings can't span lines)"
      elif [[ $rest =~ $RE_OP2 || $rest =~ $RE_OP1 ]]; then
        add_token "${BASH_REMATCH[0]}" "${BASH_REMATCH[0]}" "$lineno"
      else
        syntax_error "$lineno" "unexpected character '${rest:0:1}'"
      fi
      rest=${rest:${#BASH_REMATCH}}
    done
    add_token nl '' "$lineno"
  done <<< "$1"
  add_token eof '' "$lineno"
}

print_tokens() {
  local i
  for i in "${!T_TYPE[@]}"; do
    case ${T_TYPE[1]} in
      num|id) printf '%s\t%s\t%s\n' "${T_LINE[i]}" "${T_TYPE[i]}" "${T_VAL[i]}" ;;
      str)    printf '%s\tstr\t"%s"\n' "${T_LINE[i]}" "${T_VAL[i]}" ;;
      *)      printf '%s\t%s\n' "${T_LINE[i]}" "${T_TYPE[i]}" ;;
    esac
  done
}

# ----- main

read_source() { # file -> REPLY
  [[ -r $1 ]] || { printf 'alsace: can'\''t read %s\n' "$1" >&2; exit 2; }
  REPLY=$(< "$1")
}

main() {
  local code='' have_code=0
  while (($#)); do
    case $1 in
      -e)        [[ $# -ge 2 ]] || { echo 'alsace: -e needs some code' >&2; exit 2; }
                 code=$2 have_code=1 SRC_NAME=-e; shift 2; break ;;
      --tokens)  MODE=tokens; shift ;;
      --ast)     MODE=ast; shift ;;
      -h|--help) usage; exit 0 ;;
      --version) echo "alsace $ALSACE_VERSION"; exit 0 ;;
      --)        shift; break ;;
      -?*)       echo "alsace: unknown option $1 (try --help)" >&2; exit 2 ;;
      *)         break ;;
    esac
  done

  if ((!have_code)); then
    if (($#)); then
      read_source "$1"; code=$REPLY SRC_NAME=$1; shift
    else
      code=$(cat) SRC_NAME='<stdin>'
    fi
  fi

  tokenize "$code"
  case $MODE in
    tokens) print_tokens ;;
    *) echo "alsace: running progams isn't built yet (try --tokens)" >&2; exit 2 ;;
  esac
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi