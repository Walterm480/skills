---
name: manus-strategist
description: "Use Manus AI as strategic brain for planning, analysis, and project strategy. Triggers on: plan project, create strategy, analyze task, prioritize, roadmap, strategic planning, project plan, break down project, what should I focus on, weekly plan, Manus. Delegates complex thinking to Manus, then executes locally."
version: 1.0.0
metadata:
openclaw:
emoji: "🧠"
requires:
bins:
- curl
env:
- MANUS_API_KEY
primaryEnv: MANUS_API_KEY
Manus Strategist
Delegate strategic thinking and planning to Manus AI. Use Manus as the brain, OpenClaw as the hands. Manus plans — you execute.
When to Use
User asks to plan a project, create a strategy, or analyze priorities
Complex multi-step tasks that need breaking down
Weekly/monthly planning
Project roadmaps and task prioritization
Any request where "think first, then act" is better than jumping in
When NOT to Use
Simple questions that the local LLM can answer
Direct execution tasks (file creation, sending messages, etc.)
Tasks that don't need strategic planning
Credit Management
CRITICAL: Manus credits are expensive. Every task costs credits. Follow these rules:
Before EVERY Manus API call, check the daily credit usage log.
Default daily limit: 500 credits. Do NOT exceed this.
Log every API call with estimated credits.
If approaching the limit, WARN the user and ask before proceeding.
Prefer `taskMode: "chat"` for simple questions (cheaper).
Use `taskMode: "agent"` only for complex planning that truly needs it.
Use `agentProfile: "speed"` unless the user explicitly asks for deep analysis.
Credit log location: `/root/.openclaw/manus-credits.json`
Setup
Initialize the credit tracker on first use:
```python
#!/usr/bin/env python3
import os, json
from datetime import date

CREDIT_FILE = os.path.expanduser("~/.openclaw/manus-credits.json")

if not os.path.exists(CREDIT_FILE):
    data = {
        "daily_limit": 500,
        "total_spent": 0,
        "days": {}
    }
    with open(CREDIT_FILE, "w") as f:
        json.dump(data, f, indent=2)
    print("✅ Manus credit tracker initialized (daily limit: 500)")
else:
    with open(CREDIT_FILE, "r") as f:
        data = json.load(f)
    today = date.today().isoformat()
    today_spent = data.get("days", {}).get(today, {}).get("credits", 0)
    print(f"📊 Today's Manus usage: {today_spent}/{data['daily_limit']} credits")
```
Workflows
1. Strategic Planning Request
When the user asks to plan something, break it down, or create a strategy:
STEP 1 — Check credit budget:
```bash
python3 -c "
import json, os
from datetime import date
f = os.path.expanduser('~/.openclaw/manus-credits.json')
d = json.load(open(f))
today = date.today().isoformat()
spent = d.get('days',{}).get(today,{}).get('credits',0)
limit = d.get('daily_limit',500)
print(f'BUDGET: {spent}/{limit} credits used today. Remaining: {limit-spent}')
if spent >= limit:
    print('BLOCKED: Daily credit limit reached. Ask user to increase or wait.')
"
```
If BLOCKED, tell the user: "Manus credit limit for heute erreicht. Soll ich das Limit erhöhen oder soll ich es morgen machen?"
STEP 2 — Send to Manus API:
```bash
curl -s -X POST "https://api.manus.im/v1/tasks" \
  -H "Authorization: Bearer $MANUS_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "prompt": "REPLACE_WITH_USER_REQUEST",
    "taskMode": "agent",
    "agentProfile": "speed"
  }'
```
The response contains a `task_id`. Save it.
STEP 3 — Poll for results:
```bash
curl -s "https://api.manus.im/v1/tasks/TASK_ID" \
  -H "Authorization: Bearer $MANUS_API_KEY"
```
Poll every 10 seconds until `status` is `completed` or `failed`. Timeout after 5 minutes.
STEP 4 — Log credits:
```python
#!/usr/bin/env python3
import json, os
from datetime import date, datetime

CREDIT_FILE = os.path.expanduser("~/.openclaw/manus-credits.json")
data = json.load(open(CREDIT_FILE))

today = date.today().isoformat()
if today not in data.get("days", {}):
    data.setdefault("days", {})[today] = {"credits": 0, "calls": []}

# Estimate: chat=50, agent/speed=150, agent/quality=300
estimated_credits = 150  # REPLACE with actual if API returns credit usage
data["days"][today]["credits"] += estimated_credits
data["days"][today]["calls"].append({
    "time": datetime.now().isoformat(),
    "type": "agent/speed",
    "estimated_credits": estimated_credits,
    "task_summary": "REPLACE_WITH_SUMMARY"
})
data["total_spent"] += estimated_credits

with open(CREDIT_FILE, "w") as f:
    json.dump(data, f, indent=2)

print(f"💰 Logged {estimated_credits} credits. Today total: {data['days'][today]['credits']}/{data['daily_limit']}")
```
STEP 5 — Parse Manus response and present to user:
Format the strategy as a clear action plan. Then ask: "Soll ich mit der Umsetzung beginnen?"
If yes, start executing tasks locally (create files, set reminders, send messages, etc.)
2. Quick Strategic Question (Chat Mode — Cheaper)
When the user asks a simple strategic question (not a full project plan):
```bash
curl -s -X POST "https://api.manus.im/v1/tasks" \
  -H "Authorization: Bearer $MANUS_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "prompt": "REPLACE_WITH_QUESTION",
    "taskMode": "chat"
  }'
```
Log with estimated 50 credits instead of 150.
3. Check Manus Credit Usage
When the user asks "how much Manus credits did I use?", "Manus budget", or "credit status":
```python
#!/usr/bin/env python3
import json, os
from datetime import date, timedelta

CREDIT_FILE = os.path.expanduser("~/.openclaw/manus-credits.json")
data = json.load(open(CREDIT_FILE))

today = date.today().isoformat()
today_data = data.get("days", {}).get(today, {"credits": 0, "calls": []})

print("🧠 Manus AI Credit Report")
print("=" * 40)
print(f"Today:       {today_data['credits']}/{data['daily_limit']} credits")
print(f"All time:    {data['total_spent']} credits")
print(f"Calls today: {len(today_data.get('calls', []))}")

# Last 7 days
print("\nLast 7 days:")
for i in range(7):
    d = (date.today() - timedelta(days=i)).isoformat()
    day_data = data.get("days", {}).get(d, {"credits": 0})
    bar = "█" * (day_data["credits"] // 50)
    print(f"  {d}: {day_data['credits']:>4} credits {bar}")
```
4. Change Daily Credit Limit
When the user says "set Manus limit to X", "increase Manus budget":
```python
#!/usr/bin/env python3
import json, os

CREDIT_FILE = os.path.expanduser("~/.openclaw/manus-credits.json")
data = json.load(open(CREDIT_FILE))

new_limit = 1000  # REPLACE with user's requested limit
data["daily_limit"] = new_limit

with open(CREDIT_FILE, "w") as f:
    json.dump(data, f, indent=2)

print(f"✅ Daily Manus credit limit set to {new_limit}")
```
5. Strategy → Execution Pipeline
This is the core workflow. When Manus returns a plan:
Parse the plan into individual actionable tasks.
For each task, determine if it can be done locally:
File creation → do it locally with the local LLM
Calendar entry → use MCP/API if available
Email → use MCP/API if available
Research → use local LLM + RAG knowledge base
Complex analysis → send back to Manus (costs credits!)
Execute local tasks immediately.
Report progress back to the user.
Ask before sending anything back to Manus (costs credits).
IMPORTANT: Always prefer local execution over Manus. Only use Manus for:
Initial strategic planning
Complex analysis the local 3B model cannot handle
Tasks that specifically require Manus capabilities (web research, multi-tool orchestration)
6. Heartbeat Integration
Add to HEARTBEAT.md for weekly planning:
```
- [ ] Every Monday 8:00: Ask Manus to review my week's tasks and create a prioritized plan. Use agent/speed mode. Present the plan to me via Telegram.
```
Response Format
When presenting Manus strategy to the user, format as:
```
🧠 Manus Strategy Report
========================

📋 Ziel: [What was asked]

🎯 Empfohlene Schritte:
1. [Task 1] — [Priority: Hoch/Mittel/Niedrig]
2. [Task 2] — [Priority]
3. [Task 3] — [Priority]

⏱️ Geschätzter Aufwand: [Time estimate]
💰 Manus Credits verwendet: [X credits]

Soll ich mit der Umsetzung beginnen?
```
Guardrails
NEVER send sensitive data (passwords, financial details, personal health info) to Manus.
ALWAYS check credit budget before making an API call.
ALWAYS log every API call with timestamp and estimated credits.
ALWAYS ask the user before exceeding the daily credit limit.
PREFER local LLM execution over Manus for simple tasks.
NEVER call Manus in a loop or retry more than 2 times.
If Manus API returns an error, fall back to local LLM and tell the user.
Maximum 10 Manus API calls per day unless the user explicitly increases the limit.
