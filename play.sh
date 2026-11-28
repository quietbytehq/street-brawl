#!/bin/bash
cd "$(dirname "$0")"
python3 tools/import_new_art.py 2>/dev/null
exec godot --path .
