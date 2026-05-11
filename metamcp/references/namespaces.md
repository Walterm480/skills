# Namespaces in MetaMCP

Namespaces gruppieren mehrere MCP-Server logisch und exponieren sie EINHEITLICH ueber EINEN Endpoint.

## Was Namespaces machen

1. **Tool-Aggregation** — alle Tools aller Server im Namespace sind gemeinsam verfuegbar
2. **Tool-Prefixing** — automatisch `{ServerName}__{toolName}`, vermeidet Konflikte
3. **Tool-Toggling** — einzelne Tools innerhalb eines Servers im Namespace aktivieren/deaktivieren
4. **Middleware** — Filter, Transformer, Logger pro Namespace
5. **Resources/Prompts-Aggregation** — gleiches gilt fuer MCP-Resources und -Prompts

## Tool-Prefixing — wie es aussieht

Server `filesystem` mit Tool `read_file` → im Namespace heisst es `filesystem__read_file`

```
Namespace "dev-tools":
├─ filesystem (server) →  filesystem__read_file
│                         filesystem__write_file
│                         filesystem__list_directory
├─ git-helper (server) →  git-helper__git_status
│                         git-helper__git_log
│                         git-helper__git_commit
└─ shell-mcp (server)  →  shell-mcp__execute
```

Der MCP-Client (z.B. Cursor) sieht NUR die prefixed-Tools — keine Server-Namen.

## Namespace anlegen

UI: **Namespaces → Create Namespace**

| Feld | Wert |
|------|------|
| Name | `dev-tools` |
| Description | "Filesystem + Git + Shell fuer Dev" |
| Servers | Multi-Select aus existierenden MCP-Servern |
| Access Scope | `private` / `public` |

## Tool-Toggling

Wenn ein Server 50 Tools hat, der Endpoint aber nur 5 brauchen soll:

1. **Namespaces → <name> → Tools**
2. Liste aller Tools aller eingebundenen Server
3. Toggle einzelne Tools off (Status: `inactive`)
4. **Wichtig**: Tools muessen mit Middleware **"Filter inactive tools"** rausgefiltert werden, sonst sieht der Client sie noch (siehe unten)

## Middleware in Namespaces

Pro Namespace pluggable. Built-in:

### Filter inactive tools
- Entfernt deaktivierte Tools aus dem List-Tools-Response
- Wichtig fuer LLM-Context-Optimierung (kleinere Tool-Liste = bessere LLM-Performance)
- Aktivieren via: **Namespaces → <name> → Middleware → Add → Filter inactive tools**

### Custom Middleware
- Status: under development
- Geplant: Tool-Argumente transformieren, Response-Filter, Logging

## Namespace-Eigenschaften

| Feld | Beschreibung |
|------|--------------|
| `name` | Eindeutig pro Org |
| `description` | Optional |
| `servers` | Liste von MCP-Server-IDs |
| `toolStates` | Map von ToolName -> active/inactive |
| `middleware` | Liste aktiver Middleware-IDs |
| `accessScope` | private / public |

## Multi-Tool-Listen-Performance

Wenn ein Namespace VIELE Tools hat (z.B. 200+), wird der Tool-List-Response gross. Strategien:

1. **Mehrere Namespaces** → ein Endpoint pro Use-Case (klein und fokussiert)
2. **Tool-Toggling** + **Filter inactive middleware** → nur das Wichtige
3. **Separater Namespace** pro Client (z.B. "cursor-tools", "claude-desktop-tools")

## Best Practice — Namespace-Granularity

| Anti-Pattern | Besser |
|--------------|--------|
| **Ein Namespace fuer alles** (200+ tools) | Pro Use-Case ein Namespace (10-30 tools) |
| Generic name `tools` | Beschreibend `news-research`, `dev-helpers`, `infra-ops` |
| Alle Server uebernehmen alles | Tool-Toggling + Filter aktivieren |

## Resources & Prompts in Namespaces

Genau wie Tools: aggregiert + automatisch prefixed.

- `filesystem://path` → `filesystem__filesystem://path` (Resource-URIs)
- Prompts mit Server-Prefix

## Namespace ueber API kopieren

via `metamcp-admin-mcp`:

```
list_namespaces → ID kopieren
get_namespace → komplette Config
create_namespace → in andere MetaMCP-Instance einspielen
```

Oder via UI **Bulk Export → JSON → Bulk Import** in Ziel-Instance.
