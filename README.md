# Impuls

Ein vorbereitetes Phoenix-1.8-Projekt mit Elixir, Postgres und separatem Vue/Vite-Frontend.

## Spielidee

**Impuls** ist ein kleines Reaktionsspiel:

1. Eine Zelle im Energienetz leuchtet auf.
2. Der Spieler klickt sie moeglichst schnell an.
3. Schnelle Treffer und Serien geben Bonuspunkte.
4. Die Runde laeuft endlos weiter, wird aber immer schneller.
5. Nach 3 verpassten Signalen endet die Runde.
6. Das Ergebnis wird ueber Phoenix in Postgres gespeichert.

## Technischer Plan

1. Basis: Phoenix 1.8, Ecto, Postgres, Tailwind, Bandit.
2. API: `scores`-Ressource fuer Highscores unter `/api/scores`.
3. Frontend: Vue 3, TypeScript, Vite mit Proxy auf Phoenix.
4. Spiel-Loop: lokale Vue-State-Machine fuer Runden, Timer, Streaks und Fehler.
5. Persistenz: Score speichern und Bestenliste aus Postgres laden.
