#!/usr/bin/env bash
# Installs mattpocock/skills as a self-updating plugin in each agent CLI that is present.
# Safe to re-run. A failure in one CLI does not stop the others.
set -uo pipefail

if command -v claude &>/dev/null; then
    echo "  -> Claude Code"
    claude plugin install mattpocock-skills@claude-plugins-official || echo "  !! Claude Code plugin install failed"

    # ~/.claude/settings.json may hold local state, so merge the portable keys instead of stowing it.
    if command -v jq &>/dev/null; then
        mkdir -p "$HOME/.claude"
        settings="$HOME/.claude/settings.json"
        [ -f "$settings" ] || echo '{}' > "$settings"
        tmp=$(mktemp "$settings.XXXXXX")
        if jq '
            .includeCoAuthoredBy = false
            | .attribution = {commit: "", pr: ""}
            | .permissions.defaultMode = "acceptEdits"
        ' "$settings" > "$tmp"; then
            mv -f "$tmp" "$settings"
        else
            rm -f "$tmp"
            echo "  !! Could not update $settings"
        fi
    else
        echo "  !! jq not found; set includeCoAuthoredBy=false in ~/.claude/settings.json manually"
    fi
fi

if command -v codex &>/dev/null; then
    echo "  -> Codex"
    codex plugin marketplace add mattpocock/skills || echo "  !! Codex marketplace add failed"
    codex plugin add mattpocock-skills@mattpocock || echo "  !! Codex plugin add failed"

    # ~/.codex/config.toml holds machine-local state, so set only these top-level keys in place.
    set_toml_top_level() {
        local file="$1" key="$2" value="$3" tmp
        tmp=$(mktemp "$file.XXXXXX")
        # Top-level keys must precede any [table], so insert new ones first.
        if grep -qE "^$key[[:space:]]*=" "$file"; then
            sed -E "s|^$key[[:space:]]*=.*|$key = $value|" "$file" > "$tmp"
        else
            { printf '%s = %s\n' "$key" "$value"; cat "$file"; } > "$tmp"
        fi
        mv -f "$tmp" "$file"
    }
    mkdir -p "$HOME/.codex"
    codex_config="$HOME/.codex/config.toml"
    [ -f "$codex_config" ] || : > "$codex_config"
    set_toml_top_level "$codex_config" approval_policy '"on-request"'
    set_toml_top_level "$codex_config" sandbox_mode '"workspace-write"'
fi

if command -v copilot &>/dev/null; then
    echo "  -> GitHub Copilot CLI"
    copilot plugin marketplace add mattpocock/skills || echo "  !! Copilot marketplace add failed"
    copilot plugin install mattpocock-skills@mattpocock || echo "  !! Copilot plugin install failed"

    # ~/.copilot/settings.json holds machine-local state, so merge the portable keys instead of stowing it.
    if command -v jq &>/dev/null; then
        settings="$HOME/.copilot/settings.json"
        [ -f "$settings" ] || echo '{}' > "$settings"
        tmp=$(mktemp "$settings.XXXXXX")
        if jq '
            .showReasoning = true
            | .defaultPermissionMode = "assisted"
            | .includeCoAuthoredBy = false
            | .footer.showAiUsed = true
            | .footer.showQuota = true
            | .extraKnownMarketplaces.mattpocock = {source: {source: "github", repo: "mattpocock/skills"}, autoUpdate: true}
            | .enabledPlugins["mattpocock-skills@mattpocock"] = true
        ' "$settings" > "$tmp"; then
            mv -f "$tmp" "$settings"
        else
            rm -f "$tmp"
            echo "  !! Could not update $settings"
        fi
    else
        echo "  !! jq not found; merge the Copilot settings into ~/.copilot/settings.json manually"
    fi
fi
