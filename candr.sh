#!/bin/sh
# candr.xtrace / canonicalize-dir.sh
# shellcheck disable=SC2028,SC2268,SC2310,SC2329
#
script_version=26-12-18 # Script is incomplete & unfinished.
#
\set -x #>
\set -eu #>
#
#
#   Manual canonicalization of directories. Output can be in brief or
# verbose formats; brief is the default; script accepts multiple
# operands.
#
#   Goals: that this script...
#     - Is written for any Posix 2008 compliant shell.
#
#   (c) Wiley Young 2026, MIT License
#
#
# Tested on these distros and shells:
#   - Fedora 45:
#     - candr.sh, version 26.12.05:
#       - bash          bash-5.3.15-2.fc45.x86_64
#       -   sh(bash)
#       - busybox ash 	busybox-1.38.0-1.fc45.x86_64 (An Ash variant)
#       -   sh(busybox)
#       - dash        	dash-0.5.13.6-1.fc45.x86_64 (Debian Ash)
#       -   sh(dash)
#       - ksh93        	ksh-1.0.10-10.fc45.x86_64 (AT&T ksh93)
#       -   sh(ksh93)
#       - mksh        	mksh-59c-16.fc45.x86_64 (MirBSD ksh)
#       -   sh(mksh)
#       - oksh        	oksh-7.9-2.fc45.x86_64 (OpenBSD ksh, based
#                         on pdksh)
#       -   sh(oksh)
#       - yash        	yash-2.61-2.fc45.x86_64
#       -   sh(yash)
#       - zsh         	zsh-5.9.2-3.fc45.x86_64
#       -   sh(zsh)
#
#   - Debian 13
#     - candr.sh, version 26.12.12
#       - bash 5.2.37-2+b10
#       -   sh(bash)
#       - busybox-static 1:1.37.0-6+b9
#       -   sh(busybox)
#       - dash 0.5.12-12
#       -   sh(dash)
#       - mksh 59c-41+b2
#       -   sh(mksh)
#       - ksh93u+m 1.0.10-2
#       -   sh(ksh93)
#       - zsh 5.9-8+b25
#       -   sh(zsh)
#       X- rc 1.7.4+97.gceb59bb-5+b1
#       X- csh
#       X- sash 3.8-7+b13
#       X- xonsh 0.19.4+dfsg-1
#       X- fish 4.0.2-1
#       X- elvish 0.21.0-2+b7
#       X- tcsh 6.24.13-2



#  Notes:
#   - This script
#     - Variable \cmd_str_..\ is defined as a particular invocation
#     so that (a) command execution and (b) the various related
#     messages can all use or reference the precise same command
#     string.
#     - Re variables \local__one\ and similar: these are
#     global variables.
#     - Re why filenames beginning with a hyphen are by default
#     disallowed in this script, see Posix \08, General Concepts
#     4.7.
#     - Variables of the form \ec1\ are used for transmitting the
#     value of the exit code from the if list to \:\ into
#     \return_code_for_script\.
#     - Re __check_for_variable_assignment__ (Note)
#     This particular function is used in \if...fi\ tests, so the
#     fact that it ends with a pipeline which could return false is
#     intended. However, as a standalone function, if the variable at
#     \$1\ has no assigned value, or if the variable in question is
#     not included in the output of \set\, then errexit causes the
#     script to halt. To have halted would have been an error. Yet,
#     it\s Posix \08, so the least confusing workaround has been
#     applied.
#
#   - Posix 2008
#     - In Posix \08, the handling of \//\ is intentionally
#     implementation defined, so catch it, flag it as an error, and
#     write a warning to Stderr. See spec. on \dirname\.
#     - Special Built-ins per Posix \08 -- break : continue . eval
#     exec exit export readonly return set shift times trap unset
#
#   - \:\
#     - On Debian 13
#     	- ksh93u+m version 1.0.10-2, \unset -f\ prints an error when
#     	\:\ is an argument.
#       - zsh version 5.9-8+b25, for \unset [no arguments]\,
#       including \:\ causes a fatal syntax error: \\invalid
#       parameter name\\.
#     - On Fedora 45 in \dash\, \unset [no options]\ cannot handle
#     \:\ as a variable name.
#
#   - \!\
#     - The \!\ keyword doesn\t print in xtrace in bash
#
#   - \$0\
#     - Per testing in \bash\, the Special Variable zero is of
#     global scope.
#
#   - \awk\
#     - In Posix \08 \awk\, \split()\ is indeed specified.
#     - Reportedly, in Busybox \awk\ is optional.
#
#   - \bash\
#     - Redirections are applied before any expansions occur.
#     - When called from a restricted interactive shell, the script
#     does not inherit the restricted setting.
#     - Defining directories with a trailing forward slash will
#     effect whether \[[\, \test\, \[\ and \stat\ dereference
#     symlinks. However, \realpath -e\ will still resolve such
#     strings correctly.
#     - If PATH is set RO in the interactive calling shell, in the
#     script PATH can still be altered.
#     - Evidently, PIPESTATUS cannot be removed from Bash\s
#     environment.
#     - Names of Special Built-ins cannot be used as names of
#     functions (ie, \unset\), per testing with Bash in \--posix\
#     mode.
#
#   - \busybox\
#     - Busybox \grep\ does have \-q\ as of v.1.37.0.
#
#   - \codeblocks\
#     - \codeblocks\ is not Posix at all, 2008-2024, and not
#     installed.
#
#   - \dash\
#     - \eval\ cannot accept the string \--\ to signify end of
#     options.
#     - On Fedora 45 in \dash\, \unset [no options]\ cannot handle
#     \:\ as a variable name.
#     - In Debian 13, \dash\ version ~0.5.11-ish, there\s a bug
#     where LINENO by default doesn\t have a value.
#
#   - \enable\
#     - \enable\ is not Posix at all, 2008-2024, and is installed.
#
#   - \env\
#     - \#!/bin/env -i sh\ fails.
#
#   - \getconf\
#     - On Fedora 45, the default values according to \getconf\:
#     NAME_MAX = 255; PATH_MAX = 4096
#
#   - \grep\
#     - The \-q\ option to \grep\ does exist in Posix \08.
#
#   - \hash\
#     - The \-r\ option to \hash\ does exist in Posix \08.
#     - evidently, \hash\ is not available in \oksh\
#     - For removing the hash table so that PATH lookups are forced
#     and therefore current, Posix \08 recommends \PATH=${PATH}\ in
#     spec. on \hash\.
#
#   - \id\
#     - The GNU Coreutils 9.11 version of \id\ requires /etc/passwd,
#     but that doesn\t necessarily mean that other implementations
#     do also. The Posix \08 spec. of \id\ doesn\t mention
#     /etc/passwd at all.
#
#   - \ksh93\
#     - On Debian 13, ksh93u+m version 1.0.10-2, \unset -f\ prints an
#     error when \:\ is an argument.
#
#   - \mksh\
#     - On Debian 13, \mksh\ version 59c-41+b2 doesn\t have \type\;
#     \command -V\ is used as a replacement.
#
#   - \oksh\
#     - evidently, \hash\ is not available.
#
#   - \pathchk\
#     - The \pathchk\ utility offers three separate sets of tests;
#     there is no overlap between said sets in the specification, but
#     in GNU utilities there is.
#     - \pathchk [no arguments]\ checks \\each component of each
#     pathname of the underlying file system\\ using PATH_MAX and
#     NAME_MAX, for any non-searchable directory, and for any
#     character that is invalid in its containing directory, under
#     Posix \08.
#
#   - \readlink\
#     - not specified in Posix until \24.
#
#   - \readonly\
#     - For \readonly\ without arguments, the results are
#     unspecified in Posix \08
#
#   - \realpath\
#     - not specified in Posix until \24.
#
#   - \set\
#     - In Posix, \set -o posix\ DNE, in 2008 or 2024.
#
#   - \type\
#     - In POSIX \08, for printing functions use \type\. The \set\
#     built-in does\t print them yet, as it does in version 5.3 of
#     Bash.
#     - The \-P\ option to \type\ is not portable.
#     - On Debian 13, \mksh\ version 59c-41+b2 doesn\t have \type\;
#     \command -V\ is used as a replacement.
#
#   - \unset\
#     - In Busybox 1.37, \unset\ without \-f\ doesn\t unset
#     functions.
#     - Not all \unset\s have \-f\, ie, Solaris 11.2 \sh\. However,
#     the Solaris 11.2 man page for unset\1\ reads, \\For each name,
#     \unset\ removes the corresponding variable or function value.\\
#     Still, historical versions of \unset\ may not have included the
#     unsetting of functions.
#     - In Posix \08, for Special Built-in \unset\, option \-f\ is
#     specified.
#     - Option \-v\ of utility \unset\ is in fact specified in \08.
#
#   - \which\
#     - \which\ is not Posix at all, 2008-2024, and is installed.
#
#   - \yash\
#     - \printf\ conversion specifier \%b\ requires octal, and will
#     not convert hexidecimal.
#
#   - \zsh\
#     - \set +x\ within a function appears to be in local scope.
#     - \command\ cannot find built-ins, apparently.
#     - \time\ in Zsh is a Reserved Word and does not have the \-p\
#     option.
#     - in Debian 13, \zsh\ version 5.9-8+b25
#       - \LINENO\ is a readonly variable.
#       - \unset -f\ prints \\no such hash table element\\ for any
#       string which is not a function; per testing, it\s quiet for
#       actual functions, though. So the \2>/dev/null\ is used, and
#       the \:\s are included in the \unset\ commands again.
#
#   - BASH_ENV
#     - In Bash 5.3, the BASH_ENV parameter is sourced by non-
#     interactive shells. When bash is invoked as \sh\, it enters
#     posix mode after reading the startup files. So a value of
#     BASH_ENV could have an effect, but only before the script is
#     executed, so unsetting BASH_ENV would not have any effect.
#
#   - ENV
#     - In Posix \08 \sh\, the ENV parameter is not expanded in a
#     noninteractive shell. So any value of ENV won\t have any
#     effect.
#
#   - LINENO
#     - LINENO does exist in Posix \08.
#     - in Debian 13, \zsh\ version 5.9-8+b25, \LINENO\ is a readonly
#     variable
#     - In Debian 13, \dash\ version ~0.5.11-ish, there\s a bug
#     where LINENO by default doesn\t have a value.
#
#   - POSIXLY_CORRECT
#     - Also, it appears that POSIXLY_CORRECT also DNE exist in
#     Posix \08 or \24.
#     - The POSIXLY_CORRECT environment variable is from GNU -- see
#     GNU Coreutils manual.
#
#   - /etc/passwd
#     - Reminder: don\t change the name of /etc/passwd. Bad things
#     happen.
#
#   - OS, Fedora
#     - As of 12 Nov 2026, all non-built-ins are located in /usr/bin
#     on Fedora 45.
#     - In Bash on Fedoras 44 & 45, \PATH=${PATH}\ removes the hash
#     table as expected even if PATH is set as RO.
#
#   - OS, Solaris
#     - Reportedly, Solaris 10 uses a Bourne sh which is not Posix
#     compliant.
#       https://unix.stackexchange.com/questions/322035/\
#         are-there-still-systems-around-with-a-bin-sh-binary
#     - In Solaris \sh\, \unset\ does\t have \-f\.
#
#

  #> Debug.
  #reset; clear; grep -v -F -e '#>' -e '#' ./candr.xtrace 2>&1 | less -RNS
  #\set -x #>
  #\: #>
  #\: "Dash: $-" #>
  #\: "Pound: $#" #>
  #\: "Ampersand:" "${@:-}" #>
  #\: "\$0: <$0>, <${0#./}> " #>
  #\: "\$1: ${1:-}" #>
  #\: "\$2: ${2:-}" #>
  #\: "\$LINENO: ${LINENO:-}" #>
  #\: "\$SHELL: ${SHELL:-}" #>
  #\exit "${LINENO}" #>
  #>

\:;\: "Security"
#
# Posix \24 suggestion for \\Start off a \secure shell script\ in
# which the script avoids being spoofed by its parent,\\ as found in
# its spec. for \command\.
#
# Value of IFS should include one tabstop.
IFS=' 	
'
\set -f # Disable pathname expansion, per spec. on \env\.
\unalias -a

# A function could exist while a binary of the same name DNE.
if unset -f : awk command getconf grep hash printf sort test 2>/dev/null
then
  : "t:$?:${LINENO:-00}:a0" #>
else
  : "f:$?:${LINENO:-00}:a1" #>
  : "Command \\unset -f\\ returned non-zero"
fi
# Notes, 
#   - In Solaris \sh\, \unset\ does\t have \-f\, so \unset [no
#   arguments]\ is necessary.
#   - \unset\ and \:\ are Special Built-ins, which causes some shells
#   to error on \unset [no arguments]\.
#   - Do not silence Stderr for this second \unset\ command.
if unset awk command getconf grep hash printf sort test
then
  : "t:$?:${LINENO:-00}:b0" #>
else
  : "f:$?:${LINENO:-00}:b1" #>
  : "Command \\unset\\ returned non-zero"
fi

