_sn() {
  local cur=${COMP_WORDS[COMP_CWORD]} command= lib=${SN_LIB:-$HOME/docs/lib} i
  local commands="init regen pair checkout checkin pick status sync import watch digest inbox fix"
  COMPREPLY=()

  for ((i = 1; i < COMP_CWORD; i++)); do
    case ${COMP_WORDS[i]} in
      --lib) lib=${COMP_WORDS[++i]/#\~/$HOME} ;;
      -*) ;;
      *) command=${COMP_WORDS[i]}; break ;;
    esac
  done

  if [[ $cur == -* ]]; then
    local options=--help
    case $command in
      "") options+=" --lib" ;;
      regen) options+=" --prune" ;;
      inbox) options+=" --redo --model" ;;
      pair | status | import) options+=" --usb" ;;
      sync) options+=" --usb --force --quiet" ;;
    esac
    mapfile -t COMPREPLY < <(compgen -W "$options" -- "$cur")
    return
  fi

  case $command in
    "")
      [[ ${COMP_WORDS[COMP_CWORD - 1]} == --lib ]] ||
        mapfile -t COMPREPLY < <(compgen -W "$commands" -- "$cur")
      ;;
    checkout | checkin)
      [[ -r $lib/manifest ]] || return
      local want=in state hash path typed=${cur//\\/}
      typed=${typed#[\"\']}
      [[ $command == checkin ]] && want=out
      while IFS=$'\t' read -r state hash path; do
        [[ $state == "$want" && $path == "$typed"* ]] &&
          COMPREPLY+=("$(printf '%q' "$path")")
      done < "$lib/manifest"
      ;;
  esac
}
complete -o default -F _sn sn
