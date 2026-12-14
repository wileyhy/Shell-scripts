#!/bin/sh
# benchmark-hashing-programs.sh
# shellcheck disable=SC2292,SC2311
#
#   Script is finished - 28 Oct 2026 WY
    script_version="26.12.14"

target_file_size=1024 # Size of the file to be hashed repeatedly.
iterations=100        # Number of such iterations.
export iterations

  # Bug, terse needs a header.

# (c) 2025,2026 Wiley Young, MIT license
#
# Compare hash speeds at nanoseconds per byte, averaged over
# thousands of iterations.
#
# This script is intended to be run on Bash, Busybox \ash\, Dash,
# Ksh or POSIX \sh\.
#
# Possible future directions:
#   - adding version numbers to output re software packages;
#   - parsing /etc/shells and running the script per shell;
#   - automatically running the script at various iterations;
#   - adding functionality for \dpkg\ & \apt\, \zypper\, \pacman\,
#   \pkg\, \apk\, etc;
#   - adding functionality re other Bourne-derived shells which may
#   be available on other Distros;
#   - allow user to specify from the CLI:
#     - number of iterations;
#     - size of the test file;
#     - type of test file, zero, random or a real file;
#
# List of tested distros and shells, 05 December 2026:
#   Fedora 45
#     bash-5.3.15-2.fc45.x86_64
#       sh(bash)
#     busybox-1.38.0-1.fc45.x86_64 (ie, \ash\)
#       sh(busybox ash)
#     dash-0.5.13.6-1.fc45.x86_64
#       sh(dash)
#     ksh-1.0.10-10.fc45.x86_64 (ie, \ksh93\)
#       sh(ksh93)
#     mksh-59c-16.fc45.x86_64
#       sh(mksh)
#     oksh-7.9-2.fc45.x86_64
#       sh(oksh)
#     yash-2.61-2.fc45.x86_64
#       sh(yash)
#     zsh-5.9.2-3.fc45.x86_64
#       sh(zsh)
#
# HASH PROGRAMS   # DIGEST-LENGTH   # INSECURE
#   b2sum         #   128 c         #
#   cksum         #   9 c           #   *
#   md5sum        #   32 c          #   *
#   sha1sum       #   40 c          #   *
#   sha224sum     #   56 c          #
#   sha256sum     #   64 c          #
#   sha384sum     #   96 c          #
#   sha512sum     #   128 c         #
#   sum           #   5 c           #   *


  #> Debugging
  #set -x #>
  set -e #>

# Settings  
set -u # Nounset
set -C # Noclobber (Do not remove)

# Variables
#
enable_terse_output=No # Vebose output is the default
  #: Dollar #>
  #: "$( readlink /proc/$$/exe )" #>
  #>
  #> These forms worked with both \bash\ and \ksh93\.
  #>            bash ./script.sh  with  #!/bin/env sh
  #>            bash ./script.sh  with  #!/bin/sh
  #>            ./script.sh       with  #!/bin/env bash
  #>            ./script.sh       with  #!/bin/bash

interpreter=$( readlink /proc/$$/exe ) # For use in terse output.
usage_message=$(
cat <<-\EOF
  Usage:
    ./benchmark-hashing-programs.sh [-hItV]
        --help        | -h      Print this help message
        --insecure    | -I      Use known insecure hashes
        --terse       | -t      Print output in terse format
        --version     | -V      Print version information

  Options and operands should be separated by a space.
EOF
)
        # Work in Progress
        #
        #--urandom     | -U      Source of test data: /dev/urandom
        #--devzero     | -Z      Source of test data: /dev/zero [Default]
        #--filename    | -f      Filename of test file
        #--iterations  | -i      Number of iterations; can be a list
                                  #separated by commas
        #--size-file   | -s      Size of test file in bytes; can be a
                                  #list separated by commas