#+ Workaround for bug in Dash version ~0.5.12(-ish)
if test -n "${LINENO:-}"
then
  : "t:$?:${LINENO:-00}"
else
  : "f:$?:${LINENO:-}"
  LINENO=${LINENO:=00}
fi

# PATH could be set as RO.
#  - Some shells exit at an attempted assignment to a RO variable:
#    - In Bash 5.3, attempting in a script to assign a value to a RO
#    variable is a fatal error, but that doesn\t appear to have been
#    specified by Posix in \08.
POSIXLY_CORRECT=Yes
LC_ALL=C
if PATH="$( command -p getconf PATH ):${PATH:-.}"
then
  : "t:$?:${LINENO}:c0" #>
else
  : "f:$?:${LINENO}:c1" #>
  printf '%s: Notice: Assignment to variable failed: %s\n' \
    "$0" "PATH" 1>&2
  printf '%s: Value of variable %s: <%s>\n' \
    "$0" "PATH" "${PATH}" 1>&2
fi
  #>
  #exit "${LINENO}" #>
  #set -x #>


:;: "Settings"
# \set\ and \exit\ are Special Built-ins.
#set -x #>
set -a
set -C
set -e #>
set -u



:;: "Bootstrap Variables"
unset LD_PRELOAD
global__yn__output_verbose_on=No
return_code_for_script=0
special_variable_zero=${0##*/}
usage_msg="
  Usage: The first argument may be an option flag. If both \\-b\\
  and \\-v\\ are present, the last one shall apply.

  ${special_variable_zero} [-b|-h|-v|-V] [FILES] ...
    --brief     -b    Default format: '%s\n' [output]
    --help      -h    Print this message and exit.
    --verbose   -v    Format: '%s: \"%s\" -> %s\n' \$0 [input] [output]
    --version   -V    Print version information and exit.
    --                End of options; allow inputs which begin with
                      hyphens.
"
yn__allow_input_strings_to_begin_with_hyphens=No
yn__print_only__value_of_path=No
# These variables are in use locally.
unset \
  ec0 ec1 ec2 ec3 ec4 ec5 ec6 ec7 \
  lL mM nN oO pP qQ
  #>
  #set -x #>


:   "Define function:      __reset_xtrace__ A" #>
# This function is defined as a no-op in case it is placed higher in
# the script than __xtrace_off__.
#
# Usage: __reset_xtrace__  [No arguments]
# Usage: __reset_xtrace__  "${LINENO}"
#
__reset_xtrace__ () { :
  printf '# __reset_xtrace__ Definition A\n' 1>&2 #>
  : "Leaving __reset_xtrace__ A";: #>
}

:   "Define function:      __xtrace_off__" #>
# Unset xtrace and prepare to restore state.
#
#   Usage:  __xtrace_off__ [No arguments]
#   Usage:  __xtrace_off__ "${LINENO}"
#
__xtrace_off__ ()
{
    echo "Dash: $-" #>

  case $- in
    *x* ) set +x
      : "Define function:  __reset_xtrace__ B" #>
      __reset_xtrace__ ()
      {
        # Note, if __xtrace_off__ had been commented, then this
        # \printf\ command can print in both xtrace and Stdout.
        printf '# __reset_xtrace__ Definition B\n' 1>&2 #>
        set -x
        : "Leaving __reset_xtrace__ B";: #>
      }
      ;;
    * )
      : "Define function:  __reset_xtrace__ C" #>
      __reset_xtrace__ ()
      {
        printf '# __reset_xtrace__ Definition C\n' 1>&2 #>
        :
        : "Leaving __reset_xtrace__ C";: #>
      }
      ;;
  esac
  : "Leaving __xtrace_off__";: #>
}

# Quiet a noisy variable assignment.
__xtrace_off__ "${LINENO}"
stdout_05_getconf_a=$(
  printf '\n'
  getconf -a \
    | awk '$2 != ""' \
    | sort
  )
__reset_xtrace__ "${LINENO}"


:   "Define function:      __check_for_function_definition__" #>
# Calling function relies on the exit code of \grep\. Accepts just
# one argument as input; any further arguments are ignored.
#
# Usage: __check_for_function_definition__ [string]
# Usage: __check_for_function_definition__ \
# Usage:                    "${local__name_of_function}" "${LINENO}"
#
__check_for_function_definition__ ()
{
  ec0=0
  local__command_name=$1
  # Note, caller is expecting pipeline to end with exit code for
  # \grep\.
  command -V "${local__command_name}" \
    | head -n 1 \
    | grep "function" >/dev/null
  ec0=$?
  unset local__command_name
  : "Leaving __check_for_function_definition__";: #>
  return "${ec0}"
}
:   "Define function:      __unset_user_functions__" #>
# Accepts just one argument as input; any further arguments are
# ignored.
#
# Usage: __unset_user_functions__  [string]
# Usage: __unset_user_functions__  "${foo}" "${LINENO}"
#
__unset_user_functions__ ()
{
  local__name_of_function=$1
  :;: "Is the function \\${local__name_of_function}\\ defined?"
  if __check_for_function_definition__ "${local__name_of_function}"
  then
    : "t:$?:${LINENO}" #>
    : "Yes: attempt \\unset\\ of function"
    if unset -- "${local__name_of_function}" #2>/dev/null
    then
      : "t:$?:${LINENO}" #>
    else
      : "f:$?:${LINENO}" #>
    fi
    : "Was the function actually unset?"
    if __check_for_function_definition__ "${local__name_of_function}"
    then
      : "t:$?:${LINENO}" "No, function was not unset" #>
      :;: "Try again. Attempt \\unset -f\\ of function"
      if unset -f -- "${local__name_of_function}" #2>/dev/null
      then
        : "t:$?:${LINENO}" #>
      else
        : "f:$?:${LINENO}" #>
      fi
      : "Again, was the function actually unset?"
      if __check_for_function_definition__ "${local__name_of_function}"
      then
        : "t:$?:${LINENO}" "No, function was not unset" #>
        # Note, one message split across two \printf\ commands.
        {
          printf '%s: Error: \\unset\\ and \\unset -f\\ ' \
            "$0" 1>&2
          printf 'of function failed: %s\n' \
            "${local__name_of_function}"
        } 1>&2
        exit 1
      else : "f:$?:${LINENO}" "Yes, function was unset" #>
      fi
    else : "f:$?:${LINENO}" "Yes, function was unset" #>
    fi
  else : "f:$?:${LINENO}" "No, function was not defined" #>
  fi
  unset local__name_of_function
  : "Leaving __unset_user_functions__";: #>
}
:   "Define function:      __check_for_presence_of_commands__" #>
# The double-hyphen is used as the third positional parameter for
# the usual reason: do signify the end of options. It is required as
# input.
#
# Usage: __check_for_presence_of_commands__ \
# Usage:  [Options for \command\] \
# Usage:            [Message]                   "--"  [Command names]
# Usage: __check_for_presence_of_commands__ \
# Usage:  [-pv|-v]  "Some text"                 "--"  "foo.sh"
# Usage: __check_for_presence_of_commands__ \
# Usage:  -pv       "Command is not in PATH"    "--"  "awk" "cd"
# Usage: __check_for_presence_of_commands__ \
# Usage:  -v        "Built-in is not available" "--"  "break" ":"
#
__check_for_presence_of_commands__ ()
{
  :;: "For this function, a minimum of four inputs are required"
  if test $# -gt 3
  then
    : "t:$?:${LINENO}" #>
    # These variables are named \local__\ but they actually are
    # global.
    local__option_for_command=$1
    local__text_for_print_notice=$2
    :;: "Third input must be a double-hyphen"
    if test "--" = "$3"
    then
      : "t:$?:${LINENO}" #>
    else
      : "f:$?:${LINENO}" #>
      printf 'Error, positional parameters\n'
      exit "${LINENO}"
    fi
    shift 3
  else
    : "f:$?:${LINENO}" #>
    printf 'Error, positional parameters\n'
    exit "${LINENO}"
  fi
  :;: "Loop on the remainder of positional parameters"
  for lL
  do
      :;: "lL: \\${lL}\\";: #>

    __unset_user_functions__ "${lL}"

    if command "${local__option_for_command}" -- "${lL}" >/dev/null
    then
      : "t:$?:${LINENO}" #>
    else
      : "f:${ec1:=$?}:${LINENO}" #>
      return_code_for_script=${ec1:=$?}
      yn__print_only__value_of_path=Yes
      printf '%s: %s: %s\n' \
        "$0" "${local__text_for_print_notice}" "${lL}" 1>&2
      # Bug? should the function return at this point? Answer: No. 
    fi
  done
  # Note, these variables aren\t declared as local, so they must
  # be unset.
  unset \
    lL \
    local__option_for_command \
    local__text_for_print_notice
  : "Leaving __check_for_presence_of_commands__";: #>
  return "${return_code_for_script}"
}



### START OF COMMANDS SECTION


:;: "Commands"
# Utilities
# Note, this list is intended to include all relevant utilities,
# except for \hash\ and \strings\.
command_group__posix_utilities="awk \
  cd \
  command \
  dirname \
  env \
  file \
  find \
  getconf \
  grep \
  id \
  logname \
  pathchk \
  printf \
  pwd \
  sed \
  sh \
  sort \
  test \
  tr \
  true \
  unalias"
# Builtins
command_group__posix_builtins="break \
  : \
  continue \
  . \
  eval \
  exec \
  exit \
  export \
  readonly \
  return \
  set \
  shift \
  times \
  trap \
  unset"

if  {
      eval unset    -f  "${command_group__posix_utilities}"
      eval unset    -f  "${command_group__posix_builtins}"
      eval unset        "${command_group__posix_utilities}"
      # Note, attempting to \unset [no arguments]\ Special Built-ins
      # is an error in numerous shells.
      eval command -pv  "${command_group__posix_utilities}"
      eval command  -v  "${command_group__posix_builtins}"
    } >/dev/null
then
  : "t:$?:${LINENO}"
else
  : "f:$?:${LINENO}"

  #:;: "Remove the hash table"
    #>
    #> Script Testing:
    #readonly PATH #>
    #set +e #>
    #enable -n hash #>
  # shellcheck disable=SC2269
  unset -f hash
  unset    hash
  if command -v hash >/dev/null 2>&1
  then
    : "t:$?:${LINENO}:d0" #>
    stdout_00_hash=$( hash )
    if test -n "${stdout_00_hash}"
    then
      : "t:$?:${LINENO}:e0" #>
      #+ Workaround for errexit; informative in xtrace.
      if hash -r
      then
        : "t:$?:${LINENO}:f0" #>
      else
        : "f:$?:${LINENO}:f1" #>
      fi
      stdout_01_hash=$( hash )
      if test -n "${stdout_01_hash}"
      then
        : "t:$?:${LINENO}:g0" #>
      else
        : "f:$?:${LINENO}:g1" #>
        printf '%s: %s: %s\n' \
          "$0" "Command failed." "\\hash -r\\" 1>&2
        # shellcheck disable=SC2269
        PATH=${PATH}
      fi
    else : "f:$?:${LINENO}:e1" #>
    fi
  else
    : "f:$?:${LINENO}:d1" #>
    # shellcheck disable=SC2269
    PATH=${PATH}
  fi
  # If xtrace is on, turn it off.
  #__xtrace_off__ "${LINENO}"
    #>
    #> Script Testing:
    #enable -n break #>
    #codeblocks #>
    #cd(){ echo foo;} #>

  # Utilities
  __check_for_presence_of_commands__ "-pv" "Command is not in PATH" -- \
    "${command_group__posix_utilities}"

  # Built-ins: Special and Regular
  __check_for_presence_of_commands__ "-v" "Built-in not available" -- \
    "${command_group__posix_builtins}"

  # If xtrace was on, restore it.
  __reset_xtrace__ "${LINENO}"

  :;: "Print the value of PATH if necessary."
  if test "Yes" = "${yn__print_only__value_of_path}"
  then
    : "t:$?:${LINENO}" #>
    printf '%s: Notice: Value of PATH: <%s>\n' \
      "$0" "${PATH}" 1>&2
  else : "f:$?${LINENO}" #>
  fi
fi
unset command_group__posix_utilities command_group__posix_builtins
  #
  #echo exit "${LINENO}" #>
  #exit "${LINENO}" #>
  #
### END OF COMMANDS SECTION



# If any of the commands were missing, then exit.

:   "Define function:      __exit_per_return_code_for_script__" #>
# If the value of variable \return_code_for_script\ is non-zero,
# then exit.
#
# Usage: __exit_per_return_code_for_script__ [no arguments]
#
__exit_per_return_code_for_script__ ()
{
    #set -x #>
  : "Test \\return_code_for_script\\"
  if test 0 -eq "${return_code_for_script}"
  then
    : "t:$?:${LINENO}" #>
  else
    : "f:$?:${LINENO}" #>
    exit "${return_code_for_script}"
  fi
  : "Leaving __exit_per_return_code_for_script__";: #>
}

__exit_per_return_code_for_script__
  #>
  #set -x #>
  #exit "${LINENO}" #>
  #set +x #>


