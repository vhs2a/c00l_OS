#!/bin/sh
# Launched by LightDM for either the temporary first-boot session or the
# user's normal desktop login. Starts Openbox, then hands off to shell.py,
# which selects the setup wizard or desktop panel based on saved config.
export XCURSOR_THEME=c00l-os-cursors
export XCURSOR_SIZE=32

openbox &
exec python3 /opt/c00l-os/apps/shell.py
