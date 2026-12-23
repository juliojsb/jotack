#!/bin/bash
#
# Installs the Jotack styles for conky in ~/.config/conky

set -euo pipefail

STYLES=(modern mac materia vista dos matrix vaporwave)
declare -A DESCRIPTION=(
    [modern]="Flat, the evolution of the original Jotack (dark and light)"
    [mac]="Inspired by macOS, as widgets or as a window (dark and light)"
    [materia]="Material Design with cards (dark and light)"
    [vista]="Glass panel with dials and glossy bars"
    [dos]="Text mode program of the 80s"
    [matrix]="Green terminal with falling characters"
    [vaporwave]="Sunset over a neon grid"
)

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET="$CONFIG/conky"
AUTOSTART="$CONFIG/autostart/jotack.desktop"

theme="" layout="" position="" start=no autostart=no uninstall=no

usage() {
    cat <<USAGE
Usage: ./install.sh [options] [style...]

Without a style, it shows a menu to choose one. Use "all" for all of them.

Styles:
$(for s in "${STYLES[@]}"; do printf '  %-10s %s\n' "$s" "${DESCRIPTION[$s]}"; done)

Options:
  -t THEME     dark or light (modern, mac and materia)
  -l LAYOUT    widgets or window (mac)
  -p POSITION  top_left, top_right, middle_right, bottom_right...
  -s           Start the style now, replacing the Jotack style that is running
  -a           Start the style with your session
  -u           Uninstall the style
  -h           Show this help

Example: ./install.sh -t light -l window -s mac
USAGE
}

die() { echo "Error: $*" >&2; exit 1; }

is_style() {
    local s
    for s in "${STYLES[@]}"; do [ "$s" = "$1" ] && return 0; done
    return 1
}

has_theme() { [[ $1 =~ ^(modern|mac|materia)$ ]]; }

check_conky() {
    command -v conky > /dev/null || die "conky is not installed. See the Installation section of the README"
    local info major minor
    info=$(conky -v 2> /dev/null || true)
    if [[ $info =~ conky\ ([0-9]+)\.([0-9]+) ]]; then
        major=${BASH_REMATCH[1]} minor=${BASH_REMATCH[2]}
        (( major * 100 + minor >= 119 )) || die "conky 1.19 or later is needed, and you have $major.$minor"
    fi
    # Every style except modern draws with Cairo
    if [ "$1" != modern ] && ! grep -A5 'Lua bindings' <<< "$info" | grep -q 'Cairo'; then
        die "the $1 style needs a conky with Lua Cairo support (in Debian and Ubuntu, install conky-all)"
    fi
}

# Changes a setting: set_option file name value
set_option() {
    sed -i -E "s/^( *$2 *= (os\.getenv\('[A-Z_]+'\) or )?)'[^']*'/\1'$3'/" "$1"
}

install_style() {
    local folder="$TARGET/jotack-$1" file
    check_conky "$1"
    mkdir -p "$folder" "$TARGET/jotack-common"
    cp "$REPO"/jotack-common/*.lua "$TARGET/jotack-common/"
    for file in "$REPO/jotack-$1"/*; do
        # Keep the settings of a previous installation
        if [ "$(basename "$file")" = settings.lua ] && [ -e "$folder/settings.lua" ]; then
            echo "Keeping your settings in $folder/settings.lua"
            continue
        fi
        cp "$file" "$folder/"
    done
    if [ -n "$theme" ]; then
        if has_theme "$1"; then set_option "$folder/settings.lua" theme "$theme"
        else echo "The $1 style has no dark and light themes, ignoring -t"; fi
    fi
    if [ -n "$layout" ]; then
        if [ "$1" = mac ]; then set_option "$folder/settings.lua" layout "$layout"
        else echo "The $1 style has only one layout, ignoring -l"; fi
    fi
    if [ -n "$position" ]; then set_option "$folder/settings.lua" position "$position"; fi
    echo "Installed: $folder"
}

# Only stops the conky processes that use a Jotack style of this folder
stop_style() {
    local pid args
    for pid in $(pgrep -u "$(id -u)" -x conky || true); do
        args=$(tr '\0' '\n' < "/proc/$pid/cmdline" 2> /dev/null || true)
        if grep -qE "/jotack-${1:-[a-z]+}/conky\.conf$" <<< "$args" && grep -qF "$TARGET/" <<< "$args"; then
            kill "$pid" 2> /dev/null || true
        fi
    done
}

start_style() {
    stop_style
    sleep 1
    conky -d -c "$TARGET/jotack-$1/conky.conf" > /dev/null 2>&1 || die "conky could not start"
    echo "Started: $1"
}

autostart_style() {
    mkdir -p "$(dirname "$AUTOSTART")"
    cat > "$AUTOSTART" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Jotack
Comment=Conky with the $1 style
Exec=conky -p 5 -c "$TARGET/jotack-$1/conky.conf"
DESKTOP
    echo "It will start with your session: $AUTOSTART"
}

uninstall_style() {
    local folder="$TARGET/jotack-$1"
    if [ ! -d "$folder" ]; then
        echo "Not installed: $1"
        return
    fi
    stop_style "$1"
    rm -r -- "$folder"
    if grep -qF "/jotack-$1/" "$AUTOSTART" 2> /dev/null; then rm -- "$AUTOSTART"; fi
    # The common files are not needed after removing the last style
    if ! compgen -G "$TARGET/jotack-*/conky.conf" > /dev/null && [ -d "$TARGET/jotack-common" ]; then
        rm -r -- "$TARGET/jotack-common"
    fi
    echo "Uninstalled: $1"
}

