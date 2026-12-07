#!/usr/bin/env bash
# ============================================================
#  iniciar_rojo.sh — Inicia o servidor Rojo para o Roblox Studio
# ============================================================

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

# Procurar o binário do rojo em caminhos comuns ou localmente
if [ -x "$DIR/rojo" ]; then
    ROJO_BIN="$DIR/rojo"
elif command -v rojo &> /dev/null; then
    ROJO_BIN="$(command -v rojo)"
else
    for p in "$HOME/.local/bin/rojo" "$HOME/.cargo/bin/rojo" "$HOME/.aftman/bin/rojo" "$HOME/.foreman/bin/rojo" "/snap/bin/rojo"; do
        if [ -x "$p" ]; then
            ROJO_BIN="$p"
            break
        fi
    done
fi

if [ -n "$ROJO_BIN" ]; then
    echo "============================================================"
    echo "  [ROJO] Servidor Rojo a iniciar..."
    echo "  Executável: $ROJO_BIN"
    echo "  Localização: $DIR"
    echo "  Versão: $("$ROJO_BIN" --version)"
    echo "  Porta: 34872"
    echo "============================================================"
    echo "-> No Roblox Studio: Abre o plugin Rojo e clica em 'Connect'!"
    echo "------------------------------------------------------------"
    exec "$ROJO_BIN" serve default.project.json
else
    echo "============================================================"
    echo "  [AVISO] O comando 'rojo' não foi encontrado no PATH."
    echo "============================================================"
    echo "Tens 2 formas fáceis de ligar o Rojo:"
    echo ""
    echo "1. Se usas a extensão Rojo no VS Code / Antigravity IDE:"
    echo "   - Clica no botão 'Rojo' na barra de estado inferior (canto inferior direito)"
    echo "   - Ou pressiona Ctrl+Shift+P -> 'Rojo: Start Server'"
    echo "   (A extensão já usa o default.project.json que criei na raiz!)"
    echo ""
    echo "2. Para instalar o Rojo no terminal Linux:"
    echo "   - Se tens cargo (Rust): cargo install rojo --version 7.4.4"
    echo "   - Se tens aftman: aftman add rojo-rbx/rojo@7.4.4"
    echo "   - Ou descarrega o binário oficial em:"
    echo "     https://github.com/rojo-rbx/rojo/releases"
    echo "============================================================"
    exit 1
fi