:   "Define function:      __print_only__message_stderr__" #>
#
#     Bug? The message formatting is standardized, but it\s slower.
#
# The first parameter can be the content of \$0 or some other
# string. The fourth parameter prints within angle brackets. Later
# inputs can be ommitted.
#
# Usage: __print_only__message_stderr__ \
# Usage:  [String]                    [String]        [ String] \
# Usage:      [Data]
# Usage: __print_only__message_stderr__ \
# Usage:  "${special_variable_zero}"  "Error"           "$1" \
# Usage:      "${2:-}"
# Usage: __print_only__message_stderr__ \
# Usage:  "$0"                        "Input required"  [Omitted] \
# Usage:      [Ommitted]
# Usage: __print_only__message_stderr__ \
# Usage:  "$0"                        ""                "" \
# Usage:      "$(echo foo)"
#
__print_only__message_stderr__ ()
{
  # Formatting
  #   Just execute as many if..fi\s as there are assigned positional
  # parameters.
  __xtrace_off__ "${LINENO}"
  unset \
    local__one \
    local__two \
    local__three \
    local__four

  while true
  do
    # Start with \$4 so that \$1, \$2 or \$3 can be empty.
    if test -n "${4:-}"
    then
      : "t:$?:${LINENO}" #>
      local__four=$( printf ': %b%s%b' '\047' "$4" '\047' )
    else : "f:$?:${LINENO}" #>
      #> Do not break the loop yet.
    fi

    if test -n "${1:-}"
    then
      : "t:$?:${LINENO}" #>
      local__one=${1}
    else
      : "f:$?:${LINENO}" #>
      break
    fi

    if test -n "${2:-}"
    then
      : "t:$?:${LINENO}" #>
      local__two=": $2"
    else
      : "f:$?:${LINENO}" #>
      break
    fi

    if test -n "${3:-}"
    then
      : "t:$?:${LINENO}" #>
      local__three=": $3"
    else
      : "f:$?:${LINENO}" #>
      break
    fi

    break
  done

  # Print
  printf '%s%s%s%s\n' 1>&2 \
    "${local__one:-}" \
    "${local__two:-}" \
    "${local__three:-}" \
    "${local__four:-}"

  __reset_xtrace__ "${LINENO}"
  : "Leaving __print_only__message_stderr__";: #>
}

:   "Define function:      __print_only__error_stderr__" #>
# Usage: __print_only__error_stderr__   [Description]         [Data]
# Usage: __print_only__error_stderr__   "Zero length input" \
# Usage:                             (Later inputs can be omitted)
#
__print_only__error_stderr__  ()
{
  __print_only__message_stderr__ \
    "${special_variable_zero}" "Error"   "$1" "${2:-}"
  : "Leaving __print_only__error_stderr__";: #>
}

:   "Define function:      __print_only__notice_stderr__" #>
# Usage: __print_only__notice_stderr__  [Description]   [Data]
# Usage: __print_only__notice_stderr__  "Value of PATH" "${PATH}"
#
__print_only__notice_stderr__  ()
{
  __print_only__message_stderr__ \
    "${special_variable_zero}" "Notice"  "$1" "${2:-}"
  : "Leaving __print_only__notice_stderr__";: #>
}


:;: "Input validation: \\tr\\, \\strings\\ and \\pathchk\\"
  #> Script Testing:
  #reset;clear #>
  #./candr.xtrace "$(dd if=/dev/urandom bs=32b count=1 2>/dev/null)" #>
  #reset; clear; ./candr.xtrace -v "" #>
  #reset; clear; ./candr.xtrace -v -foo #>
  #reset; clear; ./candr.xtrace -v foooooooooooooooooooooooooooo \
  #ooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooo \
  #ooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooo \
  #ooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooo \
  #ooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooo \
  #ooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooo #>
  #reset; clear; ./candr.xtrace -v /-foo #>

for mM
do
    :;: "Top of loop";: #>
    #>
  #__xtrace_off__ "${LINENO}"

  # Remove NULs and nonprintable bytes.
  #
  # If \strings\ is not available, then use \tr\.
  unset -f strings
  unset    strings
  
  if command -pv strings
  then
    : "t:$?:${LINENO}" #>
    stdout_02_strings_n1=$(
      printf '%s' "${mM}" \
        | strings -n 1
      )
    output_of_remove_nonprintable=${stdout_02_strings_n1:=}
  else
    : "f:$?:${LINENO}" #>
    stdout_03_tr_d=$(
      printf '%s' "${mM}" \
        | LC_ALL=C tr -c -d '[:print:]'
      )
    output_of_remove_nonprintable=${stdout_03_tr_d:=}
  fi

  if test "X${mM}" = "X${output_of_remove_nonprintable}"
  then
    : "t:$?:${LINENO}" #>
  else
    : "f:${ec2:=$?}:${LINENO}" #>
    return_code_for_script=${ec2:=$?}

    __print_only__error_stderr__ \
        "Input contains one or more non-printable strings"
    break
  fi

  __reset_xtrace__ "${LINENO}"

  # Tests on filename length.
  #
  # Zero length input is disallowed.
  if test -n "${mM}"
  then
    : "t:$?:${LINENO}" #>
  else
    : "f:${ec3:=$?}:${LINENO}" #>
    return_code_for_script=${ec3:=$?}

    __print_only__error_stderr__ "Zero length input"
    break
  fi
    #>
    #set -x #>

  # Input exceeding PATH_MAX and NAME_MAX is disallowed.
  if pathchk -- "${mM}" 1>&2
  then
    : "t:$?:${LINENO}" #>
  else
    : "f:${ec4:=$?}:${LINENO}" #>
    return_code_for_script=${ec4:=$?}
    __print_only__error_stderr__ "\\pathchk [no arguments]\\" "${mM}"

    # Print the values of the relevant variables.
    __print_only__notice_stderr__ "Values of relevant system parameters"

    # Bug, use content of variable re \getconf -a\.

    getconf -a | grep -E -e ^"PATH_MAX" -e ^"NAME_MAX"
    break
  fi
done
:;: "End of loop";: #>

# If any input validation problems occurred, then exit.
__exit_per_return_code_for_script__
  #>
  #set -x #>
  #echo exit "${LINENO}" #>
  #exit "${LINENO}" #>


# ToDo:
#   Move 2nd Input Validation (IV) section up to here, ie, \Filenames
#   beginning with a hyphen are disallowed.\
#     - A - check for presence of \--\ input
#       - 1 - Enforce the { [command] [options] [end of options]
#       [arguments] } rule.
#     - B - run 2nd \pathchk\ test, ie, move the \cut\ / \pathchk\
#     block from Parse Input up to this 2nd IV block.



:;: "Parse input"
  #>                      Buggy!  A few \break\s s\b \continue\s.
  #> Script Testing:
  #set -x #>
  : exit "${LINENO}" #>
  #set -- #>
  #set -- a b c #>
  #set -- a b c; shift 4 #> Error: "shift count out of range"
  #set -- a b c; shift 3 #>
  #set -- -ve #>
  #set -- -br #>
  #set -- --verbos #>
  #set -- --brie #>

:   "Define function:      __input_required__" #>
# Usage:    __input_required__ "$@"
#
__input_required__ ()
{
  if test 0 -lt "$#"
  then
    : "t:$?:${LINENO}" #>
  else
    : "f:$?:${LINENO}" #>
    __print_only__message_stderr__ "${special_variable_zero}" "Input required"
    printf '%s\n' "${usage_msg:?}"
    exit 1
  fi
  : "Leaving __input_required__";: #>
}

__input_required__ "$@"

: "\\case\\ on positional paramters of the script"
for nN
do

  :   "Define function:    __print_only__error_invalid_argument__" #>
  # Usage:    __print_only__error_invalid_argument__ \
  # Usage:              [option in question] [optional line number]
  # Usage:    __print_only__error_invalid_argument__ \
  # Usage:              "${foo}"              "${LINENO}"
  #
  __print_only__error_invalid_argument__ ()
  {
    printf '\n'
    __print_only__error_stderr__ "Invalid argument per" "$1"
    __print_only__message_stderr__ "$(
        printf 'Try %b%s%b for more information.\n' \
          '\047' "${special_variable_zero} -h" '\047'
        )"
    printf '\n'
    : "Leaving __print_only__error_invalid_argument__";: #>
  }

  :;: "Test \\return_code_for_script\\" #>
  # In case the script\s structure is changed.
  if test 0 -eq "${return_code_for_script}"
  then
    : "t:$?:${LINENO}" #>
    case "${nN}" in
      # Branch for double hyphen, for any long option, and for short
      # options \-V\ \-b\ \-h\ \-v\ and \-?\.
      --* | -[Vbhv\?]* )
        : "\\case\\ branch: double hyphen and option strings" #>
        :;: "Test \\yn__allow_input_strings_to_begin_with_hyphens\\" #>
        if test "Yes" = \
          "${yn__allow_input_strings_to_begin_with_hyphens}"
        then
          : "t:$?:${LINENO}" #>
          : "Filenames beginning with hyphens are allowed" #>
          break
        else
          : "f:$?:${LINENO}" #>
          : "Filenames beginning with hyphens are not allowed" #>
          if test -e "${nN}"
          then
            : "t:$?:${LINENO}" "Filename exists" #>
            # Print an error because input with a leading hyphen has
            # been entered while such input was unexpected.
            __print_only__error_invalid_argument__ "${nN}"
            return_code_for_script=1
          else
            : "f:$?:${LINENO}" "Filename DNE" #>
            case "${nN}" in
              --brief | --b* | -b )
                : "\\case\\ branch: --brief" #>
                global__yn__output_verbose_on=No
                shift
                continue
                ;;
              --help | --h* | -h | -\? )
                : "\\case\\ branch: --help" #>
                printf '%s\n' "${usage_msg:?}" 1>&2
                return_code_for_script=1
                break
                ;;
              --verbose | --verb* | -v )
                : "\\case\\ branch: --verbose" #>
                global__yn__output_verbose_on=Yes
                shift
                continue
                ;;
              --version | --vers* | -V )
                : "\\case\\ branch: --version" #>
                __print_only__message_stderr__ \
                  "${special_variable_zero}" "Version" "${script_version}"
                return_code_for_script=1
                break
                ;;
              -- )
                : "\\case\\ branch: end-of-options string" #>
                yn__allow_input_strings_to_begin_with_hyphens=Yes
                shift
                break
                ;;
              * )
                __print_only__error_stderr__ \
                    "Unreachable code" "Line:${LINENO}"
                exit 2
                ;;
            esac
          fi
        fi
        ;;
      *-* )
        : "\\case\\ branch: single hyphen" #>
        # Test cases: \-filename\, \~/-filename\
        :;: "Test \\yn__allow_input_strings_to_begin_with_hyphens\\" #>
        if test "Yes" = "${yn__allow_input_strings_to_begin_with_hyphens}"
        then
          : "t:$?:${LINENO}" #>
          break
        else
          : "f:$?:${LINENO}" #>

          # Filenames beginning with a hyphen are disallowed
          #
          # Note, \cut -c\ and \pathchk -P\ are complimentary in this
	  # case because \cut\ doesn\t catch \/-foo\ while \pathchk
	  # -P\ does. Still, you don\t want for both of them to throw
	  # redundant errors.
          while true
          do
            # Part 1\2.
            stdout_04_cut=$(
              printf '%s' "${nN}" \
                | cut -c 1
              )
            if test "-" != "${stdout_04_cut}"
            then
              : "t:$?:${LINENO}" #>
            else
              : "f:${ec5:=$?}:${LINENO}" #>
              return_code_for_script=${ec5:=$?}
              __print_only__error_invalid_argument__ "cut -c 1"
              return_code_for_script=1
              break 1
            fi

            # Part 2\2.
            if pathchk -P -- "${nN}" 1>&2
            then
              : "t:$?:${LINENO}" #>
              break 1
            else
              : "f:${ec6:=$?}:${LINENO}" #>
              return_code_for_script=${ec6:=$?}
              __print_only__error_invalid_argument__ "pathchk -P"
              return_code_for_script=1
	      break 1
            fi
          done
        fi
        ;;
      * )
        : "\\case\\ branch: asterisk: \\\${nN}\\: ${nN}" #>
        true
        ;;
    esac
  else
    : "f:$?:${LINENO}" "\\return_code_for_script\\ is non-zero"
    break
  fi
done
:;: "End of loop" #>
  #>
  #exit "${LINENO}" #>

__exit_per_return_code_for_script__
__input_required__ "$@"
  #>
  #: "global__yn__output_verbose_on: ${global__yn__output_verbose_on}" #>
  #set -x #>
  #exit "${LINENO}" #>
  #set +x #>


  # Bug, this list of environment variables is incomplete.


