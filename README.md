# skills

Shared skill library for openclaw, hermes, and paperclip agents.

Single source of truth — all stacks pull from here.

## Format

Each skill is a folder with:
- `SKILL.md` — YAML frontmatter (`name`, `description`) + Markdown body
- `references/*.md` — optional supporting docs
- `scripts/*.py`, `scripts/*.sh` — optional helper scripts

Compatible with **openclaw** and **hermes-agent** without conversion.

## Usage in each stack

### openclaw (red, blue)
```bash
cd /home/walter/red/dotopenclaw/skills
git pull   # or clone if first time
```

### hermes-agent (hermes_anton, hermes_content, ...)
Bind-mount this directory into the container at `/opt/data/skills/openclaw/`.

### paperclip
```bash
paperclipai company-skills import --path ./
```

### open-webui
Skills are imported as native Skills via API. See `scripts/sync-openwebui.sh` (TBD).

## Auto-sync

Each host runs a daily `git pull` cron — Updates here propagate everywhere within 24h.
For immediate sync: `git pull` manually on the affected stack.

## License

MIT — see individual SKILL.md files for skill-specific licenses.