special_parameter_zero=${0##*/} # For use in error messages. 
use_insecure_hashes=No          # Known insecure will be used
                                # automatically if no other hashes
                                # are available.

# Make sure at least one known hash program exists on disk.
#
# Define a newline separated list of on-disk hash programs.
unset list__hash_programs
for cM in \
  "b2sum" \
  "sha512sum" \
  "sha384sum" \
  "sha256sum" \
  "sha224sum" \
  "sha1sum" \
  "md5sum" \
  "cksum" \
  "sum"
do
  if command -v "${cM}" >/dev/null
  then
    : "t:$?:${LINENO}" #>
    if [ -z "${list__hash_programs:-}" ]
    then
      : "t:$?:${LINENO}"
      list__hash_programs=$(
        printf '%s\n' "${cM}"
      )
    else
      : "f:$?:${LINENO}"
      list__hash_programs=$(
        printf '%s\n%s\n' "${list__hash_programs}" "${cM}"
      )
    fi
  else
    : "f:$?:${LINENO}" #>
    continue
  fi
done

# Make an unpredictable filename.
#
# Make a series of random-ish integers; store them in variables.
#
# Based on the number of hash programs available, select which hash
# programs are used for each of the first x4 random-ish variables.
count__hash_programs=$(
  printf '%s\n' "${list__hash_programs:-}" \
    | grep -c '[[:graph:]]'
  )

: "Function definition: __printf_sed__"
# Print the [integer]th item in a list.
#
# Usage:  __printf_sed__ [integer]
#
__printf_sed__ ()
{
  printf '%s' "${list__hash_programs}" \
    | sed -n "${1}p"
}

if [ "${count__hash_programs}" -ge 4 ]
then
  : "t:$?:${LINENO}" #>
  program_0=$( __printf_sed__ 1 ) # Hash program 1st in list
  program_1=$( __printf_sed__ 2 ) # 2nd in list
  program_2=$( __printf_sed__ 3 ) # 3rd
  program_3=$( __printf_sed__ 4 ) # 4th
else
  : "f:$?:${LINENO}" #>
  use_insecure_hashes=Yes # For use in the benchmark comparisons 
                          # later in the script.

  if [ $# -ge 1 ]
  then
    : "t:$?:${LINENO}" #>
    program_0=$( __printf_sed__ 1 ) # All x4 get the 1st program
                                    # on the list.
    program_1=$( __printf_sed__ 1 )
    program_2=$( __printf_sed__ 1 )
    program_3=$( __printf_sed__ 1 )
  else
    : "f:$?:${LINENO}" #>
    printf 'No known hash programs have been installed; exiting.\n'
    exit 2
  fi
fi

arg__cut_c="3-10" # The integer range for \cut -c\
iI=7              # An iterator variable to give some variation to
                  # the output in case there\s only one hash program
                  # available.

: "Function definition: __cut_sed__"
# Centralized defining of \sed\ expressions, for consistency.
#
# Usage:   __cut_sed__ [no arguments]
#
__cut_sed__ ()
{
  cut -c "${arg__cut_c}" \
    | sed -e 's,^0*,,' -e 's,[- ],,g'
}


: "Function definition: __make_randomish__"
# Usage:    __make_randomish__ [name of hash program]
#
# Use a hash program to turn a PID into a random-like integer.
__make_randomish__ ()
{
  # In the \printf\ command, the Dollar Special Variable, \$$\, and
  # the \iI\ iterator are concatenated.
  #
  # In the \awk\ command, the alphabetic characters are removed from
  # the hash value.
  printf '%d\n' "${$}${iI}" \
    | command -p "$1" \
    | awk '{ var1  =  $1; var2  =  gensub( /[A-Za-z]/, "", "g", var1 ); print var2 }' \
    | __cut_sed__
}

  : "Dollar: $$" #>

# In the \sed\ command, remove any leading zeros and any negation
# signs.
rand_0=$( __make_randomish__ "${program_0}" ); iI=$(( iI + 1 ))
rand_1=$( __make_randomish__ "${program_1}" ); iI=$(( iI + 1 ))
rand_2=$( __make_randomish__ "${program_2}" ); iI=$(( iI + 1 ))
rand_3=$( __make_randomish__ "${program_3}" ); iI=$(( iI + 1 ))
rand_4=$(
  printf '%d\n' $((
    $((  ( $$ * rand_3 )  % rand_0  )) * 
    $((  ( $$ * rand_1 )  % rand_2  ))
  )) \
  | __cut_sed__
)
target_file="/tmp/block-file_${rand_4}.dd"
readonly target_file
  #>
  #exit $LINENO #>


:;: "Parse input"
#
if [ 0 -ne $# ]
then
  #: "t:$?:${LINENO}" #>
  for aA in "$@"
  do
    # Bug, in POSIX shell, a case can only select one branch. To
    # accept options in the form \-UZIt\ a series of if..fi\s would
    # be needed.
    case "${aA}" in
      --[Hh]elp | --[Hh]* | -[Hh] | -*[Hh]* )
        #: "\\case\\ branch: --help"
        printf '%s\n' "${usage_message}"
        exit 1
        ;;
      --[Vv]ersion | --[Vv]ers* | -V | -*V* )
        #: "\\case\\ branch: --version"
        printf '%s: Version: %s\n' \
          "${special_parameter_zero}" "${script_version=}"
        exit 1
        ;;
      --terse | --t* | -t | -*t* )
        #: "\\case\\ branch: --terse"
        # Defined as \No\ in section on Variables, above
        enable_terse_output=Yes
        continue
        ;;
      --insecure | --[Ii]* | -I | -*I*)
        #: "\\case\\ branch: --insecure"
        use_insecure_hashes=Yes
        ;;
      * )
        continue
        ;;
      #--urandom | --u* | -U )
        #: "\\case\\ branch: --urandom"
        #continue
        #;;
      #--devzero | --d* | -Z )
        #: "\\case\\ branch: --devzero"
        #continue
        #;;
      # Bug, \-i\ means case insensitive
      #--iterations | --i* | -i )
        #: "\\case\\ branch: --iterations"
        #continue
        #;;
      #--size-file | --si* | -s )
        #: "\\case\\ branch: --size-file"
        #continue
        #;;
      #--filename | --f* | -f )
        #: "\\case\\ branch: --filename"
        #continue
        #;;
    esac
  done
