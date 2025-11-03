#!/usr/bin/env bash
#
# Arch Linux Oh My Zsh Setup Script
# Installs Zsh, Oh My Zsh, and common plugins with automatic .zshrc configuration.
#

set -e  # Exit on error

# --- CONFIG ---
PLUGINS_TO_ADD=("zsh-autosuggestions" "zsh-syntax-highlighting")
ZSHRC="$HOME/.zshrc"
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

# --- FUNCTIONS ---

backup_zshrc() {
    if [ -f "$ZSHRC" ]; then
        cp "$ZSHRC" "${ZSHRC}.bak.$(date +%Y%m%d_%H%M%S)"
        echo "📦 Backup created at ${ZSHRC}.bak.*"
    fi
}

install_zsh() {
    echo "🔹 Installing Zsh..."
    sudo pacman -S --noconfirm zsh
}

install_ohmyzsh() {
    if [ ! -d "$HOME/.oh-my-zsh" ]; then
        echo "🔹 Installing Oh My Zsh..."
        RUNZSH=no  # Prevent auto-switch at the end of install script
        KEEP_ZSHRC=yes
        export RUNZSH KEEP_ZSHRC
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    else
        echo "✅ Oh My Zsh already installed."
    fi
}

install_plugins() {
    echo "🔹 Installing plugins..."
    mkdir -p "$ZSH_CUSTOM/plugins"

    # zsh-autosuggestions
    if [ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]; then
        git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
    else
        echo "✅ zsh-autosuggestions already installed."
    fi

    # zsh-syntax-highlighting
    if [ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]; then
        git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
    else
        echo "✅ zsh-syntax-highlighting already installed."
    fi
}

update_zshrc_plugins() {
    echo "🔹 Updating plugin list in .zshrc..."

    backup_zshrc

    # Extract existing plugin list if present
    CURRENT_PLUGINS_LINE=$(grep "^plugins=" "$ZSHRC" 2>/dev/null || true)
    CURRENT_PLUGINS=()

    if [ -n "$CURRENT_PLUGINS_LINE" ]; then
        # Remove current line
        sed -i '/^plugins=/d' "$ZSHRC"
        # Parse plugins
        CURRENT_PLUGINS=($(echo "$CURRENT_PLUGINS_LINE" | sed -E 's/plugins=\((.*)\)/\1/' | tr ' ' '\n'))
    fi

    # Add missing plugins
    for p in "${PLUGINS_TO_ADD[@]}"; do
        if [[ ! " ${CURRENT_PLUGINS[*]} " =~ " ${p} " ]]; then
            CURRENT_PLUGINS+=("$p")
        fi
    done

    # Ensure syntax-highlighting is last
    CURRENT_PLUGINS=($(printf "%s\n" "${CURRENT_PLUGINS[@]}" | awk '!seen[$0]++'))
    if [[ " ${CURRENT_PLUGINS[*]} " =~ " zsh-syntax-highlighting " ]]; then
        CURRENT_PLUGINS=($(printf "%s\n" "${CURRENT_PLUGINS[@]}" | grep -v "zsh-syntax-highlighting"))
        CURRENT_PLUGINS+=("zsh-syntax-highlighting")
    fi

    # Replace or add the plugins line
    if grep -q "^plugins=" "$ZSHRC"; then
        sed -i "s/^plugins=.*/plugins=(${CURRENT_PLUGINS[*]})/" "$ZSHRC"
    else
        echo "plugins=(${CURRENT_PLUGINS[*]})" >> "$ZSHRC"
    fi

    # Ensure zsh-syntax-highlighting is explicitly sourced at the end
    if ! grep -q "zsh-syntax-highlighting.zsh" "$ZSHRC"; then
        echo "source $ZSH_CUSTOM/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" >> "$ZSHRC"
        echo "✅ Added explicit source for zsh-syntax-highlighting at the end of .zshrc"
    fi

    echo "✅ .zshrc updated with plugins: ${CURRENT_PLUGINS[*]}"
}


set_default_shell() {
    if [ "$SHELL" != "$(which zsh)" ]; then
        echo "🔹 Setting Zsh as default shell..."
        chsh -s "$(which zsh)"
    else
        echo "✅ Zsh is already the default shell."
    fi
}

# --- MAIN EXECUTION ---

install_zsh
install_ohmyzsh
install_plugins
update_zshrc_plugins
set_default_shell

echo
echo "🎉 Installation complete!"
echo "Restart your terminal or run:  source ~/.zshrc"

