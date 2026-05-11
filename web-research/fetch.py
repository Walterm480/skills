#!/usr/bin/env python3
import sys, json
def fetch_page(url):
    import requests
    headers = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36"}
    try:
        resp = requests.get(url, headers=headers, timeout=15, allow_redirects=True)
        resp.raise_for_status()
        html = resp.text
    except Exception as e:
        return {"url": url, "error": str(e)}
    try:
        import trafilatura
        text = trafilatura.extract(html, include_links=True, include_tables=True, favor_recall=True)
        if text and len(text) > 100:
            return {"url": url, "content_length": len(text), "content": text[:15000]}
    except ImportError:
        pass
    from bs4 import BeautifulSoup
    soup = BeautifulSoup(html, "html.parser")
    for tag in soup(["script","style","nav","footer","header","aside","form"]):
        tag.decompose()
    main = soup.find("article") or soup.find("main") or soup.find("body")
    text = main.get_text("\n", strip=True) if main else soup.get_text("\n", strip=True)
    return {"url": url, "content_length": len(text), "content": text[:15000]}
if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(json.dumps({"error": "Usage: python3 fetch.py URL"}))
        sys.exit(1)
    url = sys.argv[1]
    if not url.startswith("http" ):
        url = "https://" + url
    print(json.dumps(fetch_page(url ), ensure_ascii=False, indent=2))