:;: "Section on \\getconf\\" #>
#
# DEBUG BLOCK -- To be run only if xtrace is enabled.
#
#
# Lists of environment variables.
#
# [/] for GNU Coreutils, v.9.11 (c.2026)
#             _POSIX2_VERSION
#             BLOCK_SIZE
#             BLOCKSIZE
#             COLUMNS
#             COMMAND_BLOCK_SIZE
#             DF_BLOCK_SIZE
#             DISPLAY
#             EDITOR
#             FILE
#             GLIBC_TUNABLES
#             LANG
#             LC_ALL
#             LC_COLLATE
#             LC_CTYPE
#             LC_NUMERIC
#             LC_TIME
#             LCASE # ?
#             LINEMODE # ?
#             LINES
#             LOGIN
#             LOGNAME
#             LS_COLORS
#             O_NONDELAY
#             OLDUSER
#             OMP_NUM_THREADS
#             OMP_THREAD_LIMIT
#             OPENSSL_ia32cap
#             OPENSSL_armcap
#             PATH
#             POSIXLY_CORRECT
#             PWD
#             PYTHONPATH
#             QUOTING_STYLE
#             SHELL
#             SIMPLE_BACKUP_SUFFIX
#             SUFFIX # ?
#             TABSIZE
#             TERM
#             TIME_STYLE
#             TMPDIR
#             TEMPDIR # An abbreviation which could be mixed up with
#                     # the intended environment variable name.
#             TZ
#             USER
#             VERSION_CONTROL
#             --
# [x] for Posix \08, Pathname Resolution
#             _POSIX_NO_TRUNC
#             NAME_MAX
#             PATH_MAX
#             SYMLOOP_MAX
#             --
# [ ] for Posix \08 -- Command Execution Env.
#             CHILD_MAX
# [x] for Posix \08 -- Common env. vars.
#             ARFLAGS
#             ARG_MAX
#             CC
#             CDPATH
#             CFLAGS
#             CHARSET
#             COLUMNS
#             DATEMSK
#             DEAD
#             EDITOR
#             ENV
#             EXINIT
#             FC
#             FCEDIT
#             GET
#             GFLAGS
#             HISTFILE
#             HISTORY
#             HISTSIZE
#             HOME
#             IFS
#             LANG
#             LC_ALL
#             LC_COLLATE
#             LC_CTYPE
#             LC_MESSAGES
#             LC_MONETARY
#             LC_NUMERIC
#             LC_TIME
#             LDFLAGS
#             LEX
#             LFLAGS
#             LINENO
#             LINES
#             LISTER
#             LOGNAME
#             LPDEST
#             MAIL
#             MAILCHECK
#             MAILER
#             MAILPATH
#             MAILRC
#             MAKEFLAGS
#             MAKESHELL
#             MANPATH
#             MBOX
#             MORE
#             MSGVERB
#             NLSPATH
#             NPROC
#             OLDPWD
#             OPTARG
#             OPTERR
#             OPTIND
#             PAGER
#             PATH
#             PPID
#             PRINTER
#             PROCLANG
#             PROJECTDIR
#             PS1
#             PS2
#             PS3
#             PS4
#             PWD
#             RANDOM
#             SECONDS
#             SHELL
#             TERM
#             TERMCAP
#             TERMINFO
#             TMPDIR
#             TZ
#             TZNAME_MAX
#             USER
#             VISUAL
#             YACC
#             YFLAGS
#             --
# [x] for Posix \08 Utility \awk\
#             LINE_MAX
#             {Internationalization Variables}
#             PATH
#             --
# [/] for GNU \gawk\
#             AWK_HASH
#             AWKBUFSIZE
#             AWKLIBPATH
#             AWKPATH
#             AWKREADFUNC
#             GAWK_GNU_MATCHERS
#             GAWK_LOCALE_DIR
#             GAWK_MSEC_SLEEP
#             GAWK_MSG_SRC
#             GAWK_NO_DFA
#             GAWK_PERSIST_FILE
#             GAWK_READ_TIMEOUT
#             GAWK_SOCK_RETRIES
#             GAWK_STACKSIZE
#             HOME
#             INT_CHAIN_MAX
#             LANG
#             LANGUAGE
#             LC_ALL
#             LC_MESSAGES
#             Path
#             PATH
#             PMA_VERBOSITY
#             POSIXLY_CORRECT
#             REALLY_USE_PERSIST_MALLOC
#             STR_CHAIN_MAX
#             TEXTDOMAIN
#             TIDYMEM
#             TZ
#             --
# [x] for Posix \08 Utility \cd\ (effects Command Execution Env)
#             CDPATH
#             HOME
#             LANG
#             LC_ALL
#             LC_CTYPE
#             LC_MESSAGES
#             NLSPATH
#             OLDPWD
#             PATH_MAX
#             PWD
#             --
# [x] for Posix \08 Utility \basename\
#             {Internationalization Variables}
#             --
# [x] for GNU \bash\
#             "Bash Variables" in Index of GNU Manual
#                 _
#                 BASH
#                 BASH_ALIASES
#                 BASH_ARGC
#                 BASH_ARGV
#                 BASH_ARGV0
#                 BASH_CMDS
#                 BASH_COMMAND
#                 BASH_COMPAT
#                 BASH_ENV
#                 BASH_EXECUTION_STRING
#                 BASH_LINENO
#                 BASH_LOADABLES_PATH
#                 BASH_MONOSECONDS
#                 BASH_REMATCH
#                 BASH_SOURCE
#                 BASH_SUBSHELL
#                 BASH_TRAPSIG
#                 BASH_VERSINFO
#                 BASH_VERSION
#                 BASH_XTRACEFD
#                 BASHOPTS
#                 BASHPID
#                 CHILD_MAX
#                 COLUMNS
#                 COMP_CWORD
#                 COMP_KEY
#                 COMP_LINE
#                 COMP_POINT
#                 COMP_TYPE
#                 COMP_WORDBREAKS
#                 COMP_WORDS
#                 COMPREPLY
#                 COPROC
#                 DIRSTACK
#                 EMACS
#                 ENV
#                 EPOCHREALTIME
#                 EPOCHSECONDS
#                 EUID
#                 EXECIGNORE
#                 FCEDIT
#                 FIGNORE
#                 FUNCNAME
#                 FUNCNEST
#                 GLOBIGNORE
#                 GLOBSORT
#                 GROUPS
#                 histchars
#                 HISTCMD
#                 HISTCONTROL
#                 HISTFILE
#                 HISTFILESIZE
#                 HISTIGNORE
#                 HISTSIZE
#                 HISTTIMEFORMAT
#                 HOSTFILE
#                 HOSTNAME
#                 HOSTTYPE
#                 IGNOREEOF
#                 INPUTRC
#                 INSIDE_EMACS
#                 LANG
#                 LC_ALL
#                 LC_COLLATE
#                 LC_CTYPE
#                 LC_MESSAGES
#                 LC_NUMERIC
#                 LC_TIME
#                 LINENO
#                 LINES
#                 MACHTYPE
#                 MAILCHECK
#                 MAPFILE
#                     NAME_PID # NA @index, S\s 3.2.6
#                 OLDPWD
#                 OPTERR
#                 OSTYPE
#                 PIPESTATUS
#                 POSIXLY_CORRECT
#                 PPID
#                 PROMPT_COMMAND
#                 PROMPT_DIRTRIM
#                 PS0
#                 PS3
#                 PS4
#                 PWD
#                 RANDOM
#                 READLINE_ARGUMENT
#                 READLINE_LINE
#                 READLINE_MARK
#                 READLINE_POINT
#                 REPLY
#                 SECONDS
#                 SHELL
#                 SHELLOPTS
#                 SHLVL
#                 SRANDOM
#                 TIMEFORMAT
#                 TMOUT
#                 TMPDIR
#                 UID
#             "Bourne Shell Variables" in Index of GNU Manual
#                 CPATH
#                 HOME
#                 IFS
#                 MAIL
#                 MAILPATH
#                 OPTARG
#                 OPTIND
#                 PATH
#                 PS1
#                 PS2
#             Other Environment Variables (EV\s) in GNU Manual
#                 LANG
#                 LC_MESSAGES
#                 TEXTDOMAIN
#                 TEXTDOMAINDIR
#                 TIMEFORMAT
#             Add\l EV\s from output of \env\ on Fedora 45
#                 COLORFGBG
#                 COLORTERM
#                 DBUS_SESSION_BUS_ADDRESS
#                 DEBUGINFOD_IMA_CERT_PATH
#                 DEBUGINFOD_URLS
#                 DESKTOP_SESSION
#                 DISPLAY
#                 EDITOR
#                 FLATPAK_TTY_PROGRESS
#                 GDMSESSION
#                 GDM_LANG
#                 GIO_LAUNCHED_DESKTOP_FILE
#                 GIO_LAUNCHED_DESKTOP_FILE_PID
#                 GJS_DEBUG_OUTPUT
#                 GJS_DEBUG_TOPICS
#                 GNOME_SETUP_DISPLAY
#                 GPG_TTY
#                 INVOCATION_ID
#                 JOURNAL_STREAM
#                 KONSOLE_DBUS_ACTIVATION_COOKIE
#                 KONSOLE_DBUS_SERVICE
#                 KONSOLE_DBUS_SESSION
#                 KONSOLE_DBUS_WINDOW
#                 KONSOLE_VERSION
#                 LANGUAGE
#                 LESSOPEN
#                 LOGNAME
#                 LS_COLORS
#                 MANAGERPID
#                 MANAGERPIDFDID
#                 MEMORY_PRESSURE_WATCH
#                 MEMORY_PRESSURE_WRITE
#                 MOZ_GMP_PATH
#                 PROFILEHOME
#                 QT_IM_MODULE
#                 QT_IM_MODULES
#                 SHELL_SESSION_ID
#                 SSH_ASKPASS
#                 SSH_AUTH_SOCK
#                 SYSTEMD_EXEC_PID
#                 TERM
#                 USER
#                 USERNAME
#                 WAYLAND_DISPLAY
#                 WINDOWID
#                 XAUTHORITY
#                 XDG_CURRENT_DESKTOP
#                 XDG_DATA_DIRS
#                 XDG_MENU_PREFIX
#                 XDG_RUNTIME_DIR
#                 XDG_SESSION_CLASS
#                 XDG_SESSION_DESKTOP
#                 XDG_SESSION_EXTRA_DEVICE_ACCESS
#                 XDG_SESSION_TYPE
#                 XMODIFIERS
#             Add\l EV\s from output of \env\ on Fedora 45
#                 AWKLIBPATH
#                 AWKPATH
#                 colors # =/home/liveuser/.dircolors
#                 SHELLNAME
#                 USER_LS_COLORS
#             --
# [x] for Posix \08 Utility \command\
#             ENV
#             HOME
#             IFS
#             PATH
#             {Internationalization Variables}
#             --
# [x] for Debian Ash Shell, \dash\
#             `man 1 dash`
#                 CDPATH
#                 EDITOR
#                 ENV
#                 FCEDIT
#                 HISTSIZE
#                 HOME
#                 IFS
#                 MAIL
#                 MAILCHECK
#                 MAILPATH
#                 PATH
#                 PID
#                 PPID
#                 PS1
#                 PS2
#                 PS4
#                 PWD
#                 OLDPWD
#                 OPTARG
#                 OPTIND
#                 TERM
#
# [x] for Posix \08 Utility \dirname\
#             {Internationalization Variables}
#             --
# [x] for Posix \08 Utility \echo\
#             {Internationalization Variables}
#             --
# [x] for Posix \08 Utility \env\
#             IFS
#             PATH
#             {Internationalization Variables}
#             V7_ENV
#             --
# [x] for Posix \08 Utility \exec\ (effects Command Execution Env)
#             --
# [x] for Posix \08 Utility \export\ (effects Command Execution Env)
#             --
# [ ] for Posix \08 Utility \file\
# [ ] for Posix \08 Utility \find\
# [ ] for Posix \08 Utility \getconf\
# [ ] for Posix \08 Utility \grep\
# [ ] for Posix \08 Utility \id\
# [ ] for Posix \08 Utility \logname\
# [ ] for MirBSD Ksh, \mksh\
#             KSHEGID
#             KSHGID
#             KSHUID
#             KSH_VERSION
#             PATHSEP
#             PGRP
#             TMOUT
# [ ] for Posix \08 Utility \pathchk [no args]\
#             NAME_MAX
#             PATH_MAX
# [ ] for Posix \08 Utility \printf\
# [ ] for Posix \08 Utility \pwd\
#             PATH_MAX
#             PWD
# [ ] for Posix \08 Utility \sed\
# [x] for Posix \08 Utility \set\ (effects Command Execution Env)
#             --
# [ ] for Posix \08 Utility \sh\
#             PATH
# [ ] for Posix \08 Utility \strings\
# [ ] for Posix \08 Utility \test\
# [x] for Posix \08 Utility \trap\ (effects Command Execution Env)
#             --
# [ ] for Posix \08 Utility \true\
# [ ] for Posix \08 Utility \umask\ (effects Command Execution Env)
#             LANG
#             LC_ALL
#             LC_CTYPE
#             LC_MESSAGES
#             NLSPATH
# [ ] for Posix \08 Utility \unalias
# [ ] for Posix \08 Special Parameter \break\
# [ ] for Posix \08 Special Parameter \:\
# [ ] for Posix \08 Special Parameter \continue\
# [ ] for Posix \08 Special Parameter \eval\
# [ ] for Posix \08 Special Parameter \exit\
# [ ] for Posix \08 Special Parameter \readonly\
# [ ] for Posix \08 Special Parameter \return\
# [ ] for Posix \08 Special Parameter \set\
# [ ] for Posix \08 Special Parameter \shift\
# [ ] for Posix \08 Special Parameter \unset\
# [ ] for paranoia ;-P
#             LD_PRELOAD
# [ ] for ?
#             LOGNAME
# [ ] for Posix \08 C function \chdir()\
#             SYMLOOP_MAX
#
if printf '%s' "$-" \
  | grep -e "x" >/dev/null
