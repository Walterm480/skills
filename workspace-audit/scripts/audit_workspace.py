#!/usr/bin/env python3
"""
workspace-audit: scan an openclaw workspace for stale references.

Usage:
  audit_workspace.py [--workspace PATH] [--fix] [--json] [--http-probe]

Defaults:
  workspace = $HOME/.openclaw/workspace
  no --fix  -> dry-run, report only

Patterns are merged from DEFAULT_STALE_PATTERNS + ~/.openclaw/workspace/.workspace-audit-config.json
"""
from __future__ import annotations
import argparse, json, os, re, sys, time
from pathlib import Path

# ============== DEFAULT PATTERNS ==============
DEFAULT_STALE_PATTERNS = {
    "ip_addresses": {
        # old -> hint about the new/correct host
        "192.168.80.102": "old HA host -> 192.168.80.200:8123 (container on rog)",
        "192.168.80.109": "llm2 — verify if still exists",
        "192.168.80.112": "old ROG host -> 192.168.80.200",
        "192.168.80.118": "old llm host -> 192.168.80.205",
        "192.168.80.220": "old 'Proxmox' — not reachable, verify",
        "192.168.8.118":  "typo/very-old: missing the 80 in IP -> 192.168.80.205",
    },
    "models": {
        "nemotron-49b": "Nemotron 49B not running anymore",
        "nemotron":     "Nemotron not running anymore",
        "gemma-4-31B":  "never existed in current LiteLLM (local-deep alias)",
        "local-deep/":  "never existed (gemma-4-31B path)",
        "qwen-2.5-7b":  "old Qwen, replaced by qwen-3.6-claude-local",
        "anthropic/claude-opus-4-6": "use 'claude-opus-cc' alias via litellm/claude-proxy",
    },
    "containers": {
        "chatterbox":   "deleted 2026-05-09 (disk cleanup)",
        "firmasp":      "deleted 2026-05-09",
        "firmaSP":      "deleted 2026-05-09",
    },
    "credentials_regex": [
        # (pattern, hint)
        (r"\bpass(word)?\s*[:=]\s*\S+",                        "exposed password literal"),
        (r"\bwalterrog\b",                                     "exposed rog SSH password"),
        (r"\bwalteristda\b",                                   "exposed llm SSH password"),
        (r"\bsk-proj-[A-Za-z0-9_-]{20,}",                      "OpenAI API key in plaintext"),
        (r"\bsk_mt_[a-f0-9]{40,}",                             "MetaMCP API key in plaintext"),
        (r"\beyJ[A-Za-z0-9_-]{20,}\.eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}", "JWT in plaintext"),
        (r"\bxoxb-[0-9]{10,}-[0-9]{10,}",                      "Slack bot token"),
        (r"\bghp_[A-Za-z0-9]{36}",                             "GitHub PAT"),
        (r"\bhf_[A-Za-z0-9]{30,}",                             "HuggingFace token"),
    ],
}

# ============== UTILS ==============
def load_user_config(workspace: Path) -> dict:
    cfg_path = workspace / ".workspace-audit-config.json"
    if not cfg_path.exists():
        return {}
    try:
        return json.loads(cfg_path.read_text(encoding="utf-8"))
    except Exception as e:
        print(f"warn: could not parse {cfg_path}: {e}", file=sys.stderr)
        return {}

def merge_patterns(defaults: dict, user: dict) -> dict:
    out = {k: dict(v) if isinstance(v, dict) else list(v) for k, v in defaults.items()}
    for k, v in user.items():
        if k in out and isinstance(out[k], dict) and isinstance(v, dict):
            out[k].update(v)
        elif k in out and isinstance(out[k], list) and isinstance(v, list):
            out[k].extend(v)
        else:
            out[k] = v
    return out

def iter_md_files(root: Path):
    for p in root.rglob("*.md"):
        # skip common noise
        parts = set(p.parts)
        if parts & {"node_modules", ".git", ".venv", "__pycache__", "dist", "build"}:
            continue
        # skip self-backups
        if p.name.startswith("."):  # hidden
            continue
        yield p

def severity_for(category: str) -> str:
    return "HIGH" if category in ("credentials", "missing_path") else "MEDIUM"

def find_in_text(text: str, patterns: dict, file: Path):
    findings = []
    lines = text.splitlines()

    for category_key, severity_label in [
        ("ip_addresses", "ip"),
        ("models", "model"),
        ("containers", "container"),
    ]:
        for needle, hint in patterns.get(category_key, {}).items():
            for i, line in enumerate(lines, 1):
                if needle in line:
                    findings.append({
                        "file": str(file),
                        "line": i,
                        "severity": "MEDIUM",
                        "category": severity_label,
                        "match": needle,
                        "hint": hint,
                        "context": line.strip()[:150],
                    })

    # credentials regex
    for rx, hint in patterns.get("credentials_regex", []):
        try:
            cre = re.compile(rx)
        except re.error:
            continue
        for i, line in enumerate(lines, 1):
            m = cre.search(line)
            if m:
                # avoid match on env-var refs like ${env:FOO} or quoted env names
                low = line.lower()
                if "${env:" in line or "siehe `.env`" in low or "env_file" in low or "siehe .env" in low:
                    continue
                findings.append({
                    "file": str(file),
                    "line": i,
                    "severity": "HIGH",
                    "category": "credentials",
                    "match": m.group(0)[:60],
                    "hint": hint,
                    "context": line.strip()[:150],
                })

    return findings

