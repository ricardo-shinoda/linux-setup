#!/usr/bin/env bash
# ==============================================================================
# ULTIMATE AND SMART POST-INSTALLATION SCRIPT: DEBIAN KDE (RICARDO)
# Executes automatic validations to prevent unnecessary reinstallations/reconfigs
# ==============================================================================

set -e

echo "===================================================="
echo "  Starting Automated and Validated Post-Installation "
echo "===================================================="

# ------------------------------------------------------------------------------
# 1. REPOSITORY VALIDATION AND UPDATE
# ------------------------------------------------------------------------------
if grep -q "deb.debian.org/debian/ stable" /etc/apt/sources.list; then
    echo "--> [SKIPPED] Stable repositories are already configured."
else
    echo "--> [CONFIGURING] Updating APT sources to stable..."
    sudo sh -c 'cat << EOF > /etc/apt/sources.list
deb http://deb.debian.org/debian/ stable main contrib non-free non-free-firmware
deb-src http://deb.debian.org/debian/ stable main contrib non-free non-free-firmware

deb http://security.debian.org/debian-security stable-security main contrib non-free non-free-firmware
deb-src http://security.debian.org/debian-security stable-security main contrib non-free non-free-firmware

deb http://deb.debian.org/debian/ stable-updates main contrib non-free non-free-firmware
deb-src http://deb.debian.org/debian/ stable-updates main contrib non-free non-free-firmware
EOF'
    echo "--> Updating APT database..."
    sudo apt update
fi

# Quickly fix broken packages if there is anything pending before moving forward
sudo apt install -y -f

# ------------------------------------------------------------------------------
# 2. ESSENTIAL TOOLS INSTALLATION
# ------------------------------------------------------------------------------
ESSENTIAL_PACKAGES=(vim git curl wget gpg build-essential python3-pip python3-venv libssl-dev zlib1g-dev libreadline-dev libsqlite3-dev libncurses5-dev libncursesw5-dev libffi-dev liblzma-dev tk-dev)
PACKAGES_TO_INSTALL=()

for pkg in "${ESSENTIAL_PACKAGES[@]}"; do
    if dpkg -l | grep -q "ii  $pkg "; then
        true
    else
        PACKAGES_TO_INSTALL+=("$pkg")
    fi
done

