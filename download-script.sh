#!/usr/bin/env sh
# download-script.sh
# shellcheck disable=SC2319

# A wrapper around \wget\.
# (c) 2026, Wiley H Young, MIT License
script_version=26-12-15


#set -x #>
set -Cue
: "LINENO: ${LINENO:=na}" #>

usage=$(cat << EOF
# download_script.sh, version ${script_version}
# A wrapper around \\wget\\.
#
#     Usage: ./download_script.sh                  # Prints this msg
#            ./download_script.sh [name of script] # Downloads script
#
#         Input must be just one of:
#             - README.md
#             - benchmark-hashing-programs.sh
#             - candr.sh
#             - download-script.sh
#             - fake-prng.bash
#             - verify-finnix.sh
# Note,
#       \\wget\\ will not overwrite an existing file; it will just
# append a digit to the end of an identical new file, eg, \\candr.sh\\
# would be saved as \\candr.sh.1\\; also, Noclobber is enabled.
#
EOF
)

if [ $# -eq 1 ]
then
  : "t:$?:${LINENO}" #>
  case "$1" in
    'README.md'                     | \
    'benchmark-hashing-programs.sh' | \
    'candr.sh'                      | \
    'download-script.sh'            | \
    'fake-prng.bash'                | \
    'verify-finnix.sh'              )
      url="https://raw.githubusercontent.com/wileyhy/Shell-scripts/refs/heads/main/$1"
      ;;
    --help | -h | * )
      printf '%s\n' "${usage}"
      exit 1
  esac
else
  : "f:$?:${LINENO}" #>
  printf '%s\n' "${usage}"
  exit 1
fi


if command -v wget >/dev/null
then
  : "t:$?:${LINENO}" #>
  if wget "${url}"
  then
    : "t:$?:${LINENO}" #>
  else
    : "f:$?:${LINENO}" #>
    printf 'wget failed\n'
    exit 3
  fi
else
  : "f:$?:${LINENO}" #>
  printf 'wget not found\n'
  exit 2
fi

exit 00
