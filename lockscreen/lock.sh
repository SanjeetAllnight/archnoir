#!/usr/bin/env bash

# Kill previous locks (prevents crash loop)
pkill gtklock 2>/dev/null

# Start gtklock cleanly
gtklock \
  --config "${XDG_CONFIG_HOME:-$HOME/.config}/gtklock/config.ini"
