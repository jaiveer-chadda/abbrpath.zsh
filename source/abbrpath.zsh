#!/usr/bin/env zsh

abbrpath abbreviatepath () {
  setopt local_options warn_create_global warn_nested_var

  # —— Process Args ———————————————————————————————————————————————————————— #

  local -H do_colour='auto' run_w_cmd= excl_{var,dir}s=
  local -i 2 search_assocs=1 follow_links=0 do_pwd=0 do_quotes=-1

  local -H opt OPTIND OPTARG
  while { getopts 'C:v:d:c:AlqQp' opt; } { #
    case "$opt" {
      ( C ) run_w_cmd="$OPTARG" ;;
      ( v ) excl_vars="$OPTARG" ;;
      ( d ) excl_dirs="$OPTARG" ;;
      ( c ) do_colour="$OPTARG" ;;
      ( A ) search_assocs=0     ;;
      ( l ) follow_links=1      ;;
      ( q ) do_quotes=1         ;;
      ( Q ) do_quotes=0         ;;
      ( p ) do_pwd=1            ;;
      ( * ) return 1            ;;
    }
  }
  shift OPTIND-1

  local -i 2 do_cmd=0
  if [[ -n "$run_w_cmd" ]] do_cmd=1

  # —— Set Colours —————————————————————————————————————————————————————————— #

  local -A colours=(
    [command]=$'\e[94m'  [dollar]=$'\e[31m'  [bracket]=$'\e[38;5;103m'
    [varname]=$'\e[97m'  [string]=$'\e[38;2;166;227;161m'  [reset]=$'\e[m'
  )

  # if stdout isn't a tty, or colours are disabled, AND it wasn't overridden
  if [[ ( ! -t 1 || "$do_colour" == n* ) && "$do_colour" != (always|y*) ]] {
    colours=()
  }

  # —— TODO ———————————————————————————————————————————————————————————————— #
  #y)TODO: finish implementing this functionality
  # if (( do_pwd )) excl_vars+='PWD;OLDPWD'
  # local -raH excluded_vars=( "${(s.;.)excl_vars}" )
  # local -raH excluded_dirs=( "${(s.;.)excl_dirs}" )
  #

  # ———————————————————————————————————————————————————————————————————————— #
  # —— Find all Valid Assoc. Arrays ———————————————————————————————————————— #

  local -A env_vars
  local name assoc key value

  setopt extended_glob no_rematch_pcre

  if (( search_assocs )) {
    local -ra raw_assocs=( "${(@f)$( typeset -A )}" )
    #
    for assoc in "${(@)raw_assocs}"; {
      # if  it has a value assigned to it (contains an equals)
      # and it has at least one element which is a path
      # and it isn't empty, eg. `abcdef=( )`
      if [[ "$assoc" == *=*
        &&  "$assoc" == *]=(\"|($|)\'|)/*
        &&  "$assoc" != [^=]##=\(\ ##\)
      ]] {
        name="${assoc/%=*}"
        for key value in "${(@Pkv)name}"; {
          key="${name}[$key]"
          env_vars[$key]="$value"
        }
      }
    }
  }

  # —— Final Valid Env Vars ———————————————————————————————————————————————— #

  local var_name_val
  local -ra raw_env_vars=( "${(@f)$( typeset )}" )

  for var_name_val in "${(@)raw_env_vars}"; {
    name="${${var_name_val/%=*}/#* }"
    value="${var_name_val/#*=}"
    #
    # these checks are explained below; they're too long to fit here lol
    if [[ ( $value == [~/][:]# )
      &&  ( $name  != *PWD  || $do_pwd -eq 1 )
      &&  ( $name  != *PATH && $name != _autocomplete* )
    ]] {
      env_vars[$name]="${value/#\~/$HOME}"
    }
  }

  # —— Find Best Match ————————————————————————————————————————————————————— #

  local input="${1:-"$PWD"}"

  if [[ $input == .* ]] input="${input:a}"
  if (( follow_links )) input="${input:P}"

  input="${input/#\~/$HOME}"

  local match_name
  local -i 10 match_len=-1

  for name value in "${(@kv)env_vars}"; {
    # if `$value` isn't a prefix of the `$input` path we don't care about it
    if [[ "$input/" != "$value"*/ ]] continue
    # now, accept the new var as a match, if either:
    # – the new path is shorter than the old one
    # – the path lens are equal, but `$name` is shorter than the current name
    if  (( $#value > match_len
      || ( $#value == match_len && $#name < $#match_name ) )) {
      match_len=${#value}
      match_name="$name"
    }
  }

  local -r match_val="$env_vars[$match_name]"

  # —— Format & Display ———————————————————————————————————————————————————— #

  local   dollar_hl="$colours[dollar]\$$colours[varname]"
  local -r lbracket="$colours[bracket][$colours[varname]"
  local -r rbracket="$colours[bracket]]$colours[string]"

  if [[ "$match_val" == $HOME ]] match_name= dollar_hl='~'
  if (( $#match_val  == 0     )) match_name= dollar_hl=

  local command newline quote

  # if the user explicitly asked for quotes, do quotes
  #  if they didn't, then only display quotes if there's a command to print
  if (( do_quotes == 1 || ( do_quotes == -1 && do_cmd ) )) {
    # HOWEVER, never do quotes if the first char is a `~`
    if [[ "$dollar_hl" != '~' ]] {
      # if a match (var) exists, then use double quotes, otherwise use singles
      if [[ -n "$match_name" ]] { quote=\"; } else { quote=\'; }
      # colour the quotes
      quote="$colours[string]$quote$colours[reset]"
    }
  }

  if ((     do_cmd  )) command="$colours[command]$run_w_cmd$colours[reset] "
  if [[ -n $colours ]] newline=$'\n'

  local highlighted_match="$match_name"
  highlighted_match="${${highlighted_match/\[/$lbracket}/\]/$rbracket}"
  highlighted_match="$dollar_hl$highlighted_match$colours[string]"
  highlighted_match="${input/#$match_val/$highlighted_match}"

  echo -nE - "$command$quote$highlighted_match$quote$newline"
}

# ——————————————————————————————————————————————————————————————————————————— #
# ——————————————————————————————————————————————————————————————————————————— #

if [[ "$ZSH_EVAL_CONTEXT" == 'toplevel' ]] {
  abbrpath $@ "${0:a}"
  abbrpath $@ "$HOME/Desktop/CS/Shellscript/see_string/source/main.zsh"
  abbrpath $@ "$CSD[shell]/see_string/source/main.zsh"
}

# ——————————————————————————————————————————————————————————————————————————— #
# ——————————————————————————————————————————————————————————————————————————— #
#
#  $env_vars Inclusion/Exclusion Rules
#  ‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾
#  1. Only include valid paths
#    - i.e. only include values that start with a slash `/` or tilde `~`
#      - also replace the tilde with $HOME when assigning it to the assoc
#
#  2. Ignore `$PWD` and `$OLD_PWD` by default
#    - the whole point of this program is to be able to find an abbreviated
#      path to a file/directory
#      - and that file/dir is usually going to be somewhere near you
#    - so it would be kinda annoying to say:
#      - "how can I reference this directory I'm in, as tersely as possible",
#        and the program going "oh! it's just $PWD!"
#    - I've left the ability to reenable PWD-checking behind a flag tho
#
#  3. Exclude `$PATH`-like variables (eg. $PATH, $MANPATH, $FPATH, etc.)
#    - namely, exclude variables that both:
#      - end in `PATH`, and
#      - have colons `:` in them
#    - normal filepaths are allowed to have colons in them, but don't work
#      well with PATH variables, which use colons as delimiters
#      - so  `my_file='/Users/jv/Files:Projects'` is included
#      - and `MY_PATH='/Users/jv/aLotOfProjects'` is included
#      - but `SYSPATH='/bin:/sbin:/usr/bin'`      is excluded
#    - this exclusion will have a false negative, in that it wont exclude:
#      - `XDG_DATA_DIRS='/usr/local/share:/usr/share'`
#      - but this shouldn't be an issue, since it'll be filtered out later
#    - but it'll also have a false positive, excluding smth like:
#      - `MY_PATH='/Users/jv/Files:Projects'`
#    - I don't rly know how to fix this, without checking that every path
#      between colons is a valid path, but I think this is such an edge case
#      that it doesn't rly matter
#
# ——————————————————————————————————————————————————————————————————————————— #

# spell:ignoreRegExp /\\e\[[0-9;]+?m\B/g