then
  : "t:$?:${LINENO}" "Parameter values per \\getconf\\"
  __xtrace_off__ "${LINENO}"

  for oO in \
    _POSIX_NO_TRUNC \
    CDPATH \
    HOME \
    LC_ALL \
    LD_PRELOAD \
    NAME_MAX \
    PATH_MAX \
    OLDPWD \
    PATH \
    PWD \
    SYMLOOP_MAX
  do
      #echo "oO: ${oO}"
    #+ Note, this particular \if..fi\ is a workaround for errexit
    #+ and xtrace visibility.
    if printf '%s\n' "${stdout_05_getconf_a}" | grep -E -e "^${oO} "
    then : "t:$?:${LINENO}"
    else : "f:$?:${LINENO}"
    fi
  done
  __reset_xtrace__ "${LINENO}"
#else : #> xtrace is off, so this line doesn\t print.
fi

  #set -x
  #: exit "${LINENO}"


:;: "Unset Environment Variables"
  #>
  #> Script Testing:
  #POSIXLY_CORRECT=Yes #>
  #LD_PRELOAD=foo #>
  #pP=LD_PRELOAD #>
  #set | grep -E "^${pP}=.+"; echo $? #>
  #unset LD_PRELOAD; echo $? #>
  #set | grep -E "^${pP}=.+"; echo $? #>
  #LD_PRELOAD=x #>
  #>

:   "Define function:      __check_for_variable_assignment__" #>
# Caller relies on exit code of \return\, ie, value of \ec7\.
#
# Usage: __check_for_variable_assignment__ [Unexpanded variable name]
# Usage: __check_for_variable_assignment__ HOME
#
__check_for_variable_assignment__ ()
{
  #+ This particular if..fi handles errexit and prints info in
  #+ xtrace.
  unset ec7
  if set | grep -E -e "^${1}=.+" 2>/dev/null 1>&2
  then
    : "t:${ec7:=$?}:${LINENO}" #>
  else
    : "f:${ec7:=$?}:${LINENO}" #>
  fi
  : "Leaving __check_for_variable_assignment__";: #>
  return "${ec7}"
}

for pP in \
  CDPATH \
  OLDPWD
do
    #: "pP: ${pP}" #>
    #>
  # It would seem obvious to use \test -n\ and a loop, but doing
  # so would be problematic under Posix \08 due to there being
  # multiple layers of expansion. Using a function allows the
  # regular expression to be defined in just one place.
  if __check_for_variable_assignment__ "${pP}"
  then
    : "t:$?:${LINENO}" "${pP} is defined" #>
    # shellcheck disable=SC2016
    cmd_str_03='unset -- "${pP}"'

    if eval "${cmd_str_03}"
    then
      : "t:$?:${LINENO}" "\\${cmd_str_03}\\ returned zero" #>
      if __check_for_variable_assignment__ "${pP}"
      then
        : "t:$?:${LINENO}" #>
        __print_only__error_stderr__ "${pP} is defined"
        exit 1
      else : "f:$?:${LINENO}" "${pP} is undefined / zero length";: #>
      fi
    else
      : "f:$?:${LINENO}" #>
      __print_only__notice_stderr__ \
        "Command \\unset\\ failed" "\\${cmd_str_03}\\"
    fi
  else : "f:$?:${LINENO}" "${pP} is undefined or of zero length";: #>
  fi
done
  #>
  #set -x #>
  : exit "${LINENO}" #>
  #>
  #> Script Testing
  #unset PWD #>
  #unset HOME #>
  #unset USER #>
  #>
  #HOME=/ #>
  #HOME=~/nonexistent.d #>
  #HOME=~/nonexistent.sym #>
  #HOME=~/existent.d #>
  #HOME=~/existent.sym #>
  #HOME="" #>
  #HOME=$'\0' #>
  #HOME='.+' #>
  #HOME=. #>
  #HOME=.. #>
  #unset HOME
  #HOME=~ #>
  #HOME=~root #>
  #readonly HOME #>


:;: "Make sure HOME is defined, for \\cd\\"
#
#  Notes,
#    - Assigning PWD depends on HOME having a valid value.
#      ^^^ Is this statement accurate??
#      - \PWD\: \\An absolute pathname of the current working
#      directory. If an application sets or unsets the value of PWD,
#      the behavior of \pwd\ is unspecified.\\ - spec. on \pwd\.
#    - From Posix \08:
#      - Shell Command Language 2.6.1: \\If HOME is unset, the results
#      are unspecified.\\
#    - The \id\ utility has no knowledge of \sudo\ or means of
#    differentiating regular vs. elevated permissions.
#    - If the name of /etc/passwd is changed, \id\ throws an error.
  #>
  #set -x #>

:   "Define function:      __print_only__warning_stderr__" #>
# Usage: __print_only__warning_stderr__  [Description]     [Data]
# Usage: __print_only__warning_stderr__  "Command failed"  "hash -r"
#
__print_only__warning_stderr__ ()
{
  __print_only__message_stderr__ \
    "${special_variable_zero}" "Warning" "$1" "${2:-}"
  : "Leaving __print_only__warning_stderr__";: #>
}

if      test -n "${HOME}" \
  &&    test -e "${HOME}" \
  &&    test -d "${HOME}" \
  &&  ! test -L "${HOME}" \
  &&    test -r "${HOME}" \
  &&    test -w "${HOME}" \
  &&    test -x "${HOME}"
then
  : "t:$?:${LINENO}"
else
  : "f:$?:${LINENO}"

  # Is the existing variable HOME set as RO?
  stdout_06_readonly_awk=$(
    readonly -p \
      | awk \
        '{
          split($0, arr)
          for (a in arr) {
            if(arr[a] ~ /^HOME=/) {
              printf("%s\n", arr[a])
            }
          }
        }'
      )
  if test -n "${stdout_06_readonly_awk:-}"
  then
    : "t:$?:${LINENO}" #>
  else
    : "f:0:${LINENO}" #>
    global__assign_variable=No
    home_original=${HOME}

    # Bug, is \global__assign_variable\ extraneous?

