---
name: web-research
description: "Search the internet and read web pages. Use when the user asks to look something up, research a topic, find current information, or when you need up-to-date information."
metadata: {"openclaw": {"requires": {"bins": ["python3"]}, "os": ["linux"]}}
---

# Web Research Skill

Search the internet and read web pages without any API keys.

## 1. Web Search

When the user asks to search or you need current information:

    python3 ~/.openclaw/skills/web-research/search.py "YOUR SEARCH QUERY"

Returns JSON with title, URL, and snippet for each result.

After searching, ALWAYS read at least 2-3 relevant URLs using the page reader.

## 2. Read a Web Page

When you have a URL and need to read its content:

    python3 ~/.openclaw/skills/web-research/fetch.py "URL"

Returns the readable text content of the page.

## Guardrails

- Always cite sources with URLs
- If no results, rephrase the query
- Never answer from snippets alone - read the full pages
