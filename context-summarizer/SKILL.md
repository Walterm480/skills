---
name: context-summarizer
description: Analysiert die Session-Historie und speichert Informationen intelligent: Spezifische Details (Infrastruktur, Vorlieben, Entscheidungen) im persönlichen Weaviate-Modul; allgemeines Wissen in die agentenübergreifende KnowledgeBase. Hält lokale Dateien minimal.
---

# Context Summarizer Skill (Weaviate Optimized)

## Beschreibung
Dieser Skill extrahiert Informationen aus der Session-Historie und verteilt sie intelligent auf verschiedene Speicherorte:
- **Persönliches Weaviate-Modul:** Speichert alles, was spezifisch für Walter, seine Infrastruktur (IPs, Pfade, Geräte) und unsere Interaktionen ist.
- **Allgemeine Weaviate KnowledgeBase:** Speichert allgemeines technisches Wissen, Recherche-Ergebnisse und Best Practices.
- **Lokaler Workspace:** Hält  und  nur als minimalen Index oder für sehr kurzfristige Notizen.

## Verwendung
Wird idealerweise via Cron-Job als Deep Agent aufgerufen.

### Prompt-Vorlage für den Agenten:
'Analysiere die Session-Historie der Session [SESSION_ID]. 
1. Identifiziere spezifische Fakten über Walter, seine Umgebung oder getroffene Entscheidungen. Speichere diese mittels  im persönlichen Modul.
2. Identifiziere allgemeines technisches Wissen oder Recherche-Ergebnisse. Speichere diese mittels  in der KnowledgeBase.
3. Halte lokale Dateien () nur als minimalen Index für die letzten wichtigen Punkte aktuell. 
Ziel: Den Chat-Kontext entlasten, während das Wissen in Weaviate sicher und agentenübergreifend verfügbar ist.'

## Funktionsweise
1. **Analyse**:  lesen.
2. **Kategorisierung**: Unterscheidung zwischen "Persönlich/Spezifisch" und "Allgemein/Technisch".
3. **Speicherung**:
    -  (Personal) für Punkt 1.
    -  (General) für Punkt 2.
    - / für minimalen lokalen Index.

## Hinweise
- Vermeide Redundanz in der Weaviate KB.
- Achte auf die korrekte Zuordnung (Personal vs. General).
