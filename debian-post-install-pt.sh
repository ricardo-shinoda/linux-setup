#!/usr/bin/env bash
# ==============================================================================
# SCRIPT DE PÓS-INSTALAÇÃO DEFINITIVO E INTELIGENTE: DEBIAN KDE (RICARDO)
# Executa validações automáticas para evitar reinstalações e reconfigurações
# ==============================================================================

set -e

echo "===================================================="
echo "  Iniciando Pós-Instalação Automatizado e Validado   "
echo "===================================================="

# ------------------------------------------------------------------------------
# 1. VALIDAÇÃO E ATUALIZAÇÃO DOS REPOSITÓRIOS
# ------------------------------------------------------------------------------
if grep -q "deb.debian.org/debian/ stable" /etc/apt/sources.list; then
    echo "--> [PULADO] Repositórios estáveis já estão configurados."
else
    echo "--> [CONFIGURANDO] Atualizando as fontes do APT para estável..."
    sudo sh -c 'cat << EOF > /etc/apt/sources.list
deb http://deb.debian.org/debian/ stable main contrib non-free non-free-firmware
deb-src http://deb.debian.org/debian/ stable main contrib non-free non-free-firmware

deb http://security.debian.org/debian-security stable-security main contrib non-free non-free-firmware
deb-src http://security.debian.org/debian-security stable-security main fontrib non-free non-free-firmware

deb http://deb.debian.org/debian/ stable-updates main contrib non-free non-free-firmware
deb-src http://deb.debian.org/debian/ stable-updates main contrib non-free non-free-firmware
EOF'
    echo "--> Atualizando a base de dados do APT..."
    sudo apt update
fi

# Executa uma correção rápida de pacotes quebrados se houver algo pendente antes de seguir
sudo apt install -y -f

# ------------------------------------------------------------------------------
# 2. INSTALAÇÃO DE FERRAMENTAS ESSENCIAIS
# ------------------------------------------------------------------------------
PACOTES_ESSENCIAIS=(vim git curl wget gpg build-essential python3-pip python3-venv libssl-dev zlib1g-dev libreadline-dev libsqlite3-dev libncurses5-dev libncursesw5-dev libffi-dev liblzma-dev tk-dev)
PACOTES_PARA_INSTALAR=()

for pkg in "${PACOTES_ESSENCIAIS[@]}"; do
    if dpkg -l | grep -q "ii  $pkg "; then
        true
    else
        PACOTES_PARA_INSTALAR+=("$pkg")
    fi
done