#else : "f:$?:${LINENO}" #>
fi

# Known hashing programs
  #codeblocks \ #> Debugging
set -- \
  b2sum \
  sha224sum \
  sha256sum \
  sha384sum \
  sha512sum
if [ "Yes" = "${use_insecure_hashes}" ]
then
  #: "t:$?:${LINENO}" #>
  set -- "$@" \
  cksum \
  md5sum \
  sha1sum \
  sum
#else : "f:$?:${LINENO}" #>
fi
  #> Debugging
  :;:;: #>
  #exit "${LINENO}" #>
  #reset #>
  #set -x #>

  # Bug, you don\t want to remove a symlink or a non-file file.

:;: "Test file"
if [ -f "${target_file}" ]
then
  #: "t:$?:${LINENO}" #>
  :;: "If the test file already exists then remove it"
  if rm -f -- "${target_file}"
  then
    : "t:$?:${LINENO}" #>
    true > "${target_file}"
  else
    : "f:$?:${LINENO}" #>
    printf '\rm\ failed; exiting.\n'
    exit "${LINENO}"
  fi
#else : "f:$?:${LINENO}" #>
fi

:;: "(Re-)write the test file"
if ! dd if=/dev/zero bs="${target_file_size}" count=1 \
  >>"${target_file}"  2>/dev/null
then
  : "!f:$?:${LINENO}" #>
  printf '\dd\ failed; exiting.\n'
  exit "${LINENO}"
#else : "!t:$?:${LINENO}" #>
fi

# Output: pretty vs terse: For pretty output, print a header.
#
:;: "Is \\enable_terse_output\\ equal to \No\?"
if [ "No" = "${enable_terse_output}" ]
then
  #: "t:$?:${LINENO}" #>
  # Initial output
  printf '# Hashing %d bytes for %d iterations\n' \
    "${target_file_size}" "${iterations}"