:   "Define function:      __make_sure_variable_is_defined_properly__" #>
# Test possible values of [variable].
#
# Usage: __make_sure_variable_is_defined_properly__ \
# Usage:   [Unexpanded variable name] [affirmative|negative|Y]
#
#>  If any of the tests fail, then \global__assign_variable\ should have
#>  a value of \Y__*\. If all of the tests succeed then
#>  \global__assign_variable\ should have a value of either
#>  \affirmative__*\ or \negative__*\.
#>
#>  \Y\ and \affirmative\ indicate that the value of the
#>  unexpanded variable name at $1 should be changed; \negative\
#>  indicates that the value of the value of $1 should not be
#>  changed.
#>
#>  Valid values for $2 and their meanings are:
#>
#>    values            # tests       change variable?
#>    ####################################################
#>    Y                 # failed      do change
#>    affirmative       # passed      do change
#>    negative          # passed      do not change
#>
#>  In the script as it is, \global__assign_variable\ is a
#>  necessary parameter.
#>
__make_sure_variable_is_defined_properly__ ()
{
  unset global__assign_variable
  if __check_for_variable_assignment__ "$1"
  then
    : "t:$?:${LINENO}" #>
    if test -n "$1" # Confirmation test
    then
      : "t:$?:${LINENO}" #>
      if eval test -e '$'"$1"
      then
        : "t:$?:${LINENO}" #>
        if eval test -d '$'"$1"
        then
          : "t:$?:${LINENO}" #>
          # Note, \pathchk [no arguments]\ checks for non-searchable
          # directories.
          if eval test -r '$'"$1"
          then
            : "t:$?:${LINENO}" #>
            if eval test -w '$'"$1"
            then
              : "t:$?:${LINENO}" #>
              global__assign_variable="$2__$1"
            else
              : "f:0:${LINENO}" "Directory is not writeable" #>
              global__assign_variable="Y__$1"
            fi
          else
            : "f:0:${LINENO}" "Directory is not readable" #>
            global__assign_variable="Y__$1"
          fi
        else
          : "f:0:${LINENO}" "Filesystem object is not a directory" #>
          global__assign_variable="Y__$1"
        fi
      else
        : "f:0:${LINENO}" "Filesystem object DNE" #>
        global__assign_variable="Y__$1"
      fi
    else
      : "f:0:${LINENO}" #>
      global__assign_variable="Y__$1"
      __print_only__error_stderr__ "Conflicting data" "Line:${LINENO}"
      exit 2
    fi
  else
    : "f:0:${LINENO}" "Parameter $1 is undefined" #>
    global__assign_variable="Y__$1"
  fi
  : "Leaving __make_sure_variable_is_defined_properly__'";: #>
}

    __make_sure_variable_is_defined_properly__ \
        "HOME" "negative"
    alter_value__home_original="${global__assign_variable}"
    # Note,
    #   Possible values for \alter_value__home_original\ are:
    #   - negative__HOME, or
    #   - Y__HOME
      #>
      #set -x #>
      : exit "${LINENO}" #>

    # Note,
    #   - Spec. on \logname\: \\The logname utility explicitly ignores
    #   the LOGNAME environment variable because environment changes
    #   could produce erroneous results.\\
    #   - Therefore, use \logname\.

    :;: "Confirm the value of HOME in two different ways, if possible"
    #
    # Get the HOME directory via Tilde Expansion.
    #
    #+  Note, Workaround for errexit and xtrace visibility, as
    #+  throughout.
    if stdout_07_tilde_exp=$(
      eval \
        printf '%s\\n' ~"$(
          logname
        )"
      )
    then
      : "t:$?:${LINENO}" #>
      : "Tilde expansion succeeded"
    else
      : "f:$?:${LINENO}" #>
      : "Tilde expansion failed"
    fi

      #exit "${LINENO}" #>

    # Get the HOME directory from /etc/passwd.
    if test -f /etc/passwd
    then
      : "t:$?:${LINENO}" #>
      stdout_08_id_un=$( id -un )

      #> Bug, too redundant? ...it\s output of \id -un\. Probably,
      #> yeah.
      #>    Basically, can the output of \id -un\ or the contents of
      #>  /etc/passwd be spoofed?
      #>
      #> Output of \ps haux\ shows users include \systemd+\, which is
      #> not in /etc/passwd. However, x5 users named \systemd-[a-z]+,
      #> and their home directories are set to \/\, the filesystem root.
      #> The rest of the users that own processes reported on by \ps\
      #> all have records in /etc/passwd.

      # Is the string found anywhere in /etc/passwd?
      if grep "${stdout_08_id_un}" /etc/passwd >/dev/null
      then
        : "t:$?:${LINENO}" #>
        # Does the string signify a valid username?
        #+ Workaround for errexit and xtrace visibility.
        if stdout_09_awk_etc_passwd=$(
           awk -F: -v usrnm="${stdout_08_id_un}" \
              '$1 == usrnm { print $6 }' /etc/passwd
            )
        then
          : "t:$?:${LINENO}" #>
          : "\\awk\\ succeeded"
        else
          : "f:$?:${LINENO}" #>
          : "\\awk\\ failed"
        fi
      else
        : "f:$?:${LINENO}" #>
        __print_only__error_stderr__ \
          "Username is not present in /etc/passwd " "${stdout_08_id_un}"
        exit 1
      fi
    else
      : "f:$?:${LINENO}" #>
      __print_only__error_stderr__ "...there are systems without \"/etc/passwd\"???"
      __print_only__notice_stderr__ "Exiting"
      exit 2
    fi
      #>
      #set -x #>
      : exit "${LINENO}" #>

    # Check for conflicting results.
    # Note, in theory, both variables could be of zero length.
    if test "X${stdout_07_tilde_exp}" = "X${stdout_09_awk_etc_passwd}"
    then
      : "t:$?:${LINENO}" "Result confirmed" #>
      home_confirmed=${stdout_07_tilde_exp}
      home_found=NA
    else
      : "f:$?:${LINENO}" #>
      #_print_only__notice_stderr__ "Conflicting data" "Line:${LINENO}"
      home_confirmed="::Conflicting_data::"
      home_found=""
      #
      #  Note,
      #    If the data is incongruent, then which variable does the
      #  script use? Whichever one exists?
      #    Tilde Expansion is specified.
      #    So prefer data from Tilde Expansion.
      #
      if test -n "${stdout_07_tilde_exp}"
      then
        : "t:$?:${LINENO}" #>
        home_found=${stdout_07_tilde_exp}
      else
        : "f:$?:${LINENO}" #>
        if test -n "${stdout_09_awk_etc_passwd}"
        then
          : "t:$?:${LINENO}" #>
          home_found=${stdout_09_awk_etc_passwd}
        else
          : "f:$?:${LINENO}" #>
          home_found="::No_valid_values_were_found::"
          __print_only__warning_stderr__ "Value not found" "HOME"
          exit 2
        fi
      fi
    fi

    # Check the new data for validity.
    if test -n "${home_confirmed}"
    then
      : "t:$?:${LINENO}" #>
      __make_sure_variable_is_defined_properly__ \
          "home_confirmed" "affirmative"
      alter_value__home_confirmed="${global__assign_variable}"
      alter_value__home_found=No
      #
      # Note, possible values for \alter_value__home_confirmed\ are:
      #   - affirmative__home_confirmed, or
      #   - Y__home_confirmed
    else
      : "f:$?:${LINENO}" #>
      alter_value__home_confirmed=Yes
      alter_value__home_found=""
      if test -n "${home_found}"
      then
        : "t:$?:${LINENO}" #>
        __make_sure_variable_is_defined_properly__ \
            "home_found" "affirmative"
        alter_value__home_found="${global__assign_variable}"
        # Note,
        #   Possible values for \alter_value__home_found\, are:
        #   - affirmative__home_found, or
        #   - Y__home_found
      else
        : "f:$?:${LINENO}" #>
        __print_only__notice_stderr__ \
            "Data from both sources are of zero length" "Line:${LINENO}"
      fi
    fi
      :;: #>
      : "HOME: ${HOME:-}" #>
      : "alter_value__home_original: ${alter_value__home_original:-}" #>
      : "home_confirmed: ${home_confirmed:-}" #>
      : "alter_value__home_confirmed: ${alter_value__home_confirmed:-}" #>
      : "home_found: ${home_found:-}" #>
      : "alter_value__home_found: ${alter_value__home_found:-}" #>
      #exit "${LINENO}" #>

      # Note,
      #   Var  HOME             could have values of  Y   or  negative
      #   Var  home_confirmed   could have values of  Y   or  affirmative
      #   Var  home_found       could have values of  Y   or  affirmative

    # Assign HOME accordingly.
    # Do HOME and \home_confirmed\ have the same value?
    if test "X${HOME:=}" = "X${home_confirmed}"
    then
      : "t:$?:${LINENO}" #>
      # Yes, HOME and \home_confirmed\ have the same value.
      #
      # Did HOME pass all of the tests?
      if test "negative__HOME" = "${alter_value__home_original}"
      then
        : "t:$?:${LINENO}" #>
        # Yes, HOME passed all of the tests.
        #if HOME=${HOME}; then : "t:$?:${LINENO}"; else : "f:$?:${LINENO}"; fi #>
        # Done
      else
        : "f:$?:${LINENO}" #>
        # No, HOME failed some of the tests.
        #
        # But HOME is equivalent to \home_confirmed\, so you cannot use
        # that value either.
        #
        # Did the third variable, \home_found\, pass all of the tests?
        if test "affirmative__home_found" = "${alter_value__home_found}"
        then
          : "t:$?:${LINENO}" #>
          # Yes, \home_found\ passed all of the tests.
          if HOME=${home_found}
          then : "t:$?:${LINENO}"
          else : "f:$?:${LINENO}"
          fi
          # Done
      else
          : "f:$?:${LINENO}" #>
          # No, \home_found\ failed some of the tests.
          #
          # So none of the possible values for HOME passed all of the
          # tests.
          #
          # So use the filesystem root directory. Rationale below.
          if HOME="/"
          then : "t:$?:${LINENO}"
          else : "f:$?:${LINENO}"
          fi
          # Done
        fi
      fi
    else
      : "f:$?:${LINENO}" #>
      # No, HOME and \home_confirmed\ do NOT have the same value.
      #
      # Did HOME pass all of the tests?
      if test "negative__HOME" = "${alter_value__home_original}"
      then
        : "t:$?:${LINENO}" #>
        # Yes, HOME passed all of the tests.
        #
        # But, HOME and \home_confirmed\ do not have the same value.
        #
        # So, did \home_confirmed\ pass all of the tests?
        if test "affirmative__home_confirmed" = "${alter_value__home_confirmed}"
        then
          : "t:$?:${LINENO}" #>
          # Yes, \home_confirmed\ passed all of the tests.
          #
          # So both values passed all of the tests.
          #
          # __print_only__warning_stderr__ "Conflicting data" "Line:${LINENO}"
          # If \home_found\ also passed all of the tests, then use that
          # one because \home_found\ is based on /etc/passwd.
          #
          # Did \home_found\ pass all of the tests?
          if test "affirmative__home_found" = "${alter_value__home_found}"
          then
            : "t:$?:${LINENO}" #>
            # Yes, \home_found\ passed all of the tests.
            if HOME=${home_found}
            then : "t:$?:${LINENO}"
            else : "f:$?:${LINENO}"
            fi
            # Done
          else
            : "f:$?:${LINENO}" #>
            # No, \home_found\ failed some of the tests.
            #
            # Between both verified values HOME and \home_confirmed\,
            # which should be used: the one set by the user or the one
            # identified by Tilde Expansion?
            #
            # The one set by the user could be malicious, so use the
            # one identified by Tilde Expansion: \home_confirmed\.
            if HOME=${home_confirmed}
            then : "t:$?:${LINENO}"
            else : "f:$?:${LINENO}"
            fi
            # Done
          fi
        else : "f:$?:${LINENO}" #>
          # No, \home_confirmed\ failed some of the tests.
          #
          # Since HOME passed all of the tests, and since HOME and
          # \home_confirmed\ do not have the same value, keep the
          # current value of HOME.
          #if HOME=${HOME}; then : "t:$?:${LINENO}"; else : "f:$?:${LINENO}"; fi #>
          # Done
        fi
      else
        : "f:$?:${LINENO}" #>
        # No, HOME failed some of the tests.
        #
        # Since HOME and \home_confirmed\ do not have the same value,
        #
        # Did \home_confirmed\ pass all of the tests?
        if test "affirmative__home_confirmed" = "${alter_value__home_confirmed}"
        then
          : "t:$?:${LINENO}" #>
          # Yes, \home_confirmed\ passed all of the tests.
          if HOME=${home_confirmed}
          then : "t:$?:${LINENO}"
          else : "f:$?:${LINENO}"
          fi
          # Done.
        else
          : "f:$?:${LINENO}" #>
          # No, \home_confirmed\ failed some of the tests.
          #
          # So both HOME and \home_confirmed\ failed some of the tests.
          #
          # Did \home_found\ pass all of the tests?
          if test "affirmative__home_found" = "${alter_value__home_found}"
          then
            : "t:$?:${LINENO}" #>
            # Yes, \home_found\ passed all of the tests.
            if HOME=${home_found}
            then : "t:$?:${LINENO}"
            else : "f:$?:${LINENO}"
            fi
            # Done.
          else
            : "f:$?:${LINENO}" #>
            # No, \home_found\ failed some of the tests.
            #
            # So all three values failed some of the tests.
            #
            # So then which value should be used?
            #   - The invalid value from the user,
            #   - The invalid value from Tilde Expansion, or
            #   - The invalid value from /etc/passwd?
            #
            # It depends on how each value failed the tests.
            #
            # If any value failed with reason \.*__nosrch\, then use
            # that value.
            #
            # But, why on earth would a HOME directory not be
            # searchable by USER??
            #
            # ...yeah, there really isn\t a good reason why a value of
            # HOME would be non-searchable directory. Yeah, no.
            #
            # So use the NUL string? Use the filesystem root?
            #
            # Honestly, the filesystem root might be the best choice.
            # At least it\s guaranteed to always exist, as far as I
            # know.
            if HOME="/"
            then : "t:$?:${LINENO}"
            else : "f:$?:${LINENO}"
            fi
          fi
        fi
      fi
    fi
      #>
      #set -x #>
      : "HOME: ${HOME}" #>
      #exit 101 #"${LINENO}" #>
      #>
  fi
    #>
    #exit "${LINENO}" #>
fi


:;: "PWD aught to be defined, for \\cd\\ and \\pwd\\"
# Notes,
#   - In Posix \08 effects of assignments to PWD are unspecified.
#   - In Bash 5.3.9+,
#     - If restricted mode is enabled and PWD is undefined, a call to
#     \cd\ will not assign a value to PWD.
#     - Values of HOME and PWD are inherited from the calling
#     interactive shell.
if      test -n "${PWD}" \
  &&    test -e "${PWD}" \
  &&    test -d "${PWD}"
then
  : "t:$?:${LINENO}"
else
  : "f:$?:${LINENO}"

  if __check_for_variable_assignment__ "PWD"
  then
    : "t:$?:${LINENO}" #>
  else
    : "f:$?:${LINENO}" #>

    # A call to \cd\ is supposed to assign a value to PWD.
    #
    # Notes, from Posix \08:
    #  - Shell Command Language 2.6.1: \\If HOME is unset, the results
    #  are unspecified.\\
    #  - Spec. of \cd\, description of algorithm:
    #    - (Step 1) \\If no directory operand is given and the HOME
    #    environment variable is empty or undefined, the default
    #    behavior is implementation-defined and no further steps
    #    Shall be taken.\\
    #      -- HOME aught to be defined.
    #      -- A directory operand aught to be used.
    #    - (Step 2) \\If no directory operand is given and the HOME
    #    environment variable is set to a non-empty value, the cd
    #    utility Shall behave as if the directory named in the HOME
    #    environment variable was specified as the directory
    #    operand.\\
    #    - (Step 3) \\If the directory operand begins with a <slash>
    #    character, set curpath to the operand and proceed to step 7.\\
    #    - (Step 4) \\If the first component of the directory operand
    #    is dot or dot-dot, proceed to step 6.\\
    #    - (Step 6) \\If the -P option is in effect, set curpath to
    #    the directory operand. Otherwise....\\
    #      -- Use the -P option.
    #    - (Step 7) \\If the -P option is in effect, proceed to step
    #    10.\\
    #    - (Step 10) \\The cd utility Shall then perform actions
    #    equivalent to the chdir() function called with curpath as
    #    the path argument. If these actions fail for any reason, the
    #    cd utility Shall display an appropriate error message and the
    #    remainder of this step Shall not be executed. ... If the -P
    #    option is in effect, the PWD environment variable Shall be
    #    set to the string that would be output by pwd -P. If there is
    #    insufficient permission on the new directory, or on any
    #    parent of that directory, to determine the current working
    #    directory, the value of the PWD environment variable is
    #    unspecified.\\
    #      -- Any error message aught to be assigned to a variable.
    #      -- The output of \pwd -P\ is relevant.
    #    - \-P\: \\Handle the operand dot-dot physically; symbolic
    #    link components Shall be resolved before dot-dot components
    #    are processed.\\
    #    - SYNOPSIS:
    #      - \\cd [-L|-P] [directory]\\
    #        - \directory\: \\An absolute or relative pathname of the
    #        directory that Shall become the new working directory.
    #        The interpretation of a relative pathname by cd depends
    #        on the -L option and the CDPATH and PWD environment
    #        variables. If directory is an empty string, the results
    #        are unspecified.\\
    #        -- disallow empty strings as operands.
    #
    #  - Posix \08 \pwd\:
    #    - \\The pwd utility Shall write to standard output an
    #    absolute pathname of the current working directory, which
    #    does not contain the filenames dot or dot-dot.\\
    #    - \-P\: \\The pathname written to standard output Shall not
    #    contain any components that refer to files of type symbolic
    #    link.\\
    #    - \PWD\: \\An absolute pathname of the current working
    #    directory. If an application sets or unsets the value of PWD,
    #    the behavior of pwd is unspecified.\\
    #+  - This \if..fi\ structure is a workaround for errexit and
    #+  xtrace visibility
    if stderr_cd_P=$(
      cd -- "${HOME}"
      cd -P -- . 2>&1 >/dev/null
    )
    then
      : "t:$?:${LINENO}" #>
    else
      : "f:$?:${LINENO}" #>
      __print_only__error_stderr__ "Command \\cd\\ failed" "cd; cd -P ."
      exit 1
    fi

    if __check_for_variable_assignment__ "PWD"
    then
      : "t:$?:${LINENO}" #>
    else
      : "f:$?:${LINENO}" #>

      # Bug, try also \pwd -P\

      __print_only__warning_stderr__ "Parameter is undefined" "PWD"
    fi
  fi
fi


:;: "Script Variables"
canpth=""
fntl="(File name too long)"
nsfod="(No such file or directory)"
  #>
  #set -x #>
  #printf '%s\n' stdout #>
  #printf '%s\n' stderr 1>&2 #>
  #:;: set #>
  #set | grep -E -e '^HOME=' -e '^PWD=' #>
  #exit "${LINENO}" #>


  #>
  #set -x #>
  : exit "${LINENO}" #>
  #set -x #>


# See Posix \08, Base Definitions, General Concepts,
#   4.12 Pathname Resolution

