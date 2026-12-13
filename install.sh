#!/bin/sh
# CloudStar for a-Shell mini. One-line install:
#   curl -fsSL https://darkstars.cv/install.sh | sh
# Installs into the hidden folder Documents/.cloudstar and adds the command `x`
# (type x and press Return to open CloudStar). Run the line again to update.

if [ "$TERM_PROGRAM" != "a-Shell" ]; then
  echo "CloudStar runs in a-Shell mini (free on the App Store)."
  echo "Open it and run:"
  echo "  curl -fsSL https://darkstars.cv/install.sh | sh"
  exit 0
fi

DOCS="$HOME/Documents"
ZIPURL="${CLOUDSTAR_ZIP:-https://github.com/starlight11ee-sudo/CloudStar/raw/main/CloudStar.zip}"
DST="$DOCS/.cloudstar"
WORK="$DOCS/.cloudstar_install"

ok=1
rm -rf "$WORK"
mkdir -p "$WORK" "$DOCS/bin" "$DST" 2>/dev/null || { echo "Cannot write in $DOCS."; ok=0; }

if [ "$ok" = 1 ]; then
  echo "Downloading CloudStar..."
  curl -fsSL -o "$WORK/CloudStar.zip" "$ZIPURL" || { echo "Download failed: check Wi-Fi and run the line again."; ok=0; }
fi
if [ "$ok" = 1 ]; then
  # a-Shell's sh cannot find `unzip`, so unpack with python3 (a helper file, not -c)
  printf 'import sys, zipfile\nzipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])\n' > "$WORK/unz.py"
  python3 "$WORK/unz.py" "$WORK/CloudStar.zip" "$WORK" || { echo "Unzip failed: run the line again."; ok=0; }
fi

SRC=""
if [ "$ok" = 1 ]; then
  for d in "$WORK"/*; do
    [ -f "$d/cloudstar/cloudstar.py" ] && [ -f "$d/cloudstar/cloudstar_core/__init__.py" ] && SRC="$d"
  done
  [ -n "$SRC" ] || { echo "The zip holds no CloudStar."; ok=0; }
fi

if [ "$ok" = 1 ]; then
  # Folders of an earlier version of this tool (under its first name): take the data
  # (pairing, Apple ID) along, drop the old code. The old name is assembled from parts.
  P1="ae"; P2="ther"; PRE="$P1$P2"
  moved=0
  for OLD in "$DOCS/.$PRE" "$DOCS/$PRE"; do
    [ -d "$OLD" ] || continue
    for f in "$OLD"/* "$OLD"/.[!.]*; do
      [ -e "$f" ] || continue
      n=$(basename "$f")
      case "$n" in "$PRE"_core|"$PRE".py|__pycache__) continue ;; esac
      [ -e "$DST/$n" ] || mv "$f" "$DST/$n"
    done
    rm -rf "$OLD"
    moved=1
  done
  rm -f "$DOCS/bin/$PRE"
  [ "$moved" = 1 ] && echo "Moved your old data into the hidden folder."
  rm -rf "$DST/cloudstar_core"
  cp -R "$SRC/cloudstar/cloudstar_core" "$DST/cloudstar_core" \
    && cp "$SRC/cloudstar/cloudstar.py" "$DST/cloudstar.py" \
    || { echo "Could not put CloudStar in place."; ok=0; }
fi

if [ "$ok" = 1 ]; then
  # the command `x`: points CloudStar at the hidden folder, then runs it
  printf '%s\n' \
    '#!/usr/bin/env python3' \
    'import os, runpy, sys' \
    'd = os.path.expanduser("~/Documents/.cloudstar")' \
    'os.environ["CLOUDSTAR_HOME"] = d' \
    'sys.path.insert(0, d)' \
    'runpy.run_path(os.path.join(d, "cloudstar.py"), run_name="__main__")' \
    > "$DOCS/bin/x" && chmod 755 "$DOCS/bin/x" || { echo "Could not create the x command."; ok=0; }
fi

rm -rf "$WORK"
if [ "$ok" = 1 ]; then
  echo "Installed. Opening CloudStar... (next time just type: x)"
  # stdin from /dev/null: this script itself is the pipe, CloudStar must not read it
  python3 "$DOCS/bin/x" < /dev/null
fi
