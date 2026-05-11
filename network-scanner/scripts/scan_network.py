#!/usr/bin/env python3
"""
scan_network.py - Netzwerk-Scanner ohne externe Abhängigkeiten
2-stufig: Discovery-Sweep → detaillierter Port-Scan

Usage:
  python3 scan_network.py                     # Auto-detect Netzwerk
  python3 scan_network.py 192.168.8.0/24      # Spezifisches Subnetz
  python3 scan_network.py 192.168.8.100-130   # IP-Range
  python3 scan_network.py 192.168.8.50        # Einzelner Host
"""

import socket
import concurrent.futures
import ipaddress
import sys
import json
import urllib.request
import subprocess

# Discovery: Ports für schnellen Alive-Check
DISCOVERY_PORTS = [22, 23, 80, 443, 3000, 5678, 8080, 8123, 8443, 11434]

# Vollständiger Port-Scan auf aktiven Hosts
SCAN_PORTS = [
    21, 22, 23, 25, 53, 80, 443,
    3000, 3306, 5432, 5678, 6379,
    8000, 8080, 8123, 8443, 9000, 9090,
    11434, 27017, 51820
]

PORT_SERVICES = {
    21: "FTP", 22: "SSH", 23: "Telnet", 25: "SMTP", 53: "DNS",
    80: "HTTP", 443: "HTTPS", 3000: "Web/Grafana", 3306: "MySQL",
    5432: "PostgreSQL", 5678: "n8n", 6379: "Redis",
    8000: "vLLM/API", 8080: "HTTP-Alt/llama.cpp", 8123: "Home Assistant",
    8443: "HTTPS-Alt", 9000: "Web", 9090: "Prometheus/Traefik",
    11434: "Ollama", 27017: "MongoDB", 51820: "WireGuard",
}


def tcp_connect(ip: str, port: int, timeout: float = 1.0) -> bool:
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.settimeout(timeout)
        result = s.connect_ex((ip, port))
        s.close()
        return result == 0
    except Exception:
        return False


def is_alive(ip: str) -> bool:
    """Schneller Check: Ist der Host erreichbar? Seriell durch Discovery-Ports."""
    for port in DISCOVERY_PORTS:
        if tcp_connect(ip, port, timeout=1.5):
            return True
    return False


def get_hostname(ip: str) -> str:
    try:
        return socket.gethostbyaddr(ip)[0]
    except Exception:
        return ""


def http_banner(ip: str, port: int) -> str:
    try:
        url = f"http://{ip}:{port}/"
        req = urllib.request.Request(url, headers={"User-Agent": "NetworkScanner/1.0"})
        with urllib.request.urlopen(req, timeout=2) as resp:
            server = resp.headers.get("Server", "")
            title = ""
            try:
                body = resp.read(2000).decode("utf-8", errors="ignore")
                if "<title>" in body.lower():
                    start = body.lower().find("<title>") + 7
                    end = body.lower().find("</title>", start)
                    title = body[start:end].strip()[:50] if end > start else ""
            except Exception:
                pass
            return f"{server} | {title}".strip(" |") if server or title else ""
    except Exception:
        return ""


def scan_host_ports(ip: str) -> dict:
    """Detaillierter Port-Scan auf einem bekannt aktiven Host."""
    open_ports = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=len(SCAN_PORTS)) as ex:
        futures = {ex.submit(tcp_connect, ip, port, 1.5): port for port in SCAN_PORTS}
        for future in concurrent.futures.as_completed(futures):
            port = futures[future]
            if future.result():
                service = PORT_SERVICES.get(port, "unknown")
                info = {"port": port, "service": service}
                if port in [80, 443, 8000, 8080, 8123, 3000, 5678, 9090, 9000, 11434]:
                    banner = http_banner(ip, port)
                    if banner:
                        info["banner"] = banner
                open_ports.append(info)

    open_ports.sort(key=lambda x: x["port"])
    hostname = get_hostname(ip)

    return {"ip": ip, "hostname": hostname, "ports": open_ports}


def parse_target(target: str) -> list:
    target = target.strip()
    if "/" in target:
        net = ipaddress.ip_network(target, strict=False)
        return [str(ip) for ip in net.hosts()]
    if "-" in target.split(".")[-1]:
        parts = target.rsplit(".", 1)
        base = parts[0]
        start, end = parts[1].split("-")
        return [f"{base}.{i}" for i in range(int(start), int(end) + 1)]
    return [target]