#else : "f:$?:${LINENO}" #>
fi
  #exit "${LINENO}" #>
  #set -x #>

:;: "Test each hash binary"
for hH
do
  # At which if..fi would a missing binary trigger \continue\?

  :;: "Gather info"
  if ! stdout__command_v=$( command -v "${hH}" )
  then
    : "!f:$?:${LINENO}" #>
    continue
  #else : "!t:$?:${LINENO}" #>
  fi

  :;: "Is \\stdout__command_v\\ of non-zero length?" 
  if [ -z "${stdout__command_v}" ] # (! -n)
  then
    : "!f:$?:${LINENO}" #>
    printf '#\tFile not found: <%s>\n' "${hH}"
    continue
  #else : "!t:$?:${LINENO}" #>
  fi

  :;: "Get canonicalized pathname"
  if ! stdout__realpath_e=$( realpath -e "${stdout__command_v}" )
  then
    : "f!:$?:${LINENO}" #>
  #else : "t!:$?:${LINENO}" #>
  fi

  # Binary file must exist, and must have executable bit enabled.
  #
  :;: "Is \\stdout__realpath_e\\ of non-zero length?"
  if [ -z "${stdout__realpath_e}" ] # (! -n)
  then
    : "!f:$?:${LINENO}" #>
    printf '#\t\tFile not found: <%s>\n' "${hH}"
    continue
  #else : "!t:$?:${LINENO}" #>
  fi

  :;: "Is \\stdout__realpath_e\\ executable?"
  if [ ! -x "${stdout__realpath_e}" ]
  then
    : "!f:$?:${LINENO}" #>
    printf '#\t\tExecutable file not found: <%s>\n' "${hH}"
    continue
  #else : "!t:$?:${LINENO}" #>
  fi

  :;: "Get \\original_software_package\\ of found executable"
  if ! original_software_package=$( rpm -qf "${stdout__realpath_e}" )
  then
    : "!f:$?:${LINENO}" #>
  #else : "!t:$?:${LINENO}" #>
  fi

  :;: "Is \\original_software_package\\ of non-zero length?"
  if [ -z "${original_software_package}" ] # (! -n)
  then
    : "!f:$?:${LINENO}" #>
    printf '#\t\tOriginal software package not found: <%s>\n' "${hH}"
    continue
  #else : "!t:$?:${LINENO}" #>
  fi

  :;: "Get basename of \\original_software_package\\"
  # Note, sed RE tested against output of \rpm -qa\ on Fedora 44.
  if ! original_software_package_basename=$(
    printf '%s\n' "${original_software_package}" \
      | sed 's,-[0-9]\+\..*.\(x86_64\|noarch\),,g'
    )
  then
    : "!f:$?:${LINENO}" #>
    original_software_package_basename=${original_software_package}
  #else : "!t:$?:${LINENO}" #>
  fi

  :;: "Re-define loop variable \hH\ with output of \\realpath\\"
  hH=${stdout__realpath_e}
  export hH

  :;: "Turn off xtrace"
  case $- in
    *x* ) : set +x ;; #<<< Remove \:\ after debugging! #>
    * ) :;;
  esac

  :;: "Run iterations and capture output of \\command -p time\\"
  #
  # (Re)set index variable
  iI=0
  export iI
  {
    # Notes,
    #   - Why turn off xtrace? Because otherwise it skews the
    #   results, ie, the value of \tT\.
    #   - Why define and export \iI\ outside of the \sh -c\
    #   command? nounset of a dynamic counter variable?
    #   - \zsh\ Reserved Word \time\ does not have \-p\, so the use
    #   of \command -p\ is necessary to force use of the binary
    #   utility (assuming there is one).
    # shellcheck disable=SC2016
    tT=$(
      { command -p time -p sh -c '
          while [ "${iI}" -le "${iterations}" ]
          do
            command -p "$1" "$2" >/dev/null 2>&1
            iI=$( expr "${iI}" + 1 )
          done 2>&1 \
            | tail -n 3' sh "${hH}" "${target_file}"
      } 2>&1
    )
  }
    #> Debugging
    #set -x
    #printf 'tT: <%s>\n\n' "${tT}" #>
    #exit "${LINENO}" #>
    #set -x #>

  :;: "Get the data in usable form"
  #
  # All three data points are captured, in case one wants to run
  # the numbers against any of the three measurements.
  real=$(
    printf '%s' "${tT}" \
      | awk '/real/ { print $2 }'
    )
  user=$(
    printf '%s' "${tT}" \
      | awk '/user/ { print $2 }'
    )
  sys=$(
    printf '%s' "${tT}" \
      | awk '/sys/  { print $2 }'
    )
    #> Debugging
    #echo "real: ${real}" #>
    #echo "user: ${user}" #>
    #echo "sys: ${sys}" #>
    #exit "${LINENO}" #>

  :;: "Use \\bc\\ for floating point arithmetic"
  #
  # Note, \bc\ requires a trailing newline in its input.
  bc_scale=24
  elapsed_time=${real}
  seconds=$(
    printf 'scale=%d; %s / %s\n' \
        "${bc_scale}" "${elapsed_time}" "${iterations}" \
      | bc -s --
  )
  seconds_per_byte=$(
    printf 'scale=%d; %s / %s\n' \
        "${bc_scale}" "${seconds}" "${target_file_size}" \
      | bc -s --
  )
  nanoseconds_per_byte=$(
    printf 'scale=%d; %s * ( 10 ^ 9 )\n' \
        "${bc_scale}" "${seconds_per_byte}" \
      | bc -s --
  )
  nanoseconds_per_byte=$(
    printf '%s' "${nanoseconds_per_byte}" \
      | sed -e 's,0*$,,'
  )
    #> Debugging
    #echo "elapsed_time: ${elapsed_time}" #>
    #echo "seconds: ${seconds}" #>
    #echo "seconds_per_byte: ${seconds_per_byte}" #>
    #echo "nanoseconds_per_byte: ${nanoseconds_per_byte}" #>
    #exit "${LINENO}" #>

  # Output: pretty vs terse: For pretty output, print a header.
  #
  :;: "Does \\enable_terse_output\\ equal \\No\\?"
  if [ "No" = "${enable_terse_output}" ]
  then
    #: "t:$?:${LINENO}" #>
    :;: "Pretty printing"
    #
    # Print a section header
    printf '#\t%-16s\t%s\n' \
      "${stdout__realpath_e}" "${original_software_package_basename}"

    # Print data
    printf '#\t\t%-20s\telapsed time, real\n' "${elapsed_time}"
    #printf '#\t\t%s seconds\n' "${seconds}" #>
    #printf '#\t\t%s seconds per byte\n' "${seconds_per_byte}" #>
    #printf '#\t\t-------^^^^---\n' #>
    printf '#\t\t%-20s\tnano-seconds per byte\n' \
      "${nanoseconds_per_byte}"
  else
    #: "f:$?:${LINENO}" #>
    :;: "Print terse data"
    #
    # interpreter hash-program source-pkg zero-file-size iterations elapsed-time nano
    # [OS real user sys]
    #
    #       Inte  hH    ori   Sz    Uni UZ  it    T     r/u/s ns/B   
    #       1     2     3     4     5   6   7     8     9     10
    printf '%-18s %-22s %-16s %-8s  %s  %s  %-8s  %-8s  %-6s  %s %s\n'\
      "${interpreter}" \
      "${hH}" \
      "${original_software_package_basename}" \
      "${target_file_size}" \
      "B" \
      "Z" \
      "${iterations}" \
      "${elapsed_time}" \
      "real" \
      "${nanoseconds_per_byte}" \
      "ns/B"
      #"${os}" ${real}" "${user}" "${sys}" #>
  fi
done


:;: "Clean up"
if ! rm -f -- "${target_file}"
then
  : "!f:$?:${LINENO}" #>
  printf '\rm\ failed; exiting.\n'
  exit "${LINENO}"
#else : "!t:$?:${LINENO}" #>
fi

# A verbose message
#printf 'Script exited normally\n' #>

# Done
exit 00
