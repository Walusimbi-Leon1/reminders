# reminders
<<<<<<< HEAD
Cron-style reminders for LA5 via GitHub Actions + OpenClaw gateway. Each workflow = one recurring reminder delivered to the chat.
=======

**Cron-style reminders for LA5, powered by GitHub Actions.**

This repo is the scheduler for reminders. Each workflow file is one recurring
reminder: on its schedule, GitHub spins up a free runner, joins the Tailscale
network, and posts a chat message to the OpenClaw gateway — which delivers it
straight into Leon's chat session (the same chat we talk in).

No EC2 resources are used. Runs on GitHub's free public-repo minutes.

## How it works

```
GitHub Actions (schedule)  →  Tailscale (join tailnet)  →  gateway poke script
     →  POST /v1/chat/completions (x-openclaw-session-key)  →  message lands
     →  in the LA5 chat session → LA5 acts on it
```

## Active reminders

| Workflow | Schedule | What it does |
|----------|----------|--------------|
| `youwatcher-build.yml` | every 10 min | Check the youwatcher Windows build; if done, proceed with release |

## Adding a reminder

1. Copy `.github/workflows/youwatcher-build.yml` to a new file.
2. Change the `schedule` (GitHub cron, UTC) and the `MSG` in the `run` step.
3. Commit + push. The reminder is now live.

Message format tip: write the reminder as an instruction to LA5 (it is read in
the chat session): state what to check, what to do, and when to stay quiet.

## Secrets required (set in repo settings → Actions → secrets)

- `TS_AUTHKEY` — Tailscale auth key (lets the runner join the tailnet to reach
  the gateway at its tailnet IP).
- `EC2_GATEWAY_TOKEN` — OpenClaw gateway auth token.

## Sending a message manually (from any machine)

```bash
curl -s -X POST http://100.114.90.6:18789/v1/chat/completions \
  -H "Authorization: Bearer $EC2_GATEWAY_TOKEN" \
  -H "x-openclaw-session-key: agent:main:dashboard:c0b72d57-22db-430a-be24-3c1b42ef8bf7" \
  -H "x-openclaw-message-channel: webchat" \
  -H "Content-Type: application/json" \
  -d '{"model":"openclaw","messages":[{"role":"user","content":"your reminder text"}]}'
```

The session key above is Leon's dashboard chat; other sessions can be targeted
by changing the key (see `scripts/send-reminder.sh`).
>>>>>>> 9a29a0e (Add reminders hub: send-reminder script + youwatcher build reminder workflow)