def auto_detect_networks() -> list:
    """Erkennt alle relevanten lokalen Netzwerke via mehrere Methoden."""
    networks = set()

    # Methode 1: ip addr
    try:
        result = subprocess.run(["ip", "addr"], capture_output=True, text=True, timeout=3)
        for line in result.stdout.splitlines():
            line = line.strip()
            if line.startswith("inet ") and "inet6" not in line:
                ip = line.split()[1].split("/")[0]
                if not ip.startswith("127.") and not ip.startswith("169.254."):
                    parts = ip.rsplit(".", 1)
                    networks.add(f"{parts[0]}.0/24")
    except Exception:
        pass

    # Methode 2: hostname -I
    try:
        result = subprocess.run(["hostname", "-I"], capture_output=True, text=True, timeout=3)
        for ip in result.stdout.split():
            if not ip.startswith("127.") and not ip.startswith("169.254.") and ":" not in ip:
                parts = ip.rsplit(".", 1)
                networks.add(f"{parts[0]}.0/24")
    except Exception:
        pass

    # Methode 3: /proc/net/fib_trie
    try:
        import re
        with open("/proc/net/fib_trie") as f:
            content = f.read()
        ips = re.findall(r"(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})", content)
        for ip in set(ips):
            parts = ip.split(".")
            if (
                not ip.endswith(".0") and not ip.endswith(".255")
                and parts[0] not in ("0", "255", "127")
                and (ip.startswith("192.168.") or ip.startswith("10.") or ip.startswith("172."))
            ):
                network = f"{'.'.join(parts[:3])}.0/24"
                networks.add(network)
    except Exception:
        pass

    # Fallback
    if not networks:
        networks.add("192.168.1.0/24")

    # Docker/VPN-Netze ausfiltern wenn mehrere vorhanden
    # Behalte nur private Netze die nicht typische Docker-Ranges sind
    filtered = [n for n in networks if not n.startswith("172.17.") and not n.startswith("192.168.144.")]
    return filtered if filtered else list(networks)


def scan_network(target: str = None, max_workers: int = 100) -> list:
    """
    2-stufiger Scan:
    1. Discovery: Alle Hosts parallel auf Erreichbarkeit prüfen
    2. Detail: Nur aktive Hosts vollständig scannen
    """
    if not target:
        networks = auto_detect_networks()
        print(f"Auto-detected Netzwerke: {', '.join(networks)}", flush=True)
        all_results = []
        seen = set()
        for net in networks:
            for r in scan_network(net, max_workers):
                if r["ip"] not in seen:
                    seen.add(r["ip"])
                    all_results.append(r)
        all_results.sort(key=lambda x: ipaddress.ip_address(x["ip"]))
        return all_results

    hosts = parse_target(target)
    print(f"Scanne {len(hosts)} Hosts (Discovery)...", flush=True)

    # Stufe 1: Discovery
    alive = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=max_workers) as ex:
        futures = {ex.submit(is_alive, ip): ip for ip in hosts}
        for future in concurrent.futures.as_completed(futures):
            ip = futures[future]
            if future.result():
                alive.append(ip)

    alive.sort(key=lambda x: ipaddress.ip_address(x))
    print(f"→ {len(alive)} aktive Hosts gefunden, starte Port-Scan...", flush=True)

    # Stufe 2: Detaillierter Port-Scan
    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=20) as ex:
        futures = {ex.submit(scan_host_ports, ip): ip for ip in alive}
        for future in concurrent.futures.as_completed(futures):
            result = future.result()
            if result["ports"]:
                results.append(result)

    results.sort(key=lambda x: ipaddress.ip_address(x["ip"]))
    return results


def format_results(results: list) -> str:
    if not results:
        return "Keine aktiven Hosts gefunden."

    lines = [f"\n{'='*60}", f"  {len(results)} aktive Hosts gefunden", f"{'='*60}"]

    for host in results:
        name = f" ({host['hostname']})" if host['hostname'] else ""
        lines.append(f"\n🖥️  {host['ip']}{name}")
        for p in host['ports']:
            banner = f" — {p['banner']}" if p.get('banner') else ""
            lines.append(f"   :{p['port']}  {p['service']}{banner}")

    return "\n".join(lines)


if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else None
    results = scan_network(target)

    print(format_results(results))

    output_file = "/tmp/network_scan_result.json"
    with open(output_file, "w") as f:
        json.dump(results, f, indent=2)
    print(f"\nJSON gespeichert: {output_file}")
