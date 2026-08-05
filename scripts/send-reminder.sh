#!/usr/bin/env bash
# send-reminder.sh — deliver a reminder message into the LA5 chat session.
# Used by reminder workflows after joining the tailnet.
#
# Delivery semantics: the gateway accepts the message and queues it for the
# target session. If that session is busy (e.g. LA5 mid-task), the HTTP
# connection stays open until processed, so curl may time out — that still
# means DELIVERED. Only a fast connection failure (gateway unreachable) is
# treated as a real error.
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

# Build the JSON payload safely (handles newlines, quotes, unicode in MSG)
PAYLOAD="$(MSG="${MSG}" python3 -c '
import json, os
print(json.dumps({
    "model": "openclaw",
    "messages": [{"role": "user", "content": os.environ["MSG"]}],
}))
')"

echo "sending reminder to gateway ${GATEWAY_HOST}:18789 (session ${SESSION_KEY})"
set +e
OUT="$(curl -sS -m 12 -X POST "http://${GATEWAY_HOST}:18789/v1/chat/completions" \
  -H "Authorization: Bearer ${EC2_GATEWAY_TOKEN}" \
  -H "x-openclaw-session-key: ${SESSION_KEY}" \
  -H "x-openclaw-message-channel: webchat" \
  -H "Content-Type: application/json" \
  -d "${PAYLOAD}" \
  -o /tmp/reminder-out.json -w '%{http_code}' 2>/tmp/reminder-curl.err)"
RC=$?
set -e

if [ "${RC}" -eq 0 ] && [ "${OUT}" = "200" ]; then
  echo "  delivered (HTTP 200)"
elif [ "${RC}" -eq 28 ]; then
  # curl timeout: gateway accepted+queued the message but the target session
  # is busy, so no response within the window. Treat as delivered.
  echo "  delivered (accepted by gateway; session busy, no reply within 12s)"
else
  echo "  FAILED (curl rc=${RC}, http=${OUT})"
  echo "  response body: $(head -c 500 /tmp/reminder-out.json 2>/dev/null)"
  cat /tmp/reminder-curl.err 2>/dev/null | head -c 300
  echo "::error::reminder delivery failed"
  exit 1
fi
