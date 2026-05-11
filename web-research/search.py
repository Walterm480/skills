#!/usr/bin/env python3
import sys, json
def search(query, max_results=8):
    try:
        from ddgs import DDGS
        with DDGS() as ddgs:
            results = []
            for r in ddgs.text(query, max_results=max_results):
                results.append({"title": r.get("title",""), "url": r.get("href",""), "snippet": r.get("body","")})
            return results
    except Exception as e:
        return [{"error": str(e)}]
if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(json.dumps({"error": "Usage: python3 search.py query"}))
        sys.exit(1)
    query = " ".join(sys.argv[1:])
    results = search(query)
    print(json.dumps({"query": query, "result_count": len(results), "results": results}, ensure_ascii=False, indent=2))