:   "Define function:      __print_only__results__" #>
# Usage: __print_only__results__ [Script input] \
# Usage:                          [${canpth}|${nsfod}] \
# Usage:                                       [optional redirection]
# Usage: __print_only__results__ "${qQ}" \
# Usage:                                "${nsfod}" >&2
# Usage:                                          ^redirect to STDERR
# Usage: __print_only__results__ "${qQ}" \
# Usage:                                "${canpth}"
# Usage:                                     ^normal output to STDOUT
#
# shellcheck disable=SC2329
__print_only__results__ ()
{
    #set -x #>
    : #>
    : "local variables:"
    : "pound: <$#>" #>
    : "ampersand:" "$@" #>
    : "\$1: $1"
    : "\$2: $2"
    : "\$return_code_for_script: ${return_code_for_script:-}" #>
    : "\$global__yn__output_verbose_on: ${global__yn__output_verbose_on:-}" #>
    #exit "${LINENO}" #>

  :;: "If there was an error, then switch verbose to \\on\\"
  if test 0 -eq "${return_code_for_script}"
  then
    : "t:$?:${LINENO}" #>
  else
    : "f:$?:${LINENO}" #>
    global__yn__output_verbose_on=Yes
  fi

  :;: "\\case\\ on \\global__yn__output_verbose_on\\"
  case "${global__yn__output_verbose_on}" in
    [Yy]* )
      : "\\case\\ branch: \\Y\\" #>
      printf '%s: %b%s%b -> %s\n' \
        "${special_variable_zero}" "\047" "$1" "\047" "$2"
      ;;
    [Nn]* )
      : "\\case\\ branch: \\N\\" #>
      printf '%s\n' "$2"
      ;;
    * )
      __print_only__error_stderr__ "Unreachable code" "Line:${LINENO}"
      exit 2
      ;;
  esac
  : "Leaving __print_only__results__";: #>
    #>
    #exit "${LINENO}" #>
}