if [ ${#PACOTES_PARA_INSTALAR[@]} -eq 0 ]; then
    echo "--> [PULADO] Todas as ferramentas essenciais e pacotes Python já estão instalados."
else
    echo "--> [INSTALANDO] Pacotes essenciais faltantes: ${PACOTES_PARA_INSTALAR[*]}..."
    sudo apt install -y "${PACOTES_PARA_INSTALAR[@]}"
fi

# ------------------------------------------------------------------------------
# 3. VALIDAÇÃO E INSTALAÇÃO DO VS CODE
# ------------------------------------------------------------------------------
if command -v code &> /dev/null; then
    echo "--> [PULADO] VS Code já está instalado."
else
    echo "--> [INSTALANDO] Configurando repositório e instalando VS Code..."
    wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > packages.microsoft.gpg
    sudo install -D -o root -g root -m 644 packages.microsoft.gpg /etc/apt/keyrings/packages.microsoft.gpg
    sudo sh -c 'echo "deb [arch=amd64,arm64,armhf signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" > /etc/apt/sources.list.d/vscode.list'
    rm -f packages.microsoft.gpg

    sudo apt update
    sudo apt install -y code
fi

# ------------------------------------------------------------------------------
# 4. VALIDAÇÃO E INSTALAÇÃO DO SLACK (COM REPOSITÓRIO PARA ATUALIZAÇÕES VIA APT)
# ------------------------------------------------------------------------------
if [ -f /etc/apt/sources.list.d/slack.list ] && dpkg -l | grep -q "ii  slack-desktop"; then
    echo "--> [PULADO] Slack já está instalado e com repositório configurado."
else
    echo "--> [INSTALANDO] Configurando repositório oficial e instalando o Slack..."
    curl -fsSL https://packagecloud.io/slacktechnologies/slack/gpgkey | gpg --dearmor | sudo tee /etc/apt/keyrings/slack.gpg > /dev/null
    echo "deb [signed-by=/etc/apt/keyrings/slack.gpg] https://packagecloud.io/slacktechnologies/slack/debian/ jessie main" | sudo tee /etc/apt/sources.list.d/slack.list > /dev/null
    sudo apt update
    sudo apt install -y slack-desktop
fi

# ------------------------------------------------------------------------------
# 5. CONFIGURAÇÃO LAYOUT TECLADO (US INTERNATIONAL PARA KEYCHRON C1)
# ------------------------------------------------------------------------------
if localectl status | grep -q "X11 Layout: us" && localectl status | grep -q "X11 Variant: intl"; then
    echo "--> [PULADO] Layout do teclado já está configurado no sistema (X11)."
else
    echo "--> [CONFIGURANDO] Aplicando mapeamento US International no sistema..."
    sudo localectl set-x11-keymap us pc105 intl
fi

KDE_KEYBOARD_CONFIG="$HOME/.config/kxkbrc"

if [ -f "$KDE_KEYBOARD_CONFIG" ] && grep -q "LayoutList=us" "$KDE_KEYBOARD_CONFIG" && grep -q "VariantList=intl" "$KDE_KEYBOARD_CONFIG"; then
    echo "--> [PULADO] Layout do teclado já está configurado na interface gráfica do KDE."
else
    echo "--> [CONFIGURANDO] Forçando layout US International com Dead Keys no KDE Plasma..."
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
# 5.1. INVERSÃO DE TECLAS FN / MÍDIA (KEYCHRON EM MODO MAC)
# ------------------------------------------------------------------------------
if [ -f /etc/modprobe.d/hid_apple.conf ] && grep -q "fnmode=1" /etc/modprobe.d/hid_apple.conf; then
    echo "--> [PULADO] Inversão das teclas Fn/Mídia já está configurada."
else
    echo "--> [CONFIGURANDO] Aplicando correção do comportamento das teclas Fn no Keychron..."
    # Aplica imediatamente na sessão atual
    echo 1 | sudo tee /sys/module/hid_apple/parameters/fnmode > /dev/null

    # Torna a configuração permanente para os próximos boots
    echo "options hid_apple fnmode=1" | sudo tee /etc/modprobe.d/hid_apple.conf > /dev/null

    # Atualiza o initramfs para carregar o módulo no boot
    sudo update-initramfs -u
fi

# ------------------------------------------------------------------------------
# 6. CONFIGURAÇÃO DO CEDILHA ('+c) E CRASE
# ------------------------------------------------------------------------------
if grep -q "GTK_IM_MODULE=cedilla" /etc/environment; then
    echo "--> [PULADO] Variáveis de ambiente do Cedilha já existem em /etc/environment."
else
    echo "--> [CONFIGURANDO] Adicionando suporte ao Cedilha no ambiente gráfico..."
    sudo sh -c 'cat << EOF >> /etc/environment
GTK_IM_MODULE=cedilla
QT_IM_MODULE=cedilla
EOF'
fi

LOCAL_COMPOSE="$HOME/.XCompose"
if [ -f "$LOCAL_COMPOSE" ] && grep -q "dead_acute" "$LOCAL_COMPOSE"; then
    echo "--> [PULADO] Arquivo de composição .XCompose do usuário já configurado."
else
    echo "--> [CONFIGURANDO] Criando mapeamento de acentuação .XCompose para o usuário..."
    cat << 'EOF' > "$LOCAL_COMPOSE"
include "/usr/share/X11/locale/en_US.UTF-8/Compose"
<dead_acute> <C> : "Ç" # LATIN CAPITAL LETTER C WITH CEDILLA
<dead_acute> <c> : "ç" # LATIN SMALL LETTER C WITH CEDILLA
EOF
    chown $USER:$USER "$LOCAL_COMPOSE"
fi

# ------------------------------------------------------------------------------
# 7. REMAPEAMENTO DE TECLAS (ESTILO MAC COMMAND NO WAYLAND) - VERSÃO FORÇADA
# ------------------------------------------------------------------------------
KDE_KEYBOARD_CONFIG="$HOME/.config/kxkbrc"

if [ -f "$KDE_KEYBOARD_CONFIG" ] && grep -q "ctrl:swap_lwin_lctl" "$KDE_KEYBOARD_CONFIG"; then
    echo "--> [PULADO] Mapeamento estilo Mac (Ctrl <-> Windows) já está configurado."
else
    echo "--> [CONFIGURANDO] Forçando inversão de Ctrl Esquerdo e tecla Windows..."

    # Grava direto no arquivo garantindo a sintaxe exata que o KDE espera
    kwriteconfig5 --file kxkbrc --group Layout --key Options "ctrl:swap_lwin_lctl"

    echo "--> Aplicando alterações no gerenciador de janelas..."
    # Força o recarregamento do daemon de teclado do KDE no Wayland
    kapplymousetheme_cli --keyboard || true

    echo "⚠️  Nota: Se o atalho não ativar de imediato, reinicie sua sessão (Log out/Log in)."
fi


# ------------------------------------------------------------------------------
# 8. ATALHOS DE NAVEGAÇÃO DE JANELAS (ESTILO MAC: CMD+TAB E CMD+`)
# ------------------------------------------------------------------------------
KWIN_CONFIG="$HOME/.config/kglobalshortcutsrc"

echo "--> [CONFIGURANDO] Aplicando atalhos estilo Mac para alternar entre janelas..."

# 8.1. Alternar entre aplicativos diferentes (Ctrl + Tab)
# O padrão do KDE é Alt+Tab. Vamos mudar para Ctrl+Tab.
kwriteconfig5 --file kglobalshortcutsrc --group kwin --key "Walk Through Windows" "Ctrl+Tab,Alt+Tab,Alternar entre janelas"

killall kglobalaccel5 || true

kwriteconfig5 --file kglobalshortcutsrc --group kwin --key "Walk Through Windows Alternative" "Ctrl+\`,Ctrl+~,Ctrl+Dead Grave,Alternar entre janelas do mesmo aplicativo"


# ------------------------------------------------------------------------------
# 9. CONFIGURAÇÃO DE PRINT SCREEN AUTOMATIZADO (SPECTACLE)
# ------------------------------------------------------------------------------
echo "--> [CONFIGURANDO] Customizando comportamento do Spectacle e tecla Print..."

# 9.1. Força o Spectacle a copiar para o clipboard (1), fechar após capturar e NÃO salvar arquivo bruto
kwriteconfig5 --file spectaclerc --group General --key "AfterCaptureAction" "1"
kwriteconfig5 --file spectaclerc --group General --key "CopyClipboardCheck" "true"
kwriteconfig5 --file spectaclerc --group General --key "AutoSaveCheck" "false"

# 9.2. Vincula a tecla física de Print Screen do Keychron para abrir direto a seleção retangular
kwriteconfig5 --file kglobalshortcutsrc --group spectacle --key "RectangularRegionLaunch" "Print,Meta+Shift+S,Capturar uma região retangular"


# ------------------------------------------------------------------------------
# REINICIALIZAÇÃO FORÇADA DOS ATALHOS NO WAYLAND
# ------------------------------------------------------------------------------
echo "--> Forçando o Wayland a recarregar o novo mapa de atalhos..."

# Inicializa o daemon de atalhos de volta com as novas configurações gravadas
if command -v kglobalaccel5 &> /dev/null; then
    kstart5 kglobalaccel5 &> /dev/null &
elif command -v kglobalaccel &> /dev/null; then
    kstart kglobalaccel &> /dev/null &
fi

# Avisa o KWin para ler as mudanças de janelas
if command -v qdbus &> /dev/null; then
    qdbus org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.reconfigure || true
    qdbus org.kde.kglobalaccel /component/spectacle org.kde.kglobalaccel.Component.reconfigure || true
fi


echo "===================================================="
echo "  Processo concluído!                               "
echo "  Se algo foi alterado, reinicie a sessão gráfica   "
echo "  para aplicar todas as mudanças perfeitamente.     "
echo "===================================================="
