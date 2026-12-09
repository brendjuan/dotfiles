#!/usr/bin/env python3
import asyncio
import json
import math
import os
import shutil
from contextlib import asynccontextmanager
from dataclasses import dataclass
from datetime import datetime, timezone
from html import escape
from pathlib import Path


@dataclass
class Quota:
    label: str
    remaining: float
    reset: str | None = None
    amount: str | None = None

    def describe(self):
        line = f"{self.label}: {self.remaining:.0f}% left"
        if self.amount:
            line += f" ({self.amount})"
        if self.reset:
            line += f" · resets {self.reset}"
        return line


class UsageUnavailable(Exception):
    pass


class NotAuthenticated(UsageUnavailable):
    pass


USAGE_ERRORS = (UsageUnavailable, OSError, ValueError, KeyError, TypeError, asyncio.IncompleteReadError)


def cli_path(name):
    local = Path.home() / ".local/bin" / name
    path = shutil.which(name) or shutil.which(str(local))
    if path is None:
        raise UsageUnavailable(f"Install the {name} CLI.")
    return path


async def reply(process, request_id, *, framed):
    while line := await process.stdout.readline():
        if framed:
            length = None
            while line.strip():
                name, _, value = line.partition(b":")
                if name.lower() == b"content-length":
                    length = int(value)
                line = await process.stdout.readline()
            if length is None:
                raise UsageUnavailable("Unexpected response from the CLI.")
            line = await process.stdout.readexactly(length)
        message = json.loads(line)
        if message.get("id") != request_id:
            continue
        if error := message.get("error"):
            detail = error.get("message", "").lower()
            if any(word in detail for word in ("not authenticated", "not logged in", "401")):
                raise NotAuthenticated
            if any(word in detail for word in ("chatgpt authentication", "chatgpt login")):
                raise UsageUnavailable("Sign in to Codex with ChatGPT to see your quota.")
            raise UsageUnavailable("The CLI could not retrieve quota.")
        return message["result"]
    raise UsageUnavailable("The CLI closed before returning quota.")


async def send(process, messages, *, framed):
    for message in messages:
        payload = json.dumps(message).encode()
        if framed:
            header = f"Content-Length: {len(payload)}\r\n\r\n".encode()
            process.stdin.write(header + payload)
        else:
            process.stdin.write(payload + b"\n")
    await process.stdin.drain()


async def request(process, request_id, method, *, framed=False, params=None):
    message = {"id": request_id, "method": method, "params": params or {}}
    if framed:
        message["jsonrpc"] = "2.0"
    await send(process, [message], framed=framed)
    return await asyncio.wait_for(reply(process, request_id, framed=framed), 8)


@asynccontextmanager
async def quota_process(command):
    process = await asyncio.create_subprocess_exec(
        cli_path(command[0]), *command[1:], cwd=Path.home(),
        stdin=asyncio.subprocess.PIPE, stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.DEVNULL,
    )
    try:
        yield process
    finally:
        process.stdin.close()
        try:
            process.terminate()
            await asyncio.wait_for(process.wait(), 1)
        except ProcessLookupError:
            await process.wait()
        except TimeoutError:
            process.kill()
            await process.wait()


def bounded_percent(value):
    if isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value):
        return min(100, max(0, value))
    return None


def reset_label(value):
    try:
        if isinstance(value, str):
            if len(value) == 10:
                return datetime.fromisoformat(value).strftime("%a %b %d")
            when = datetime.fromisoformat(value.replace("Z", "+00:00"))
        elif isinstance(value, (int, float)) and value > 0:
            when = datetime.fromtimestamp(value).astimezone()
        else:
            return None
        return when.astimezone().strftime("%a %b %d %H:%M %Z")
    except (ValueError, OverflowError, OSError):
        return None


def window_label(minutes, fallback):
    if isinstance(minutes, int) and minutes > 0:
        for size, unit in ((1440, "d"), (60, "h"), (1, "m")):
            if minutes % size == 0:
                return f"{minutes // size}{unit} window"
    return fallback


async def codex_quotas():
    async with quota_process(("codex", "app-server")) as process:
        await request(process, 1, "initialize", params={
            "clientInfo": {"name": "waybar-ai-usage", "version": "1.0"},
        })
        await send(process, [{"method": "initialized"}], framed=False)
        account = await request(process, 2, "account/read", params={"refreshToken": False})
        if not account.get("account"):
            return None
        return await read_quota(codex_windows(process))


async def codex_windows(process):
    result = await request(process, 3, "account/rateLimits/read")
    buckets = result.get("rateLimitsByLimitId") or {}
    bucket = buckets.get("codex") or result.get("rateLimits") or {}
    quotas = []
    for key in ("primary", "secondary"):
        window = bucket.get(key) or {}
        used = bounded_percent(window.get("usedPercent"))
        if used is not None:
            quotas.append(Quota(
                window_label(window.get("windowDurationMins"), key.title()),
                100 - used, reset_label(window.get("resetsAt")),
            ))
    return quotas


