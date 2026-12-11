#!/bin/sh
# Downloads the static-check tools into .tools/ (git-ignored): luau-lsp, selene and stylua, pinned, and Roblox's type
# definitions for each. Run once, and again to update the definitions. npm run check uses them.
set -e
cd "$(dirname "$0")/.."
LUAU_LSP_VERSION=1.70.1
mkdir -p .tools
if [ ! -x .tools/luau-lsp ] || ! .tools/luau-lsp --version 2>/dev/null | grep -q "$LUAU_LSP_VERSION"; then
  case "$(uname -s)" in
    Darwin) asset=luau-lsp-macos.zip ;;
    Linux) asset=luau-lsp-linux-$(uname -m | sed 's/aarch64/arm64/').zip ;;
    *) echo "unsupported OS: $(uname -s)"; exit 1 ;;
  esac
  curl -fsSL -o .tools/luau-lsp.zip "https://github.com/JohnnyMorganz/luau-lsp/releases/download/$LUAU_LSP_VERSION/$asset"
  unzip -o -q .tools/luau-lsp.zip -d .tools
  rm .tools/luau-lsp.zip
  chmod +x .tools/luau-lsp
fi
# Roblox's API as Luau types (with plugin-level members, since builds run in Edit with plugin rights).
curl -fsSL -o .tools/globalTypes.d.luau \
  "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.PluginSecurity.d.luau"
# selene, the Luau linter (unused variables, shadowing, suspicious code), pinned, and Roblox's globals for it.
SELENE_VERSION=0.32.0
if [ ! -x .tools/selene ] || ! .tools/selene --version 2>/dev/null | grep -q "$SELENE_VERSION"; then
  case "$(uname -s)" in
    Darwin) asset=selene-$SELENE_VERSION-macos.zip ;;
    Linux) asset=selene-$SELENE_VERSION-linux.zip ;;
    *) echo "unsupported OS: $(uname -s)"; exit 1 ;;
  esac
  curl -fsSL -o .tools/selene.zip "https://github.com/Kampfkarren/selene/releases/download/$SELENE_VERSION/$asset"
  unzip -o -q .tools/selene.zip -d .tools
  rm .tools/selene.zip
  chmod +x .tools/selene
fi
(cd .tools && ./selene generate-roblox-std >/dev/null)
# StyLua, the formatter tools/stylua.toml configures; npm run check fails on unformatted files, npm run format fixes them.
STYLUA_VERSION=2.6.0
if [ ! -x .tools/stylua ] || ! .tools/stylua --version 2>/dev/null | grep -q "$STYLUA_VERSION"; then
  case "$(uname -s)-$(uname -m)" in
    Darwin-arm64) asset=stylua-macos-aarch64.zip ;;
    Darwin-x86_64) asset=stylua-macos-x86_64.zip ;;
    Linux-x86_64) asset=stylua-linux-x86_64.zip ;;
    Linux-aarch64) asset=stylua-linux-aarch64.zip ;;
    *) echo "unsupported platform: $(uname -s)-$(uname -m)"; exit 1 ;;
  esac
  curl -fsSL -o .tools/stylua.zip "https://github.com/JohnnyMorganz/StyLua/releases/download/v$STYLUA_VERSION/$asset"
  unzip -o -q .tools/stylua.zip -d .tools
  rm .tools/stylua.zip
  chmod +x .tools/stylua
fi
echo "luau-lsp $(.tools/luau-lsp --version), $(.tools/selene --version), $(.tools/stylua --version) and Roblox types in .tools/"
