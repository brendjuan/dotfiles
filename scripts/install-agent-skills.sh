#!/usr/bin/env bash
# Installs mattpocock/skills as a self-updating plugin in each agent CLI that is present.
# Safe to re-run. A failure in one CLI does not stop the others.
set -uo pipefail

if command -v claude &>/dev/null; then
    echo "  -> Claude Code"
    claude plugin install mattpocock-skills@claude-plugins-official || echo "  !! Claude Code plugin install failed"
fi

if command -v codex &>/dev/null; then
    echo "  -> Codex"
    codex plugin marketplace add mattpocock/skills || echo "  !! Codex marketplace add failed"
    codex plugin add mattpocock-skills@mattpocock || echo "  !! Codex plugin add failed"
fi

if command -v copilot &>/dev/null; then
    echo "  -> GitHub Copilot CLI"
    copilot plugin marketplace add mattpocock/skills || echo "  !! Copilot marketplace add failed"
    copilot plugin install mattpocock-skills@mattpocock || echo "  !! Copilot plugin install failed"

    # ~/.copilot/settings.json holds machine-local state, so merge instead of stowing it.
    if command -v jq &>/dev/null; then
        settings="$HOME/.copilot/settings.json"
        [ -f "$settings" ] || echo '{}' > "$settings"
        tmp=$(mktemp "$settings.XXXXXX")
        if jq '.extraKnownMarketplaces.mattpocock = {source: {source: "github", repo: "mattpocock/skills"}, autoUpdate: true}' "$settings" > "$tmp"; then
            mv -f "$tmp" "$settings"
        else
            rm -f "$tmp"
            echo "  !! Could not update $settings"
        fi
    else
        echo "  !! jq not found; add extraKnownMarketplaces.mattpocock to ~/.copilot/settings.json manually"
    fi
fi
