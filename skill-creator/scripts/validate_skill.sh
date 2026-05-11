#!/bin/bash
# validate_skill.sh — lint a skill directory before installing
# Usage: ./validate_skill.sh <path-to-skill-dir>

set -e
DIR="${1:?usage: $0 <skill-dir>}"
[ -d "$DIR" ] || { echo "ERROR: $DIR is not a directory" >&2; exit 1; }

ERRORS=0
WARNINGS=0

err()  { echo "  ✗ ERROR: $*"; ERRORS=$((ERRORS+1)); }
warn() { echo "  ⚠ WARN:  $*"; WARNINGS=$((WARNINGS+1)); }
ok()   { echo "  ✓ OK:    $*"; }

echo "=== Validating skill: $DIR ==="

# 1. SKILL.md exists
[ -f "$DIR/SKILL.md" ] && ok "SKILL.md present" || err "SKILL.md missing"

# 2. YAML frontmatter
if [ -f "$DIR/SKILL.md" ]; then
  if head -1 "$DIR/SKILL.md" | grep -q '^---$'; then
    ok "frontmatter starts with ---"
  else
    err "frontmatter must start with --- on line 1"
  fi

  # Extract name
  NAME=$(awk '/^name:/{print $2; exit}' "$DIR/SKILL.md")
  if [ -z "$NAME" ]; then
    err "missing 'name:' in frontmatter"
  else
    ok "name: $NAME"
    # Folder must match name
    BASENAME=$(basename "$DIR")
    if [ "$BASENAME" = "$NAME" ]; then
      ok "folder name matches frontmatter name"
    else
      err "folder name '$BASENAME' does NOT match frontmatter name '$NAME'  (skill won't load!)"
    fi
  fi

  # description present + length
  DESC=$(awk '/^description:/{ $1=""; print substr($0,2); exit }' "$DIR/SKILL.md")
  if [ -z "$DESC" ]; then
    err "missing 'description:' in frontmatter"
  else
    DLEN=${#DESC}
    if [ "$DLEN" -lt 50 ]; then
      warn "description very short ($DLEN chars) — add more trigger keywords"
    elif [ "$DLEN" -gt 800 ]; then
      warn "description very long ($DLEN chars) — consider trimming"
    else
      ok "description length: $DLEN chars"
    fi

    # Em-dashes in description
    if echo "$DESC" | grep -q '—'; then
      warn "description contains em-dash '—' — replace with '-' for safety"
    fi

    # [[brackets]]
    if echo "$DESC" | grep -q '\[\['; then
      warn "description contains '[[' — could be parsed as template directive"
    fi
  fi
fi

# 3. Hidden backup folders
BACKUPS=$(find "$DIR/.." -maxdepth 1 -name "$(basename $DIR).old.*" -o -name "$(basename $DIR).bak.*" 2>/dev/null | head -3)
if [ -n "$BACKUPS" ]; then
  warn "backup folders with same skill name exist (could cause conflicts):"
  echo "$BACKUPS" | sed 's/^/      /'
fi

# 4. references/ dir
if [ -d "$DIR/references" ]; then
  COUNT=$(find "$DIR/references" -name '*.md' | wc -l)
  ok "references/: $COUNT .md files"
else
  warn "no references/ dir — consider splitting docs into topic files"
fi

# 5. scripts/ dir
if [ -d "$DIR/scripts" ]; then
  COUNT=$(find "$DIR/scripts" -type f | wc -l)
  ok "scripts/: $COUNT files"
  # Check executable
  NON_EXEC=$(find "$DIR/scripts" \( -name '*.sh' -o -name '*.py' \) ! -perm -u+x 2>/dev/null | head -3)
  if [ -n "$NON_EXEC" ]; then
    warn "scripts not executable:"
    echo "$NON_EXEC" | sed 's/^/      /'
    echo "    Fix: chmod +x $DIR/scripts/*.sh $DIR/scripts/*.py"
  fi
fi

# 6. Hardcoded private IPs in references / scripts
HARDCODED=$(grep -rE '(192\.168\.|10\.[0-9]+\.|172\.(1[6-9]|2[0-9]|3[0-1])\.)' "$DIR/references/" "$DIR/scripts/" 2>/dev/null | grep -v 'hosts.md' | head -5)
if [ -n "$HARDCODED" ]; then
  warn "hardcoded private IPs found (consider env-vars):"
  echo "$HARDCODED" | head -3 | sed 's/^/      /'
fi

# 7. Tokens / API-keys
SECRETS=$(grep -rE '(Bearer [A-Za-z0-9]{20,}|sk-[A-Za-z0-9_-]{20,}|api[-_]?key.*[A-Za-z0-9]{20,})' "$DIR" 2>/dev/null | head -3)
if [ -n "$SECRETS" ]; then
  err "possible secrets/tokens in skill files:"
  echo "$SECRETS" | head -3 | sed 's/^/      /'
fi

# 8. Permissions for openclaw
if [ "$(stat -c %U $DIR 2>/dev/null)" != "root" ]; then
  warn "owner is not root — openclaw containers run as root, may not read"
  echo "    Fix: sudo chown -R root:root $DIR"
fi

echo
echo "=== Summary: $ERRORS errors, $WARNINGS warnings ==="
[ "$ERRORS" -eq 0 ] && exit 0 || exit 1
