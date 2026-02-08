#!/bin/bash

# Locaton of the script file. For this to work the script
# files must be in a directory called "script" that is a sub
# directory of the hyrp_config
hyrp_config="$HOME/.config/hypr/"

# Use hyprctl to get a array of monitors and store them in an array.
readarray -t monitors < <(hyprctl monitors | awk '$1 == "Monitor" { print $2 }')
num_monitors=${#monitors[@]}

wallpapers_dir=$(cat "$hyrp_config/scripts/wallpapers_dir.conf")

# Create an array of absolute paths to wallpaers in the wallpapers_dir
readarray -t papers < <(find "$wallpapers_dir" -name "*.png")
all_papers=("${papers[@]}")

#This gets the instance of hyperpaper from hyprland and imports it
HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances | head -n 1 | sed 's/instance //' | sed 's/://')
export HYPRLAND_INSTANCE_SIGNATURE

# Get a random paper, add it to the array of papers to be used, and
# remove it from the array of possible papers to choose from only if
# there is at least one remaining in the array.
function get_random_paper() {
  # Get a random index from from the length of the papers array.
  local random=$((RANDOM % ${#papers[@]}))
  local paper=${papers[random]}
  #This initializes an empry array to appened to below
  local temp_array=()

# Create a temporary array of all remaining wallpapers except for the one
# that was just choosen This will remove it from the array so it will not
# be duplicated later.
  for p in "${papers[@]}"; do
    if [ "$paper" != "$p" ]; then
      temp_array+=("$p")
    fi
  done

# If temp_array is length 0, then all papers have been removed.
# If so, it should not be removed from the array of avaialable
# wallpapers. This wallpaper will then be duplicated on all remaining
# monitors. If more wallpapers remain, set the papers array to newly
# created array.
  if [ "${#temp_array[@]}" -gt 0 ]; then
    papers=("${temp_array[@]}")
  fi

  # Add the selected wallpaper to the array of papers to be used.
  papers_array+=("$paper")
}

# Run the random wallpaper function once per avaialable monitor
for ((i = 0; i < num_monitors; i++)); do
  get_random_paper
done

# If hyperpaer is running, just change to new random papers
# else rebuild the hyprpaper.conf file and start it.
if pgrep -x "hyprpaper" >/dev/null; then
  for ((i = 0; i < num_monitors; i++)); do
    hyprctl hyprpaper wallpaper "${monitors[i]},${papers_array[i]}" >/dev/null
  done
else
  rm -f "$hyrp_config/hyprpaper.conf"

  for p in "${all_papers[@]}"; do
    echo "preload = ${p}" >>"$hyrp_config/hyprpaper.conf"
  done

  for ((i = 0; i < num_monitors; i++)); do
    echo "wallpaper = ${monitors[i]},${papers_array[i]}" >>/home/naokotani/.config/hypr/hyprpaper.conf
  done

  echo "splash = false" >>"$hyrp_config/hyprpaper.conf"

  hyprpaper &
fi
