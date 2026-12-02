# Shell scripts

benchmark-hashing-programs.sh
  - Compare hash speeds at nanoseconds per byte, averaged over thousands of iterations. 
  - Intended to be run on Bash, Busybox \ash\\, Ksh93, Mksh, POSIX 2024 \sh\\, and Yash.
  - Script fails under Dash, Oksh and Zsh at this time.

candr.sh
  - Canonicalize directory pathnames.
  - Written in POSIX 2008 \sh\\.
  - Incomplete and unfinished.

fake-prng.sh
  - Generates a seven digit integer for creating unique-ish filenames.
  - Written in Bash.
  - This script is not by any means at all whatsoever cryptographically secure.

verify-finnix.sh
  - Verify downloaded .iso file(s) for the Linux distribution Finnix.
  - Written in POSIX 2024 \sh\\.
