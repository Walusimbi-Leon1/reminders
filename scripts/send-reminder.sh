#!/usr/bin/env bash
# send-reminder.sh — deliver a reminder message into the LA5 chat session.
# Used by reminder workflows after joining the tailnet.
#
# Env:
#   MSG                  the reminder text (required)
#   EC2_GATEWAY_TOKEN    gateway auth token (from repo secret)
#   GATEWAY_HOST         default 100.114.90.6 (la5-ec2 tailnet IP)
#   SESSION_KEY          default: Leon's dashboard chat session
set -uo pipefail

MSG="${MSG:-}"
if [ -z "$MSG" ]; then
  echo "::error::MSG is required"
  exit 1
fi

GATEWAY_HOST="${GATEWAY_HOST:-100.114.90.6}"
SESSION_KEY="${SESSION_KEY:-agent:main:dashboard:c0b72d57-22db-430a-be24-3c1b42ef8bf7}"

if [ -z "${EC2_GATEWAY_TOKEN:-}" ]; then
  echo "::error::EC2_GATEWAY_TOKEN secret not set"
  exit 1
fi

echo "sending reminder to gateway ${GATEWAY_HOST}:18789 (session ${SESSION_KEY})"
curl -sS -m 30 -X POST "http://${GATEWAY_HOST}:18789/v1/chat/completions" \
  -H "Authorization: Bearer ${EC2_GATEWAY_TOKEN}" \
  -H "x-openclaw-session-key: ${SESSION_KEY}" \
  -H "x-openclaw-message-channel: webchat" \
  -H "Content-Type: application/json" \
  -d "{\"model\":\"openclaw\",\"messages\":[{\"role\":\"user\",\"content\":\"${MSG}\"}]}" \
  -o /tmp/reminder-out.json -w "  HTTP %{http_code}\n" \
  || { echo "::error::reminder delivery failed (gateway offline?)"; exit 1; }
