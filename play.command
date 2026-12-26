#!/bin/zsh
# Double-click in Finder to play.
exec "$HOME/Applications/Godot.app/Contents/MacOS/Godot" --path "${0:A:h}"
