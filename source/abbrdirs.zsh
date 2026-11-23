#!/usr/bin/env zsh

# abbrdirs.zsh
# ‾‾‾‾‾‾‾‾‾‾‾‾
# ~/Desktop/CS/Shellscript/abbrpath/source/abbrdirs.zsh
#   ··· hardlinked to ···
# ~/Desktop/CS/Shellscript/dirs/source/abbrdirs.zsh

# ——————————————————————————————————————————————————————————————————————————— #

function abbrdirs () {

  # —— constants ————————————————————————— #

  local -r NUL=$'\0'

  # —— preprocessing ————————————————————— #
  # i.e. if these had to be cached, they could be

  local -rA _nameddirs=(
    "${(@kv)userdirs}"
    "${(@kv)nameddirs}"
  )

  # remove `$HOME` from the assoc, since it's the exception to the `~name` rule
  # note: this whole `$HOME`-workaround will break slightly if either:
  #   - there's another named/user dir mapped to `$HOME`
  #   - `$HOME` is a subdir of another named/user dir (e.g. if `~usr=/Users`)
  #  it won't break, but we won't be finding the most efficient abbreviation
  unset "_nameddirs[$USER]"

  local -a nameddirs_joined=()
  local dirname= dirpath=

  for dirname dirpath in "${(@kv)_nameddirs}"; {
    nameddirs_joined+="$dirpath$NUL$dirname"
  }

  # —— user input & validation ——————————— #

  local -r src_name="$1"              ; local -r src_type="${(Pt)src_name}"
  local -r tgt_name="${2:-$src_name}" ; local -r tgt_type="${(Pt)tgt_name}"

  local error=

  if   [[ $src_name == ''         ]] { error='no array name provided'      } \
  elif [[ $src_type == ''         ]] { error="'$src_name' doesn't exist"   } \
  elif [[ $tgt_type == ''         ]] { error="'$tgt_name' doesn't exist"   } \
  elif [[ $src_type != *array*    ]] { error="'$src_name' is not an array" } \
  elif [[ $tgt_type != *array*    ]] { error="'$tgt_name' is not an array" } \
  elif [[ $tgt_type == *readonly* ]] { error="'$tgt_name' is readonly"     } \

  if [[ -n $error ]] {
    print -ru2 "${(%):-%N}: $error"
    return 1
  }

  # —— processing ———————————————————————— #

  local -ra nameddirs_sorted=(
    # sort the dirs, splitting them back up by nullbyte
    "${(@ps:$NUL:)${(@O)nameddirs_joined}}"

    # add `$HOME` back at the end, which will match if all else fails
    # note: we add `$HOME` here, instead of when defining `_nameddirs`,
    #  since the empty string won't survive the `(s:...:)` expansion
    "$HOME" ''
  )

  local -a abrrd_paths=( "${(@P)src_name}" )

  for dirpath dirname in "${(@)nameddirs_sorted}"; {
    abrrd_paths=( "${(@)abrrd_paths/#$dirpath/~$dirname}" )
  }

  # —— output ———————————————————————————— #

  set -A "$tgt_name" "${(@)abrrd_paths}"
}

# ——————————————————————————————————————————————————————————————————————————— #

# spell:ignore nameddirs abrrd abbrdirs