async def github_api(*args):
    process = await asyncio.create_subprocess_exec(
        cli_path("gh"), "api", "--hostname", "github.com", *args,
        stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.DEVNULL,
        stdin=asyncio.subprocess.DEVNULL,
    )
    try:
        output, _ = await process.communicate()
    finally:
        if process.returncode is None:
            process.kill()
            await process.wait()
    if process.returncode:
        raise UsageUnavailable("GitHub billing report unavailable. Check GitHub CLI auth and Plan read access.")
    return output.decode().strip()


async def copilot_credit_quota(allowance):
    try:
        allowance = float(allowance)
        if allowance <= 0 or not math.isfinite(allowance):
            raise ValueError
    except ValueError:
        raise UsageUnavailable("Set COPILOT_AI_CREDIT_ALLOWANCE to your monthly included credits.") from None

    now = datetime.now(timezone.utc)
    login = await github_api("user", "--jq", ".login")
    quantities = await github_api(
        "--paginate", "--jq", '.usageItems[] | select(.unitType == "ai-credits") | .grossQuantity',
        f"users/{login}/settings/billing/ai_credit/usage?year={now.year}&month={now.month}",
    )
    used = sum(map(float, quantities.splitlines()))
    resets = datetime(now.year + (now.month == 12), now.month % 12 + 1, 1, tzinfo=timezone.utc)
    return [Quota(
        "Monthly AI credits", max(0, 100 * (1 - used / allowance)),
        reset_label(resets.isoformat()), f"{used:,.2f} of {allowance:,.0f} used",
    )]


async def copilot_quotas():
    async with quota_process((
        "copilot", "--headless", "--stdio", "--no-auto-update",
        "--disable-client-telemetry", "--log-level", "none",
    )) as process:
        account = await request(process, 1, "auth.getStatus", framed=True)
        if account.get("isAuthenticated") is not True:
            return None
        if allowance := os.environ.get("COPILOT_AI_CREDIT_ALLOWANCE"):
            return await read_quota(copilot_credit_quota(allowance))
        return await read_quota(copilot_snapshots(process))


async def copilot_snapshots(process):
    result = await request(process, 2, "account.getQuota", framed=True)
    snapshots = result.get("quotaSnapshots") or {}
    quotas = []
    for key, label in (
        ("premium_interactions", "Premium interactions"),
        ("chat", "Chat"),
        ("completions", "Completions"),
    ):
        snapshot = snapshots.get(key) or {}
        entitlement = snapshot.get("entitlementRequests")
        if snapshot.get("isUnlimitedEntitlement") or entitlement in (-1, 0):
            continue
        remaining = bounded_percent(snapshot.get("remainingPercentage"))
        if remaining is not None:
            quotas.append(Quota(label, remaining, reset_label(snapshot.get("resetDate"))))
    return quotas


async def read_quota(quotas_request):
    try:
        quotas = await asyncio.wait_for(quotas_request, 10)
        if quotas:
            return quotas, None
        return [], "No metered quota reported. See the usage dashboard."
    except NotAuthenticated:
        return None
    except UsageUnavailable as error:
        return [], str(error)
    except TimeoutError:
        return [], "Quota request timed out."
    except USAGE_ERRORS:
        return [], "Quota data unavailable."


async def read_usage(get_quotas):
    try:
        return await get_quotas()
    except USAGE_ERRORS:
        return None


async def main():
    codex, copilot = await asyncio.gather(read_usage(codex_quotas), read_usage(copilot_quotas))
    segments, details, percentages, actions = [], [], [], []
    for name, usage, button in (("Codex", codex, "Left"), ("Copilot", copilot, "Right")):
        if usage is None:
            continue
        quotas, error = usage
        actions.append(f"{button} click opens {name} usage")
        if quotas:
            remaining = min(quota.remaining for quota in quotas) if name == "Codex" else quotas[0].remaining
            percentages.append(remaining)
            segments.append(f"{name} {remaining:.0f}%")
        else:
            segments.append(f"{name} —")
        lines = [quota.describe() for quota in quotas] if quotas else [error]
        details.append(f"<b>{name}</b>\n" + "\n".join(escape(line) for line in lines))
    if actions:
        details.append("\n".join(actions))
    lowest = min(percentages, default=100)
    css_class = "unavailable" if not percentages else "normal"
    if lowest <= 10:
        css_class = "critical"
    elif lowest <= 25:
        css_class = "warning"
    print(json.dumps({"text": " · ".join(segments), "tooltip": "\n\n".join(details), "class": css_class}))


if __name__ == "__main__":
    asyncio.run(main())
