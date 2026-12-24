#!/bin/bash
# The places that more than one script needs, once. Sourced, not run. Each is
# without the leading /, since the tests use a folder in its place.
# shellcheck disable=SC2034 # Read by the scripts that source this file.

# Arch's Gamescope, and the session's own copy of it, made by fast-gamescope.
ARCH_GAMESCOPE=usr/bin/gamescope
FAST_GAMESCOPE=usr/lib/steam-session/gamescope
# What a file is called while it is being put in place.
UNFINISHED=steam-session-new
