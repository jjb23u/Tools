#!/usr/bin/env bash
set -euo pipefail

: "${VNC_GEOMETRY:=1600x900}"

vncserver -kill :1 >/dev/null 2>&1 || true
vncserver :1 -geometry "$VNC_GEOMETRY" -depth 24 -localhost no -SecurityTypes None
exec tail -F "$HOME/.vnc/"*.log