if [ ${#PACKAGES_TO_INSTALL[@]} -eq 0 ]; then
    echo "--> [SKIPPED] All essential tools and Python packages are already installed."
else
    echo "--> [INSTALLING] Missing essential packages: ${PACKAGES_TO_INSTALL[*]}..."
    sudo apt install -y "${PACKAGES_TO_INSTALL[@]}"
fi

# ------------------------------------------------------------------------------
# 3. VS CODE VALIDATION AND INSTALLATION
# ------------------------------------------------------------------------------
if command -v code &> /dev/null; then
    echo "--> [SKIPPED] VS Code is already installed."
else
    echo "--> [INSTALLING] Setting up repository and installing VS Code..."
    wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > packages.microsoft.gpg
    sudo install -D -o root -g root -m 644 packages.microsoft.gpg /etc/apt/keyrings/packages.microsoft.gpg
    sudo sh -c 'echo "deb [arch=amd64,arm64,armhf signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" > /etc/apt/sources.list.d/vscode.list'
    rm -f packages.microsoft.gpg

    sudo apt update
    sudo apt install -y code
fi

# ------------------------------------------------------------------------------
# 4. SLACK VALIDATION AND INSTALLATION (WITH APT REPOSITORY FOR UPDATES)
# ------------------------------------------------------------------------------
if [ -f /etc/apt/sources.list.d/slack.list ] && dpkg -l | grep -q "ii  slack-desktop"; then
    echo "--> [SKIPPED] Slack is already installed and repository is configured."
else
    echo "--> [INSTALLING] Setting up official repository and installing Slack..."
    curl -fsSL https://packagecloud.io/slacktechnologies/slack/gpgkey | gpg --dearmor | sudo tee /etc/apt/keyrings/slack.gpg > /dev/null
    echo "deb [signed-by=/etc/apt/keyrings/slack.gpg] https://packagecloud.io/slacktechnologies/slack/debian/ jessie main" | sudo tee /etc/apt/sources.list.d/slack.list > /dev/null
    sudo apt update
    sudo apt install -y slack-desktop
fi

# ------------------------------------------------------------------------------
# 5. KEYBOARD LAYOUT CONFIGURATION (US INTERNATIONAL FOR KEYCHRON C1)
# ------------------------------------------------------------------------------
if localectl status | grep -q "X11 Layout: us" && localectl status | grep -q "X11 Variant: intl"; then
    echo "--> [SKIPPED] Keyboard layout is already configured in the system (X11)."
else
    echo "--> [CONFIGURANDO] Applying US International mapping to the system..."
    sudo localectl set-x11-keymap us pc105 intl
fi

KDE_KEYBOARD_CONFIG="$HOME/.config/kxkbrc"

if [ -f "$KDE_KEYBOARD_CONFIG" ] && grep -q "LayoutList=us" "$KDE_KEYBOARD_CONFIG" && grep -q "VariantList=intl" "$KDE_KEYBOARD_CONFIG"; then
    echo "--> [SKIPPED] Keyboard layout is already configured in the KDE Plasma UI."
else
    echo "--> [CONFIGURING] Forcing US International layout with Dead Keys in KDE Plasma..."
    mkdir -p "$(dirname "$KDE_KEYBOARD_CONFIG")"
    cat << 'EOF' > "$KDE_KEYBOARD_CONFIG"
[Layout]
DisplayNames=,
LayoutList=us
LayoutLoopCount=-1
Model=pc105
Options=
ResetOldOptions=false
SwitchMode=Global
Use=true
VariantList=intl
EOF
    if command -v setxkbmap &> /dev/null; then
        setxkbmap -layout us -variant intl
    fi
fi

# ------------------------------------------------------------------------------
# 5.1. INVERT FN / MEDIA KEYS (KEYCHRON IN MAC MODE)
# ------------------------------------------------------------------------------
if [ -f /etc/modprobe.d/hid_apple.conf ] && grep -q "fnmode=1" /etc/modprobe.d/hid_apple.conf; then
    echo "--> [SKIPPED] Fn/Media keys inversion is already configured."
else
    echo "--> [CONFIGURING] Applying fix for Fn keys behavior on Keychron..."
    # Apply immediately to the current session
    echo 1 | sudo tee /sys/module/hid_apple/parameters/fnmode > /dev/null

    # Make configuration permanent across boots
    echo "options hid_apple fnmode=1" | sudo tee /etc/modprobe.d/hid_apple.conf > /dev/null

    # Update initramfs to load the module at boot
    sudo update-initramfs -u
fi

# ------------------------------------------------------------------------------
# 6. CEDILLA ('+c) AND BACKTICK CONFIGURATION
# ------------------------------------------------------------------------------
if grep -q "GTK_IM_MODULE=cedilla" /etc/environment; then
    echo "--> [SKIPPED] Cedilla environment variables already exist in /etc/environment."
else
    echo "--> [CONFIGURING] Adding Cedilla support to the graphical environment..."
    sudo sh -c 'cat << EOF >> /etc/environment
GTK_IM_MODULE=cedilla
QT_IM_MODULE=cedilla
EOF'
fi

LOCAL_COMPOSE="$HOME/.XCompose"
if [ -f "$LOCAL_COMPOSE" ] && grep -q "dead_acute" "$LOCAL_COMPOSE"; then
    echo "--> [SKIPPED] User .XCompose composition file is already configured."
else
    echo "--> [CONFIGURING] Creating accentuation mapping .XCompose for the user..."
    cat << 'EOF' > "$LOCAL_COMPOSE"
include "/usr/share/X11/locale/en_US.UTF-8/Compose"
<dead_acute> <C> : "Ç" # LATIN CAPITAL LETTER C WITH CEDILLA
<dead_acute> <c> : "ç" # LATIN SMALL LETTER C WITH CEDILLA
EOF
    chown $USER:$USER "$LOCAL_COMPOSE"
fi

# ------------------------------------------------------------------------------
# 7. KEY REMAPPING (MAC COMMAND STYLE ON WAYLAND) - FORCED VERSION
# ------------------------------------------------------------------------------
KDE_KEYBOARD_CONFIG="$HOME/.config/kxkbrc"

if [ -f "$KDE_KEYBOARD_CONFIG" ] && grep -q "ctrl:swap_lwin_lctl" "$KDE_KEYBOARD_CONFIG"; then
    echo "--> [SKIPPED] Mac-style mapping (Ctrl <-> Windows) is already configured."
else
    echo "--> [CONFIGURING] Forcing Left Ctrl and Windows key inversion..."

    # Write directly into the file ensuring the exact syntax KDE expects
    kwriteconfig5 --file kxkbrc --group Layout --key Options "ctrl:swap_lwin_lctl"

    echo "--> Applying changes to the window manager..."
    # Force KDE keyboard daemon reload on Wayland
    kapplymousetheme_cli --keyboard || true

    echo "⚠️  Note: If the shortcut does not activate immediately, please restart your session (Log out/Log in)."
fi


# ------------------------------------------------------------------------------
# 8. WINDOW NAVIGATION SHORTCUTS (MAC STYLE: CMD+TAB AND CMD+`)
# ------------------------------------------------------------------------------
KWIN_CONFIG="$HOME/.config/kglobalshortcutsrc"

echo "--> [CONFIGURING] Applying Mac-style shortcuts to switch windows..."

# 8.1. Switch between different applications (Ctrl + Tab)
# KDE default is Alt+Tab. Let's change it to Ctrl+Tab.
kwriteconfig5 --file kglobalshortcutsrc --group kwin --key "Walk Through Windows" "Ctrl+Tab,Alt+Tab,Walk Through Windows"

killall kglobalaccel5 || true

kwriteconfig5 --file kglobalshortcutsrc --group kwin --key "Walk Through Windows Alternative" "Ctrl+\`,Ctrl+~,Ctrl+Dead Grave,Walk Through Windows Alternative"


# ------------------------------------------------------------------------------
# 9. AUTOMATED PRINT SCREEN CONFIGURATION (SPECTACLE)
# ------------------------------------------------------------------------------
echo "--> [CONFIGURING] Customizing Spectacle behavior and Print key..."

# 9.1. Force Spectacle to copy to clipboard (1), close after capturing, and NOT save raw file
kwriteconfig5 --file spectaclerc --group General --key "AfterCaptureAction" "1"
kwriteconfig5 --file spectaclerc --group General --key "CopyClipboardCheck" "true"
kwriteconfig5 --file spectaclerc --group General --key "AutoSaveCheck" "false"

# 9.2. Bind Keychron physical Print Screen key to open rectangular region selection directly
kwriteconfig5 --file kglobalshortcutsrc --group spectacle --key "RectangularRegionLaunch" "Print,Meta+Shift+S,Launch Rectangular Region Capture"


# ------------------------------------------------------------------------------
# FORCED SHORTCUTS REBOOT ON WAYLAND
# ------------------------------------------------------------------------------
echo "--> Forcing Wayland to reload the new shortcut map..."

# Initialize shortcuts daemon back with the newly saved configurations
if command -v kglobalaccel5 &> /dev/null; then
    kstart5 kglobalaccel5 &> /dev/null &
elif command -v kglobalaccel &> /dev/null; then
    kstart kglobalaccel &> /dev/null &
fi

# Tell KWin to read window changes
if command -v qdbus &> /dev/null; then
    qdbus org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.reconfigure || true
    qdbus org.kde.kglobalaccel /component/spectacle org.kde.kglobalaccel.Component.reconfigure || true
fi


echo "===================================================="
echo "  Process completed!                                "
echo "  If anything changed, restart your graphical       "
echo "  session to apply all updates perfectly.           "
echo "===================================================="
