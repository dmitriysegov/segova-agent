# Segova Agent: an AI agent that maintains a production website from Telegram

I send the bot a task in plain words (or a photo with a caption). The agent edits the
[dkln-inc.com](https://dkln-inc.com) codebase ([segova-inc](https://github.com/dmitriysegov/segova-inc)),
builds it, shows me the diff and screenshots, and ships it on my approval. Everything is versioned in git.

## How a task runs

1. **Cheap planning call.** The model sees only the file list and picks the 1–6 files it needs.
2. **Edit call.** The model gets only those files and returns short *find → replace* edits.
3. Python applies the edits in a scratch copy and runs `vite build`. The live site is untouched.
   If the build fails, a **🔧 Fix** button sends the error back to the model (with a retry limit).
4. The bot sends the diff plus **Apply / Cancel / 📸 Screenshots** buttons (desktop and phone, rendered with Playwright).
5. **Apply** writes the edits, makes a git commit, pushes, and publishes the fresh build.

A typical task costs **2–6k tokens** on a small model. A `/model` switch moves to a smarter one.

## Commands

| | |
|---|---|
| any text | a task for the site |
| photo | converted to WebP ≤1920 px, added to `public/images/`, committed; the caption becomes the task |
| `/model` | cheap or smart model |
| `/screenshot` | screenshots of the current site |
| `/history`, `/rollback [hash]` | last commits; `git revert` with confirmation |
| `/status` | model, paths, today's token spend |

## Safety model

- Only allow-listed Telegram user IDs can talk to the bot.
- The model can edit only text files in `index.html`, `src/**`, `public/**`. `package.json`, lockfiles and
  `vite.config.js` are off-limits, so it cannot add dependencies or build-time code.
- `..`, absolute paths and symlinks are rejected.
- Dependencies are installed only with `npm ci --ignore-scripts`, and only when the lockfile changes.
- Secrets (`*TOKEN*`, `*KEY*`) are stripped from the environment of npm and git processes.
- Agent commits are signed as a separate author and include only the edited files.

## Deployment

A systemd service runs under a dedicated no-shell user on a VPS. It uses separate read-only and write deploy keys
for the agent and site repos, and nginx serves the published build. See `segova-agent.service`.

Stack: Python · aiogram 3 · OpenAI-compatible LLM API · Playwright · Pillow · git · Vite.