ask() {  # ask question default
    local answer
    read -r -p "$1 [$2]: " answer || true
    echo "${answer:-$2}"
}

menu() {
    local i choice
    echo "Jotack styles:"
    for i in "${!STYLES[@]}"; do
        printf '  %d) %-10s %s\n' $((i + 1)) "${STYLES[$i]}" "${DESCRIPTION[${STYLES[$i]}]}"
    done
    choice=$(ask "Choose a style" 1)
    if [[ $choice =~ ^[0-9]$ ]] && (( choice >= 1 && choice <= ${#STYLES[@]} )); then
        choice=${STYLES[$((choice - 1))]}
    fi
    is_style "$choice" || die "unknown style: $choice"
    selected=("$choice")
    [ "$uninstall" = yes ] && return
    if [ -z "$theme" ] && has_theme "$choice"; then theme=$(ask "Theme, dark or light" dark); fi
    if [ -z "$layout" ] && [ "$choice" = mac ]; then layout=$(ask "Layout, widgets or window" widgets); fi
    if [ "$start" = no ] && [[ $(ask "Start it now?" y) =~ ^[Yy] ]]; then start=yes; fi
    if [ "$autostart" = no ] && [[ $(ask "Start it with your session?" n) =~ ^[Yy] ]]; then autostart=yes; fi
}

while getopts ':t:l:p:sauh' option; do
    case $option in
        t) theme=$OPTARG ;;
        l) layout=$OPTARG ;;
        p) position=$OPTARG ;;
        s) start=yes ;;
        a) autostart=yes ;;
        u) uninstall=yes ;;
        h) usage; exit 0 ;;
        :) die "option -$OPTARG needs a value" ;;
        *) die "unknown option -$OPTARG. Use -h to see the help" ;;
    esac
done
shift $((OPTIND - 1))

selected=("$@")
if [ $# -eq 0 ]; then
    menu
elif [ "$1" = all ]; then
    selected=("${STYLES[@]}")
fi

[[ $theme =~ ^(dark|light|)$ ]] || die "the theme must be dark or light"
[[ $layout =~ ^(widgets|window|)$ ]] || die "the layout must be widgets or window"
[[ $position =~ ^((top|middle|bottom)_(left|middle|right)|)$ ]] || die "unknown position: $position"
for style in "${selected[@]}"; do
    is_style "$style" || die "unknown style: $style. Use -h to see the available ones"
done
if [ ${#selected[@]} -gt 1 ] && { [ "$start" = yes ] || [ "$autostart" = yes ]; }; then
    die "-s and -a only work with one style"
fi

for style in "${selected[@]}"; do
    if [ "$uninstall" = yes ]; then uninstall_style "$style"; else install_style "$style"; fi
done
[ "$uninstall" = yes ] && exit 0

if [ "$autostart" = yes ]; then autostart_style "${selected[0]}"; fi
if [ "$start" = yes ]; then
    start_style "${selected[0]}"
elif [ ${#selected[@]} -eq 1 ]; then
    echo "Launch it with: conky -d -c $TARGET/jotack-${selected[0]}/conky.conf"
fi
