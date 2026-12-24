#!/bin/bash
# The scripts are being rebuilt, and the old installer does not know the new files.
# CH-04 replaces this. Until then it stops, so it never leaves half a session behind.
echo "This installer is being rebuilt, and cannot install the new session yet. Nothing was changed." >&2
exit 1
