#!/bin/bash
# Install metamcp-admin-mcp for programmatic admin access
# Usage:
#   ./meta_admin_setup.sh                    # install to ~/mcp/metamcp-admin
#   ./meta_admin_setup.sh /custom/path
#
# After install, prints the openclaw.json (or claude_desktop_config.json) snippet to add.

set -e

INSTALL_DIR="${1:-$HOME/mcp/metamcp-admin}"
REPO_URL="https://github.com/danielrosehill/MetaMCP-Admin-MCP.git"

echo "Installing metamcp-admin-mcp to: $INSTALL_DIR"

# 1. Check tools
for cmd in git node npm; do
  command -v $cmd >/dev/null || { echo "ERROR: $cmd not found, install it first" >&2; exit 1; }
done

# 2. Clone or update
if [[ -d "$INSTALL_DIR/.git" ]]; then
  echo "Updating existing repo..."
  git -C "$INSTALL_DIR" pull --ff-only
else
  echo "Cloning repo..."
  mkdir -p "$(dirname "$INSTALL_DIR")"
  git clone "$REPO_URL" "$INSTALL_DIR"
fi

# 3. Install + build
cd "$INSTALL_DIR"
echo "Installing dependencies..."
npm install

if [[ -f "package.json" ]] && grep -q '"build"' package.json; then
  echo "Building..."
  npm run build
fi

# 4. Determine entry point
ENTRY=""
for candidate in dist/index.js build/index.js src/index.js index.js; do
  if [[ -f "$INSTALL_DIR/$candidate" ]]; then
    ENTRY="$INSTALL_DIR/$candidate"
    break
  fi
done

if [[ -z "$ENTRY" ]]; then
  echo "WARN: could not find entry point. Check $INSTALL_DIR manually." >&2
  ENTRY="$INSTALL_DIR/dist/index.js"
fi

# 5. Print config snippet
cat <<EOF

================================================================
metamcp-admin-mcp installed at: $INSTALL_DIR
================================================================

Add this to your MCP-client config:

For openclaw (red, hermes):
  Edit /home/walter/red/dotopenclaw/openclaw.json:

  {
    "mcp.servers": {
      "metamcp-admin": {
        "command": "node",
        "args": ["$ENTRY"],
        "env": {
          "METAMCP_URL": "\${env:META_URL}",
          "METAMCP_SESSION_TOKEN": "\${env:META_SESSION}"
        }
      }
    }
  }

For Claude Desktop (~/Library/Application Support/Claude/claude_desktop_config.json):

  {
    "mcpServers": {
      "metamcp-admin": {
        "command": "node",
        "args": ["$ENTRY"],
        "env": {
          "METAMCP_URL": "http://192.168.80.207:12008",
          "METAMCP_SESSION_TOKEN": "better-auth.session_token=eyJh..."
        }
      }
    }
  }

For Cursor (~/.cursor/mcp.json):

  {
    "mcpServers": {
      "metamcp-admin": {
        "command": "node",
        "args": ["$ENTRY"],
        "env": {
          "METAMCP_URL": "http://192.168.80.207:12008",
          "METAMCP_SESSION_TOKEN": "better-auth.session_token=eyJh..."
        }
      }
    }
  }

Then restart your client.
================================================================
EOF