for qQ
do
  :;: "The given path must exist in the filesystem"
  #> Script Test input: /dev/qwertyuiop
  #
  # Note, the \test\ utility is itself required to perform pathname
  # resolution.
  #
  if test -e "${qQ}"
  then
    : "t:$?:${LINENO}" "Path exists" #>
  else
    : "f:$?:${LINENO}" #>
    return_code_for_script=1
    __print_only__results__ "${qQ}" "${nsfod}" >&2
    continue 1
  fi


  # Bug? is the algorithm for \dirname\ relevant here?

  # Bug? Unfortunately, the outputs of \dirname .\ and \dirname ..\
  # are the same: \.\. ...on both Fedora 45 and Debian 13.


  # Requirements:
  # - \existing directory entry\
  # - ID predecessor directory.
  unset predecessor_directory
  stdout_10_dirname=$( dirname -- "${qQ}" )

  :;: "Is the value of \\stdout_10_dirname\\ empty or special dots?"
  case "${stdout_10_dirname}" in
    "" )
      :;: "\\stdout_10_dirname\\ has a zero length?"
      #   - If ID is inconclusive,
      #     - then the process fails and errors out.
      return_code_for_script=1
      __print_only__results__ "${qQ}" "${nsfod}" >&2
      continue 1
      ;;
    # Note, special filenames dot \.\ and dot-dot \.\, technically
    # speaking, are not symlinks.
    "." )
      :;: "The value of \\stdout_10_dirname\\ is a single dot"
      # In practical terms, if \dirname\ is given the name of a FSO
      # in the CWD, and if the string does not contain any forward
      # slashes, then on Bash 5.3 and GNU dirname 9.11, the output is
      # a single dot, \.\.
      predecessor_directory=${PWD}
      ;;
    ".." )
      :;: "The value of \\stdout_10_dirname\\ is a double dot"
      predecessor_directory=$( dirname -- "${PWD}" )
      ;;
    /* )
      :;: "Does \\stdout_10_dirname\\ begin with a forward slash?"
      #   - if pathname begins with a (forward-)slash \/\,
      #     - then the predecessor of 1st filename in the pathname is
      #     taken to be FS root: \/\.
      predecessor_directory=/
      ;;
    * )
      :;: "The value of \\stdout_10_dirname\\ is something else"
      #   \\\- if pathname does not begin with a slash \/\,\\\
      #     \\\- then the predecessor of 1st filename in the pathname is
      #     taken to be either:\\\
      #       \\\- \A\, the current working directory, or\\\
      #       \\\- \B\, for \\certain processes\\ ...??... the directory
      #       identified by a file descriptor. ??? \\\
      predecessor_directory=${PWD}
      ;;
  esac


  # Bug, how is the \predecessor_directory\ variable of use further
  # down in this section?

  # Bug? This codeblock testing for filename length appears to be
  # redundant.


  :;: "Is any filenm of \\stdout_10_dirname\\ longer than NAME_MAX?"
  #   \\\- if any pathname component, ie filename, is longer than
  #   NAME_MAX,\\\
  #     \\\- then the process fails and errors out.\\\

  stdout_12_awk__val_name_max=$(
    printf '%s\n' "${stdout_05_getconf_a}" \
      | awk '$1 ~ /^NAME_MAX$/ { print $2 }'
    )
  :;: "Does \\stdout_12_awk__val_name_max\\ have a non-zero length?"
  if test -n "${stdout_12_awk__val_name_max}"
  then
    : "t:$?:${LINENO}" "Length is non-zero"
    if printf '%s\n' "${qQ}" \
        | awk -F'/' -v "nm_max=${stdout_12_awk__val_name_max:-}" \
           '{
              split($0, array)

              for(field in array) {
                integer = length(array[field])

                if(integer == nm_max || integer > nm_max) {
                  exit 1
                }
              }
            }'
    then
      : "t:$?:${LINENO}" #>
    else
      : "f:$?:${LINENO}" #>
      return_code_for_script=1
      __print_only__results__ "${qQ}" "${fntl}" >&2
      __exit_per_return_code_for_script__
    fi
  else
    : "f:$?:${LINENO}" "Length is zero"
  fi

  :;: "If a trailing slash exists, final component must be a dir."
  #
  #   \\\if pathname contains at least one non-slash character\\\
  #
  # Create a new variable, and remove all forward slashes from the
  # original string
  stdout_13_tr=$(
    printf '%s\n' "${qQ}" \
      | tr -d '/'
    )
  # Count the number of characters in the new variable.
  stdout_14_wc_c=$(
    printf '%s\n' "${stdout_13_tr:-}" \
      | wc -c
    )
  # If the number of remaining characters is greater than zero...
  if test 0 -lt "${stdout_14_wc_c:?}"
  then
    : "t:$?:${LINENO}" #>
    #   \\\and ends with one or more trailing slash characters,\\\
    #
    # Get the final character of the string.
    stdout_15_rev_cut=$(
      printf '%s' "${qQ}" \
        | rev \
        | cut -c 1
      )
    # Is the final character of the string a forward slash...?
    if test '/' = "${stdout_15_rev_cut:-}"
    then
      : "t:$?:${LINENO}" #>
      #   \\\then the last pathname component before the trailing slash
      #   character(s) must be an existing directory.\\\
      #
      # ...and does the string represent a directory?
      if test -d "${qQ}"
      then
        : "t:$?:${LINENO}" #>
        # Note, if the last component is a valid symlink that points
        # to a directory, then \test -d\ returns true.
      else
        : "f:$?:${LINENO}" #>
        #     - or the process fails and errors out.
        return_code_for_script=1
        __print_only__results__ "${qQ}" "${nsfod}" >&2
        __exit_per_return_code_for_script__
      fi
    else : "f:$?:${LINENO}" #>
    fi
  else : "f:$?:${LINENO}" #>
  fi

  # Buggy?
  #set -x

  #   \\\- If a symbolic link is encountered during pathname
  #   resolution\\\

  :;: "Does the pathname contain any symlinks?"
  does_pathname_contain_one_symlink=No
  pathname=${qQ}
  while true
  do
    if test -L "${pathname}"
    then
      : "t:$?:${LINENO}" #>
      does_pathname_contain_one_symlink=Yes
      break 1
    else
      : "f:$?:${LINENO}" #>
      while true
      do
        stdout_16_dirname=$( dirname -- "${pathname}" )
        if test -L "${stdout_16_dirname:-}"
        then
          : "t:$?:${LINENO}" #>
          does_pathname_contain_one_symlink=Yes
          break 2
        else
          : "f:$?:${LINENO}" #>
          # Note, as \dirname\ reduces the pathname, eventually
          # the value of both variables will be forward slash, \/\.
          if test "X${pathname}" = "X${stdout_16_dirname}"
          then
            : "t:$?:${LINENO}" #>
            break 2
          else
            : "f:$?:${LINENO}" #>
            pathname=${stdout_16_dirname}
          fi
        fi
      done
      break 1 # Just in case
    fi
  done

  printf '%b%s%b: script not yet implemented\n' '\047' "${qQ}" '\047'

  #   - If a symbolic link is encountered during pathname resolution,
  #     - then behavior Shall depend on:
  #       - \A\, whether the pathname component is at the end of the
  #       component, and
  #       - \B\, on the function being performed.
  #
  #     ### This particular example, when dealing with only the use
  #     # case of canonicalization, never occurrs because #3 will
  #     # always be false.
  #     #
  #     - If all three of these are true, then pathname resolution
  #     succeeds:
  #       - \1\, The symbolic link is the last pathname component of
  #       the pathname,
  #       - \2\, The pathname does not have any trailing slashes, and
  #       - \3\, The function is required to or allowed to return as
  #       output the symbolic link itself. (ie, an \-L\, or \logical\
  #       resolution). ??
  #     ###
  #
  #     - All other cases:
  #       - If the symlink is empty,
  #         - Then either
  #           - The process fails and errors out with a message, or
  #           - The pathname of the directory containing the symbolic
  #           link Shall be used in place of the contents of the
  #           symbolic link.
  #       - If the symlink is non-empty:
  #         - If the symlink consists solely of slash characters,
  #           - Then all leading slash characters of the remaining
  #           pathname Shall be omitted from the resulting combined
  #           pathname, leaving only the leading slash characters
  #           from the symbolic link contents.
  #         - If the symlink does not consist solely of slash
  #         characters,
  #           - Then prefix remaining pathname, if any, with the
  #           contents of the symbolic link.
  #       - If prefixing occurrs,
  #         - If the combined length exceeds PATH_MAX, and
  #           - If the implementation considers this, exceeding
  #           PATH_MAX, to be an error,
  #             - Then the process Shall fail, and error out with a
  #             message.
  #           - \\Otherwise, the resolved pathname Shall be the
  #           resolution of the pathname just created.\\ I'm reading
  #           this ambiguous sentence as, \if the implementation does
  #           not consider this, exceeding PATH_MAX, to be an error,
  #           then the resolved pathname Shall be the resolution of
  #           the pathname just created.\
  #       - If the pathname does not begin with a slash \/\,
  #         - then the predecessor of 1st filename in the pathname
  #         is \\taken to be the directory containing the symbolic
  #         link.\\
  #       - If the system detects a loop,
  #         - The process Shall fail, and error out with a message.
  #       - If the resolution process follows more than SYMLOOP_MAX
  #       symbolic links,
  #         - Then the process May fail, and error out with a
  #         message.
  #
  #       - The special filename dot, \.\, \\Shall refer to the
  #       directory specified by its predecessor.\\
  #       - The special filename dot-dot, \..\, \\Shall refer to the
  #       parent directory of its predecessor directory.
  #         - If \.\ is \/root\, then \..\ May also be \/root\.
  #         Note, this is c.2008 -- look for changes since then.
  #         - ...
  #

done
  #>
  #: "global__yn__output_verbose_on: ${global__yn__output_verbose_on}" #>
  #exit "${LINENO}" #>
  set -x #>



:;: "Done"
exit 000


#######  URL\s  #######
#
# POSIX
#
#   # Main Index
#     # 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/
#
#     # 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/
#
#   # Base Definitions
#     # 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/idx/xbd.html
#
#     # 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/idx/xbd.html
#
#   # Base Definitions: General Concepts
#     # 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/basedefs/V1_chap04.html
#
#     # 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/basedefs/V1_chap04.html
#
#   # Base Definitions: Environment Variables
#     # 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/basedefs/V1_chap08.html
#
#     # 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/basedefs/V1_chap08.html
#
#   # Base Definitions: Regular Expressions
#     # 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/basedefs/V1_chap09.html
#
#     # 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/basedefs/V1_chap09.html
#
#   # Shell & Utilities
#     # 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/idx/xcu.html
#
#     # 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/idx/xcu.html
#
#   # Shell & Utilities: Introduction
#     # 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap01.html
#
#     # 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/V3_chap01.html#tag_18
#
#   # Shell & Utilities: Shell Command Language
#     # 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/idx/shell.html
#
#     # 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/idx/shell.html
#
#   # Shell & Utilities: Utilities
#     # 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/idx/utilities.html
#
#     # 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/idx/utilities.html
#
#
#
# Special considerations
#   https://www.gnu.org/software/coreutils/manual/coreutils.html#Trailing-slashes-1
#   https://www.pixelbeat.org/docs/coreutils-gotchas.html
#
#
#
# Utilities: multiple man pages for each.
#     # POSIX 2008
#     # POSIX 2024
#     # GNU
#     # IBM (AIX)
#     # Oracle (Solaris)
#     # Mac
#     # Freebsd
#     # Netbsd
#     # Openbsd
#     # Busybox
#
#
#   # awk
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/awk.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/awk.html
#
#     # GNU
#     https://www.gnu.org/software/gawk/manual/gawk.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/awk-1.html#scrolltoc -- AWK
#     https://docs.oracle.com/cd/E36784_01/html/E36870/nawk-1.html#scrolltoc -- NAWK
#
#     # Mac
#     https://ss64.com/mac/awk.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=awk&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/awk.1
#
#     # Openbsd
#     https://man.openbsd.org/awk.1
#
#     # Busybox
#     #   Note -- URL\s are case sensitive
#     http://www.busybox.net/downloads/BusyBox.html#awk
#
#
#
#   # basename
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/basename.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/basename.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/basename-invocation.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/basename-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/basename.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=basename&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/basename.1
#
#     # Openbsd
#     https://man.openbsd.org/basename.1
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#basename
#
#
#
#   # cd
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/cd.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/cd.html
#
#     # GNU -- NA in rpm coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-cd
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/cd-1.html#scrolltoc -- binary!
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/cd.html -- bash built-in
#     https://ss64.com/mac/cd-zsh.html -- zsh built-in
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=cd&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/cd.1 -- binary?
#     https://man.netbsd.org/sh.1 -- built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: \cd\ is a shell built-in in both busybox sh and ash
#
#
#
#   # command
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/command.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/command.html
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bash-Builtins.html#index-command
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/command-1.html#scrolltoc -- binary!
#     # No shell built-in
#
#     # Mac
#     https://ss64.com/mac/command.html -- bash and zsh built-ins; just one man page, though
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=command&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox - Not directly available - try Busybox sh or ash
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # dirname
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/dirname.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/dirname.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/dirname-invocation.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/dirname-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/dirname.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=dirname&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/dirname.1
#
#     # Openbsd
#     https://man.openbsd.org/dirname
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#dirname
#
#
#
#   # echo
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/echo.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/echo.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/echo-invocation.html
#
#       # Also, Bash:
#       https://www.gnu.org/software/bash/manual/html_node/Bash-Builtins.html#index-echo
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/echo-1.html#scrolltoc -- binary!
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/echo.html -- bash built-in
#     # Apparently there\s a zsh built-in echo, but the man page link points to \alias\
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=echo&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/echo.1 -- binary
#     # No shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/echo -- echo
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#echo
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: also shell built-in in both busybox sh and ash
#
#
#
#   # env
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/env.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/env.html
#
#     # GNU -- NA in Bash
#     https://www.gnu.org/software/coreutils/manual/html_node/env-invocation.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/env-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/env.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=env&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/env.1
#
#     # Openbsd
#     https://man.openbsd.org/env
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#env
#
#
#
#   # file
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/file.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/file.html
#
#     # GNU -- rpm: file
#         NA
#
#         # Developers -- No current documentation
#         https://www.darwinsys.com/file/
#
#         # Die.net
#         https://linux.die.net/man/1/file
#
#         # Man7.org
#         https://www.man7.org/linux/man-pages/man1/file.1.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/file-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/file.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=file&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/file.1
#
#     # Openbsd
#     https://man.openbsd.org/file
#
#     # Busybox
#       NA
#
#
#
#   # find
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/find.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/find.html
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/findutils/manual/find.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/find-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/find.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=find&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/find.1
#
#     # Openbsd
#     https://man.openbsd.org/find
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#find
#
#
#
#   # getconf
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/getconf.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/getconf.html
#
#     # GNU -- binary is from rpm glibc-common, however, documentation is NA on gnu.org
#       NA
#
#       # Die.net
#       https://linux.die.net/man/1/getconf
#
#       # Man7.org
#       https://www.man7.org/linux/man-pages/man1/getconf.1p.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/getconf-1.html#scrolltoc
#
#     # Mac
#       NA
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=getconf&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/getconf.1
#
#     # Openbsd
#     https://man.openbsd.org/getconf
#
#     # Busybox
#       NA
#
#
#
#   # grep
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/grep.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html
#
#     # GNU
#     https://www.gnu.org/software/grep/manual/grep.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/grep-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/grep.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=grep&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/grep.1
#
#     # Openbsd
#     https://man.openbsd.org/grep
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#grep
#
#
#
#   # hash
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/hash.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/hash.html
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-hash
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/hash-1.html#scrolltoc -- binary!
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/hash.html -- bash built-in
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=hash&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox - Not directly available - try Busybox sh or ash
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # id
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/id.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/id.html
#
#     # GNU -- NA in Bash
#     https://www.gnu.org/software/coreutils/manual/html_node/id-invocation.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/id-1g.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/id.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=id&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/id.1
#
#     # Openbsd
#     https://man.openbsd.org/id
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#id
#
#
#
#   # ln
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/ln.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/ln.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/ln-invocation.html
#
#     # IBM (AIX)
#     https://www.ibm.com/docs/en/aix/7.3.0?topic=l-ln-command
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/ln-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/ln.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=ln&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/ln.1
#
#     # Openbsd
#     https://man.openbsd.org/ln.1
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#ln
#
#
#
#   # logname
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/logname.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/logname.html
#
#     # GNU -- NA in Bash
#     https://www.gnu.org/software/coreutils/manual/html_node/logname-invocation.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/logname-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/logname.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=logname&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/logname.1
#
#     # Openbsd
#     https://man.openbsd.org/logname
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#logname
#
#
#
#   # pathchk
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/pathchk.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/pathchk.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/pathchk-invocation.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/pathchk-1.html#scrolltoc
#
#     # Mac
#       NA
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=pathchk&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/pathchk.1
#
#     # Openbsd
#       NA
#
#     # Busybox
#       NA
#
#
#
#   # printf
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/printf.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/printf.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/printf-invocation.html
#
#       # Also, Bash:
#       https://www.gnu.org/software/bash/manual/html_node/Bash-Builtins.html#index-printf
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/printf-1.html#scrolltoc
#     # No shell built-in
#
#     # Mac
#     https://ss64.com/mac/printf.html -- bash built-in
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=printf&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/printf.1 -- binary
#     # No shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/printf -- binary
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#printf
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: also shell built-in in both busybox sh and ash
#
#
#
#   # pwd
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/pwd.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/pwd.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/pwd-invocation.html -- binary
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-pwd -- shell built-in
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/pwd-1.html#scrolltoc -- binary!
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/pwd.html -- binary? man page is silent re built-ins
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=pwd&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/pwd.1 -- binary?
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/pwd
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#pwd
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: also a shell built-in in both busybox sh and ash
#
#
#
#   # readlink
#     # POSIX 2008
#     NA
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/readlink.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/readlink-invocation.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/readlink-1.html
#
#     # Mac
#     https://ss64.com/mac/stat.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=readlink&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/readlink.1
#
#     # Openbsd
#     https://man.openbsd.org/readlink.1
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#readlink
#
#
#
#   # realpath
#     # POSIX 2008
#     NA
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/realpath.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/realpath-invocation.html
#     https://www.gnu.org/savannah-checkouts/gnu/coreutils/manual/html_node/Realpath-usage-examples.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/realpath-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/realpath.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=realpath&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/realpath.1
#
#     # Openbsd
#     https://man.openbsd.org/realpath.1
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#realpath
#
#
#
#   # sed
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/sed.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/sed.html
#
#     # GNU
#     https://www.gnu.org/software/sed/manual/sed.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sed-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/sed.html
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=sed&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sed.1
#
#     # Openbsd
#     https://man.openbsd.org/sed
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#sed
#
#
#
#   # sh
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/sh.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/sh.html
#
#     # GNU
#     https://www.gnu.org/software/bash/manual/bash.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc
#       # Note, Oracle has separate man pages for each of the shells:
#       #     bash, beansh, csh, git-sh, jsh, ksh, ksh88, ksh93, sh, tcsh, zsh.
#       https://docs.oracle.com/cd/E36784_01/html/E36870/shell-built-ins-1.html#scrolltoc
#
#     # Mac
#     https://ss64.com/mac/bash.html -- has --posix mode
#     https://ss64.com/mac/zsh.html -- Zsh built-ins on Mac-os
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=sed&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1
#
#     # Openbsd
#     https://man.openbsd.org/sh
#
#     # Busybox -- exists in Busybox, but the full documentations is where??
#     http://www.busybox.net/downloads/BusyBox.html#sh
#     https://man.archlinux.org/man/busybox.1.en#sh
#
#       # See also, Busybox ash
#       http://www.busybox.net/downloads/BusyBox.html#ash
#       https://man.archlinux.org/man/busybox.1.en#ash
#
#
#
#   # strings
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/strings.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/strings.html
#
#     # GNU -- rpm: binutils
#     https://sourceware.org/binutils/docs/binutils/strings.html
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/strings-1.html#scrolltoc
#
#     # Mac
#       NA
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=strings&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/strings.1
#
#     # Openbsd
#     https://man.openbsd.org/strings
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#strings
#
#
#
#   # test
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/test.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/test.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/test-invocation.html
#
#       # Also, Bash:
#       https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-test
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/test-1.html#scrolltoc -- binary!
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/test.html -- bash utility and zsh built-in; one man page
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=test&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/test.1 -- binary
#     # No shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/test -- binary
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#test
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: also a shell built-in in both busybox sh and ash
#
#
#
#   # true
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/true.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/true.html
#
#     # GNU
#     https://www.gnu.org/software/coreutils/manual/html_node/true-invocation.html
#
#       # Also, Bash:
#       https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-true
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/true-1.html#scrolltoc
#     # No shell built-in
#
#     # Mac
#     https://ss64.com/mac/true.html -- binary?
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=true&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/true.1 -- binary
#     # No shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/true -- binary
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     http://www.busybox.net/downloads/BusyBox.html#true
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: also a shell built-in in both busybox sh and ash
#
#
#
#   # unalias
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/unalias.html
#
#     # POSIX 2024
#     https://pubs.opengroup.org/onlinepubs/9799919799/utilities/unalias.html
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bash-Builtins.html#index-unalias
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/unalias-1.html#scrolltoc
#     # No shell built-in
#
#     # Mac
#     https://ss64.com/mac/alias.html -- bash built-in
#     https://ss64.com/mac/alias-zsh.html -- zsh built-in
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=unalias&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # break -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#break
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-break
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/break-1.html#scrolltoc -- binary
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/break.html -- bash and zsh built-ins; one man page
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=break&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell keyword
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # colon -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#colon
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-_003a
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#       NA?
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=continue&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # continue -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#continue
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-continue
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/continue-1.html#scrolltoc -- binary?
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/continue.html -- bash and zsh built-ins; one man page
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=continue&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell keyword
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # eval -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#eval
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-eval
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/eval-1.html#scrolltoc -- binary?
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/eval.html -- bash and zsh built-in; one man page
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=eval&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # exit -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#exit
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-exit
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/exit-1.html#scrolltoc -- binary?
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/exit.html -- bash and zsh built-in; one man page
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=exit&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # readonly -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#readonly
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-readonly
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/readonly-1.html#scrolltoc -- binary?
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/readonly.html -- bash utility
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=readonly&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # return -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#return
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-return
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/return-1.html#scrolltoc -- binary?
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/return.html -- bash built-in
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=return&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # set -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#set
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html#index-set
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/set-1.html#scrolltoc -- binary?
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/set.html -- bash built-in
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=set&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # shift -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#shift
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-shift
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/shift-1.html#scrolltoc -- binary?
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/shift.html -- bash built-in
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=shift&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
#
#
#
#   # unset -- POSIX 2024 Special Built-in
#     # POSIX 2008
#     https://pubs.opengroup.org/onlinepubs/9699919799.2008edition/utilities/V3_chap02.html#unset
#
#     # POSIX 2024
#
#     # GNU -- NA in coreutils
#     https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html#index-unset
#
#     # IBM (AIX)
#
#     # Oracle (Solaris)
#     https://docs.oracle.com/cd/E36784_01/html/E36870/unset-1.html#scrolltoc -- binary?
#     https://docs.oracle.com/cd/E36784_01/html/E36870/sh-1.html#scrolltoc -- shell built-in
#
#     # Mac
#     https://ss64.com/mac/unset.html -- bash built-in
#
#     # Freebsd
#     https://man.freebsd.org/cgi/man.cgi?query=unset&apropos=0&sektion=0&manpath=FreeBSD+15.1-RELEASE+and+Ports.quarterly&format=html
#
#     # Netbsd
#     https://man.netbsd.org/sh.1 -- shell built-in
#
#     # Openbsd
#     https://man.openbsd.org/sh -- shell built-in
#
#     # Busybox
#     https://man.archlinux.org/man/busybox.1.en#sh
#     https://man.archlinux.org/man/busybox.1.en#ash
#     # Per commandline: shell built-in in both busybox sh and ash
