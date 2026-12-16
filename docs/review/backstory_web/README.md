# Lazy backstory packs, browser test

The web build (tools/web_slim.py) served locally, headless Chromium 1280x720 through Playwright. The character opened is Old Man Coney, "Anecdote" page. Downloads of the backstory packs were held for 8 s so the loading line could be seen. "Audio plays" means the browser started a buffer of the recording's exact length; nobody listened to it.

| Case | Result | Screenshots |
|---|---|---|
| First load, up to the menu | Only index.html, js, wasm, pck and images. No backstory or RU pack requested. | |
| Profile tab of the dossier | No backstory pack requested. | |
| EN page | backstory_en.pck requested, 200, mounted. "Loading voice…" shown, then cleared. The 8.33 s recording started; the full story that was playing stopped. | en_1_loading.png, en_2_playing.png |
| RU (switched in Settings) | ru_voice.pck fetched on the switch, backstory_ru.pck on the first page. Loading line shown and cleared. The 8.41 s recording started. | ru_1_loading.png, ru_2_playing.png |
| Pack blocked | Text shows on both pages tried, no loading line left behind, the game carries on. One request, not retried on the second page. The browser console records the failed fetch and the game's warning. | blocked_anecdote.png, blocked_regret.png |

A failed fetch is not tried again until the page is reloaded.