def find_missing_paths(text: str, file: Path):
    findings = []
    # match unix absolute paths in /root/.openclaw/... etc.
    rx = re.compile(r"`?(/(?:root|home|opt|var|etc)/[A-Za-z0-9_./\-]+)`?")
    seen = set()
    for i, line in enumerate(text.splitlines(), 1):
        for m in rx.finditer(line):
            path_str = m.group(1)
            # ignore code-block style refs we can't verify
            if path_str in seen:
                continue
            seen.add(path_str)
            # skip refs that are URL fragments / inside URLs
            if "://" in line[:m.start()]:
                continue
            # only check obviously file-like paths (with extension or dir-like)
            if not (path_str.endswith("/") or "." in path_str.rsplit("/",1)[-1]):
                # but allow trailing-slashless dirs that contain known segments
                if not any(seg in path_str for seg in (".openclaw","workspace","skills","scripts")):
                    continue
            try:
                if not Path(path_str).exists():
                    findings.append({
                        "file": str(file),
                        "line": i,
                        "severity": "HIGH",
                        "category": "missing_path",
                        "match": path_str,
                        "hint": "referenced path does not exist on this host",
                        "context": line.strip()[:150],
                    })
            except OSError:
                pass
    return findings

# ============== MAIN ==============
def main():
    ap = argparse.ArgumentParser(description="openclaw workspace audit")
    ap.add_argument("--workspace", default=os.path.expanduser("~/.openclaw/workspace"),
                    help="path to workspace root (default: ~/.openclaw/workspace)")
    ap.add_argument("--fix", action="store_true", help="interactive fix mode")
    ap.add_argument("--json", action="store_true", help="emit JSON instead of human report")
    ap.add_argument("--check-paths", action="store_true",
                    help="also check whether referenced filesystem paths exist")
    args = ap.parse_args()

    ws = Path(args.workspace).expanduser().resolve()
    if not ws.exists():
        print(f"error: workspace not found: {ws}", file=sys.stderr)
        sys.exit(2)

    user_cfg = load_user_config(ws)
    patterns = merge_patterns(DEFAULT_STALE_PATTERNS, user_cfg)

    files = list(iter_md_files(ws))
    findings = []
    for f in files:
        try:
            text = f.read_text(encoding="utf-8", errors="replace")
        except Exception:
            continue
        findings.extend(find_in_text(text, patterns, f))
        if args.check_paths:
            findings.extend(find_missing_paths(text, f))

    summary = {"HIGH": 0, "MEDIUM": 0}
    for finding in findings:
        summary[finding["severity"]] = summary.get(finding["severity"], 0) + 1
    summary["files_scanned"] = len(files)
    summary["files_clean"] = len(files) - len({f["file"] for f in findings})

    if args.json:
        print(json.dumps({"workspace": str(ws), "findings": findings, "summary": summary}, indent=2))
        return

    # human report
    print(f"================ workspace-audit ================")
    print(f"Workspace: {ws}")
    print(f"Files scanned: {len(files)}\n")

    by_sev = {"HIGH": [], "MEDIUM": []}
    for finding in findings:
        by_sev.setdefault(finding["severity"], []).append(finding)

    if by_sev["HIGH"]:
        print(f"🔴 HIGH ({len(by_sev['HIGH'])} findings)")
        for f in by_sev["HIGH"]:
            rel = os.path.relpath(f["file"], str(ws))
            print(f"  {rel}:{f['line']:<4} [{f['category']:<11}] '{f['match']}' — {f['hint']}")
        print()
    if by_sev["MEDIUM"]:
        print(f"🟡 MEDIUM ({len(by_sev['MEDIUM'])} findings)")
        for f in by_sev["MEDIUM"]:
            rel = os.path.relpath(f["file"], str(ws))
            print(f"  {rel}:{f['line']:<4} [{f['category']:<11}] '{f['match']}' — {f['hint']}")
        print()
    print(f"🟢 {summary['files_clean']} of {summary['files_scanned']} files clean")
    print(f"================")

    if args.fix and findings:
        print("\nFix mode is interactive. Each finding asks for action:")
        print("  [r] replace match with suggested value (when applicable)")
        print("  [d] delete the entire line")
        print("  [s] skip this finding")
        print("  [q] quit fix mode\n")

        # group by file for fewer file-rewrites
        by_file = {}
        for f in findings:
            by_file.setdefault(f["file"], []).append(f)

        for file_path, items in by_file.items():
            try:
                lines = Path(file_path).read_text(encoding="utf-8").splitlines()
            except Exception as e:
                print(f"skip {file_path}: {e}")
                continue
            modified = False
            # process in reverse-line order so line numbers stay valid
            items.sort(key=lambda x: -x["line"])
            for item in items:
                idx = item["line"] - 1
                if idx >= len(lines):
                    continue
                print(f"\n{file_path}:{item['line']}")
                print(f"  category: {item['category']}  severity: {item['severity']}")
                print(f"  hint: {item['hint']}")
                print(f"  context: {lines[idx].strip()[:200]}")
                action = input(f"  match: {item['match']!r}  [r/d/s/q]? ").strip().lower()
                if action == "q":
                    break
                if action == "d":
                    del lines[idx]
                    modified = True
                elif action == "r":
                    repl = input("  replacement: ").strip()
                    lines[idx] = lines[idx].replace(item["match"], repl)
                    modified = True
                # else skip
            if modified:
                ts = int(time.time())
                bak = f"{file_path}.bak.{ts}"
                Path(file_path).rename(bak)
                Path(file_path).write_text("\n".join(lines) + "\n", encoding="utf-8")
                print(f"  -> saved (backup: {bak})")

if __name__ == "__main__":
    main()
