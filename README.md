# Shukurov CEFR

CEFR English practice app (works in the browser and can be installed as a PWA).

- **Writing**: endless random tasks, timer, word counter and rule-based checks.
- **Speaking**: Part 1, Part 2, Part 3 and Picture Describe. Questions and pictures are generated fresh each time. Voice recording in the browser.
- **Games**: Hard Mode quiz, Memory Match, Word Scramble, Odd One Out.

The writing checks are simple rules, not AI scoring. Estimated levels are not official CEFR results.

## Files (all go in the repository root)

| File | Purpose |
|---|---|
| `index.html` | The whole app (single file, no build step) |
| `manifest.json` | PWA manifest (name, icons, colors) |
| `sw.js` | Service worker (offline cache) |
| `icon-192.png`, `icon-512.png`, `icon-maskable-512.png`, `apple-touch-icon.png` | App icons |
| `schema.sql` | Database schema for the full app (optional, for Supabase) |

## Publish with GitHub Pages

1. Create a repository and upload all files above to the root.
2. Settings -> Pages -> Deploy from a branch -> `main` and `/ (root)` -> Save.
3. The site opens at `https://<username>.github.io/<repo>/` after a minute.

Microphone recording works only on `https://` pages or `localhost`.
