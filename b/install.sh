#!/bin/sh
cd "$(dirname "$0")" || exit 1
q="$HOME/.config/quickshell"; h="$HOME/.config/hypr"
tar -czf "$HOME/quickshell-backup-$(date +%Y%m%d-%H%M%S).tar.gz" -C "$HOME/.config" quickshell
mkdir -p "$q/binds" "$HOME/.local/bin"
cp bar/* "$q/bar/"
cp binds/* "$q/binds/"
cp hypr/*.lua "$h/"
printf '#!/bin/sh\nexec qs -n -p "$HOME/.config/quickshell/binds"\n' > "$HOME/.local/bin/qsbinds"
chmod +x "$HOME/.local/bin/qsbinds"
conf="$h/hyprland.lua"
if ! grep -q 'rice-record' "$conf"; then
    cp "$conf" "$conf.before-binds"
    { echo 'dofile(os.getenv("HOME") .. "/.config/hypr/rice-record.lua")'
      cat "$conf.before-binds"
      echo 'dofile(os.getenv("HOME") .. "/.config/hypr/rice-user.lua")  -- должна быть последней'
    } > "$conf"
fi
hyprctl reload
hyprctl configerrors
