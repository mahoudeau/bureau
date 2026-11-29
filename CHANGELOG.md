# Changelog

All notable changes to Bureau are recorded here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/). The hub reports its version on `GET /api/health` (behind the token); it lives in `hub/version.js`.

Self-hosters: read [UPGRADING.md](UPGRADING.md) before moving between versions.

## [Unreleased]

### Docs
- **Secrets go in `hub/.env`, not the host's environment settings.** The README, `llms-install.md`, `hub/.env.example` and `hub/start.sh` used to send secrets to the host's environment. Some hosts write those settings into their logs every time the site starts (alwaysdata does), so any secret set there can end up in a log. Secrets now go in `hub/.env` with mode 600; the host's settings keep the rest.

## [0.5.8] - 2026-11-15

### Added
- **The hub tells you when a new release is out.** Once a day, and a minute after it starts, the hub reads Bureau's release tags on GitHub. When one is newer, the Desk shows a line, and Settings, Updates shows the UPGRADING.md sections for every release between yours and the new one, read from the new release itself, with the upgrade steps. Only the operator sees it. The hub sends nothing about itself: two plain GET requests, no token, no version. `BUREAU_UPDATE_CHECK=off` stops it.
- `GET /api/updates` and `POST /api/updates/check` (check now), the operator's only.
- **GitHub Releases again, on their own.** Pushing a `v*` tag now publishes its GitHub Release, with the summary in `docs/releases/v<version>.md` (`.github/workflows/release.yml`). CI fails when the version in `hub/version.js` has no summary. Releases from 0.4.0 to 0.5.7 were backfilled; 0.5.0 to 0.5.3 were never tagged, and their summary is in 0.5.4's.

### Fixed
- **The setup guide opens on its welcome screen.** On a brand-new hub it skipped "Bureau starts with two agents" and opened on "Make it yours": a screen with nothing to do counted as finished before anyone saw it. It now counts as finished once seen, like the look picker. The rule lives in `hub/public/app/setup/progress.js`, tested by `test/guide.test.js`.

### Docs
- UPGRADING.md lists the 1 to 2 migration from 0.5.0, and says migrations chain, so any release upgrades to the latest in one step.

## [0.5.7] - 2026-11-15

### Added
- **A first run in one step.** `node server.js` on a fresh clone, then click the link it prints. A hub started with no token makes its own boss token, keeps it in `data/boss-token` (0600), runs strict, and prints a one-time link that signs the browser in as the owner and opens the setup guide. No env file to copy, no token to make or paste. The link works once and lasts 24 hours; `node tools/sign-in-link.js` prints a new one any time, good for an hour. Docker: the link is in `docker compose logs`.
- **Sign in with OMAKO in one click**, in the setup guide and in Settings, Sign-in: the hub pairs itself and opens OMAKO's page. No terminal, no restart. Whoever confirms becomes the hub's owner, so there's no `BUREAU_OIDC_OWNERS` to set. `node tools/omako.js pair` still works on a server.
- **A hub on your own computer signs in with OMAKO too.** It pairs as `http://localhost:<port>`, and OMAKO knows it as `http://localhost:<port>/h/<its id>`, so everyone can run one on 8100 without mixing them up. Its sign-in and its agents' addresses carry that id. Start it on another port and it tells OMAKO by itself. Agents that run on the same computer reach it, like Claude Code (`claude mcp add`) and the terminal; apps that connect from the cloud, like claude.ai, can't, and the guide says so and walks you through Claude Code instead.
- `POST /api/setup/claim` (the first-run key, no credential) and `POST /api/omako/pair` (owners). `GET /api/omako` and the guide's status carry `local`.

### Changed
- `hub/.env.example` has nothing uncommented: a new hub needs no settings. The placeholder `BUREAU_TOKEN` is gone from it.
- `tools/token.js` uses the hub's own boss token when `BUREAU_BOSS_TOKEN` isn't set.
- A hub that already holds data and lost its tokens still refuses to start, as before: the hub makes its own token only on a brand-new data folder.

## [0.5.6] - 2026-11-15

### Added
- **Insights.** A new page in the dashboard's main nav: missions filed and closed per day, week or month, the time from claim to done, the wait in your review, how many waited on you at the end of each period, your rulings (chat approvals included), per project, per agent, and brain commits per author and compartment. A calendar of every day opens that day in order: claims, closes, approvals and brain commits, hour by hour. Filters by project and agent. Days are counted in the browser's time zone.
- A "This week" card on the Desk: done, filed and waiting since Monday, and the seven days.
- `GET /api/stats` and `GET /api/stats/day`, and the MCP tool `read_stats`, so a weekly digest is one call. Any credential, cut to the projects it sees; brain commits only for a credential that sees every project. `tz` sets the time zone, else `BUREAU_TZ`, else UTC. Missions from before the log recorded status changes are counted, their close read from their last log entry, and the answer says how many (`estimated`) and from which day the log has status changes (`status_log_since`).
- **A look of your own.** Settings, Appearance: Paper or Ink as before, then Marker or Pencil. Marker is Bureau as it was, bold and sharp. Pencil is softer and vintage, with less contrast, never under 4.5 to 1. A colour for every mode: Pure (black and white), Grey, Olive, Green and Amber, the last four the office's own palettes. And the ground behind the sheets: Dots (as before), Fine dither, Scanlines, Solid, Gradient or Dithered fade. Kept in the browser and applied before the first paint; another tab follows at once.
- The office follows the colour by default. Picking an office palette by hand turns that off.
- The first-run guide opens on "Make it yours": the same look picker, before connecting consul and sol.

## [0.5.5] - 2026-11-14

### Added
- **SQLite as an optional store.** `BUREAU_STORE=sqlite` keeps the state in `data/bureau.db` through Node's built-in `node:sqlite`, so still no dependency. The hub still works from memory; a save writes only the rows that changed, in one transaction. Missions, agents, messages, projects, sessions, apps and agent tokens get their own tables, and the event log an append-only table capped at 2000 rows. Off by default. It needs Node 22.13 or newer; the file store still runs on Node 18. See UPGRADING.md.
- The first boot on SQLite imports `state.json` and keeps it as `state.json.imported-<timestamp>`. `node hub/tools/state-export.js <data-dir>` is the way back: it writes the whole state out as a `state.json`.
- Backups on SQLite: hourly and daily `VACUUM INTO` copies on the same schedule and settings as today, each checked with `PRAGMA quick_check` before it is kept, plus a daily JSON export beside them. A copy that fails its check is deleted and logged (`store.backup_failed`).
- One hub, one database: the database records the hub's identity when it is made (a random `hub_id`, or `BUREAU_HUB_ID`, and `BUREAU_PUBLIC_URL`). A hub refuses to boot on a database that belongs to another, and says which two. `node hub/tools/hub-identity.js` prints it, and records a new address after a move.
- `GET /api/health` says which store is in use: `"store": "json"` or `"sqlite"`.
- `test/store-bench.js`: load and save times and file size, file store against SQLite, at 1k, 10k and 50k missions.
- **A nightly encrypted copy off the server.** On SQLite, with `BUREAU_BACKUP_PUBLIC_KEY` and `BUREAU_NEXTCLOUD_URL`, `_USER` and `_PASSWORD` set: every night at 03:30 Paris time (two minutes after boot when a night was missed), a `VACUUM INTO` copy checked with `PRAGMA integrity_check`, gzipped, encrypted and sent over WebDAV to `<BUREAU_NEXTCLOUD_DIR>/<hub id>/db/bureau-YYYY-MM-DD.db.gz.enc`, with missions, agents, projects and settings as encrypted JSON under `current/`. Every file is fetched back and compared byte for byte. Kept 30 nights, and the 1st of each month for a year. Each run is recorded in a `backup_runs` table.
- The encryption uses `node:crypto` alone: an X25519 key per file, agreed with the hub's public key, HKDF-SHA256, then AES-256-GCM. The server holds only the public key and cannot read what it sends. The format is documented in `hub/lib/backup-crypto.js`.
- `bureau backup keygen` makes the key pair on the Mac, keeps the private key in the Keychain (service `bureau-backup`), and prints only the public key. `bureau backup verify` fetches the newest copy, decrypts it, opens it read-only, runs `integrity_check` and tells the hub. `bureau backup decrypt` unpacks a copy for a restore. docs/restore.md says how to put one back.
- `GET /api/backups`, `POST /api/backups/verified` and `POST /api/backups/run`, for the operator only: the boss token, and people whose email is in `BUREAU_OPERATORS` (default: `BUREAU_OIDC_OWNERS`). Anyone else gets a 404. The operator sees a red line on the Desk when there is no good copy in 36 hours or no good check on the Mac in 35 days, and `GET /api/health` carries a `backup` field for them alone.

### Changed
- `hub/tools/export.js` reads `bureau.db` on a SQLite hub, and `hub/tools/import.js` refuses a data dir that already holds one.
- Paper is the dashboard's default theme. System is still a choice in Settings. The 404 and the link pages are always light.
- `bureau login` prints the sign-in link with the code in it, so the OMAKO sign-in knows it's for Bureau even when no browser opens.

## [0.5.4] - 2026-11-13

### Changed
- Settings, People lists the owners named on the server (`BUREAU_OIDC_OWNERS`) above the people added in Settings, marked "Set on the server": they sign in as owners whatever Settings says. `GET /api/settings` gives owners `env_owners`.
- The Settings header says "Signed in with the boss token" for a pasted token, so it no longer reads like an account.
- claude.ai renamed routines to scheduled tasks. The setup guide, the preference text, the charters and the docs say scheduled task now; sol's chapter sends you to Scheduled tasks, New task. The page keeps its address, `claude.ai/code/routines`.

## [0.5.3] - 2026-11-13

### Added
- **The setup guide works with any AI app, not only Claude.** It now asks first: Claude, walked click by click as before, or another AI app. The generic path connects consul and sol from any app that can add a remote MCP server: the address and its name, the sign-in, allowing the app, letting the tools run without asking, the instructions to paste (named for the agent, or sol's charter for a scheduled task), and the same checks before Next opens. An app with no MCP gets the terminal way, `bureau login --agent <name>`.
- **Every other agent gets the same guide, at `/setup/agent/<name>`.** Turning an agent on in Settings, Sign-in now opens its guide, and each agent there has a Connect button (Guide, once an app is allowed). `GET /api/setup/agent/<name>` (owners) says where that agent stands, with its charter when the hub has one.

### Changed
- claude.ai moved connectors from Settings to Customize. The guide's links and the connector READMEs point to `claude.ai/new#customize/connectors`.

## [0.5.2] - 2026-11-13

### Added
- **The setup guide covers the two settings people missed.** "Let consul work without asking" shows claude.ai's tool permissions, the tick, the hand and the barred circle, and where to pick Always allow, so consul doesn't stop to ask before every step. "Tell Claude to use it on its own" hands out the preference text for claude.ai with a copy button, and the terminal chapter does the same for `~/.claude/CLAUDE.md`. The preference names Bureau (consul) and keeps chats off sol's connector.

## [0.5.1] - 2026-11-13

### Changed
- Sign-in shows OMAKO's own button from OMAKO DS: the O mark and "Continue with OMAKO". `/.well-known/bureau` says `omako: true` when the issuer comes from a pairing, so the page no longer guesses from the issuer's address. "Use a token instead" is a plain text button.

### Added
- **A setup guide, `/setup`, for consul and sol.** Every hub starts with two agents: consul, the owner's envoy in claude.ai and the terminal, and sol, the librarian that runs once a night. The guide connects them one task per screen, each with a check the hub verifies where it can (claude.ai reaching the hub, the app allowed, consul's first answer, sol clocking in), and Next opens only once the check passes. It turns each agent on with its role (consul lead and critic, sol librarian), lets the owner allow the app in place, and hands out sol's routine instructions with its name filled in. The terminal chapter is optional. Until both are connected, a banner under the top bar, for owners only, brings you back to where you stopped. `GET /api/setup` (owners) says where they stand.
- **The B on connectors.** The MCP handshake carries `title` and `icons` in `serverInfo` (the B as SVG and PNG), and the hub serves `/favicon.ico`, `/favicon.svg` and `/apple-touch-icon.png`, so chat apps show Bureau's mark, not their parent domain's.

### Fixed
- An app's first call after the owner allows it is recorded at once. It used to wait up to a minute, so "it works" showed late.
- **A connector added while its app waited no longer stays stuck with one tool.** The waiting room showed a single `access` tool, and claude.ai kept that list after the owner allowed the app, so consul had no tools in chats. The waiting room now lists the agent's real tools, and every call answers that it is waiting. A connector added on 0.5.0: disconnect it and connect again once.
- **An approved item that can no longer be written is caught before it gets stuck.** Approving a mission is refused while an accepted item would fail brain-lint as the brain is now (an item filed before a rule tightened, or before the brain moved), naming the item and why; the boss rejects it and the holder files it again. Apply checks every op before writing the first, so an item lands whole or not at all. Before, the first op could land and the second be refused, leaving the mission approved with an item no one could apply.

## [0.5.0] - 2026-11-12

Sign in instead of holding a token, and Discord goes. **Read UPGRADING.md**, "0.5.0: sign-in, and Discord goes". The first boot migrates `state.json` to schema 2, and 0.4.0 can't read it.

### Security
- **Sign-in, with OMAKO Accounts or any OpenID issuer.** Pair a hub with OMAKO (`node hub/tools/omako.js pair`), or set `BUREAU_OIDC_ISSUER`, `BUREAU_OIDC_CLIENT_ID` and `BUREAU_OIDC_CLIENT_SECRET`. Without an issuer the hub works on tokens, as before.
- **The dashboard and the office sign in with a session cookie**, `bureau_session`: HttpOnly, SameSite=Lax, 30 days, stored hashed. The code exchange happens on the server, and the browser never holds the issuer's tokens or the boss token. The token form stays behind "Use a token instead", for when the issuer is down.
- **People have roles:** owner, approver, viewer, set in `settings.members` or seeded with `BUREAU_OIDC_OWNERS`, or read from the OMAKO workspace (`hub_role`). An approver rules on reviews and answers blocked missions; a viewer reads. Every write by a person records their email as `via`.
- **One sign-in door per agent**, `/mcp/agent/<name>`, an OAuth resource (RFC 9728 metadata, `WWW-Authenticate`). The token works on `/api/*` as that agent too. Tokens are checked by the hub with the issuer's keys and no dependency (EdDSA, ES256, RS256, `typ: at+jwt`, audience, expiry, scope). `human` and `system` never sign in as agents.
- **Every app waits for an owner.** The first call from an app the hub hasn't seen leaves it pending on the Desk ("Claude wants to act as sol") with Allow and Deny. Until then MCP offers one tool, `access`, and `/api/*` answers 403 `app_pending`.
- `global.mcp_token_urls: false` closes every `/mcp/<token>` door. A token minted after that carries no `mcp_url`.
- Agents' sign-in project lists follow project renames and deletes.

### Added
- **`bureau login`** (`connectors/cli/`): signs a terminal in as one agent with the device flow, and keeps the tokens in the macOS Keychain (a 0600 file elsewhere). `hub.sh` and the context hook read it before any token file.
- `GET /api/me`, `GET /api/apps`, `POST/DELETE /api/apps/:id`, `GET /api/sessions`, `POST /api/sessions/revoke-all`, `GET /api/omako`, and the public `GET /.well-known/bureau`.
- Settings, Sign-in: members and their roles, each agent's sign-in, and the apps.
- **Shift tools on MCP**, so a routine does through its connector what it did with curl: `clock_in`, `heartbeat`, `read_inbox`, `send_message`, `claim_mission`, `get_mission`, `list_missions_full` (with a `title` filter), `read_settings`, `read_journal`, `recent_activity`. `update_mission` takes `lease_minutes` to renew a lease. `read_knowledge` returns images and PDFs as `content_base64`.
- **Export and import:** `node hub/tools/export.js <folder>` and `node hub/tools/import.js <folder>` move a hub, with its brain's git history and without its secrets.
- `test/oidc.test.js`, `test/cli.test.js`, `test/export.test.js`.

### Changed
- The routine charters in `connectors/cowork/` work through MCP tools and their own connector, not curl and a shared token.
- `docker-compose.yml` no longer requires `BUREAU_TOKEN`, and passes the sign-in variables.

### Removed
- **Discord:** `hub/lib/discord.js`, `DISCORD_WEBHOOK_URL` and the `notify` setting. The Desk is where you see what needs you.
- **Review, answer and view links:** `/r/<token>`, `/r/<token>/img` and `/m/<token>` answer 404, and the migration drops `review_links`, `answer_link` and `view_token` from every mission.

## [0.4.0] - 2026-11-12

One dashboard replaces the two old ones. **Read UPGRADING.md**, "0.4.0: the new dashboard".

### Added
- **The Desk, at `/`.** What needs you, what's in flight, PRs awaiting merge, your messages, the team, and the office in a window.
- **A page for everything.** `/missions/:id`, `/goals`, `/goals/:id`, `/projects/:id`, `/activity`, and `/brain/<path>`, which reads a note as a full page with its formatting.
- **`/settings`.** Appearance, approval, roles, agent tokens and the MCP URL.
- **`/goals/new`.** Destination, bar, loops and reference files.
- **Delete a project, rename its id, discard a mission, remove an agent** from the dashboard. Each was API only or missing.
- **Cmd-K** jumps to any page, project or mission, and searches the brain with the ranked search.
- **OMAKO DS**, the design system. The dashboard ships a copy in `hub/public/omako-ds/`.
- An HTML 404.
- **Real dither.** Images in Atkinson dither, meters with a dithered edge, heat strips on Activity and Agents, a long shadow on sign-in and the link pages, and dialogs, the palette and toasts that arrive through a dither instead of a fade. Signing in folds the Desk open, once a session. The rules are in `docs/design.md`.
- `settings.changed`, `agent.roles_changed`, `token.minted` and `token.revoked` on the event stream, for the boss credential only. A token value is never in an event.
- `test/assets.test.js`: every file the app names exists and is served. `test/markdown.test.js` now runs in CI.

### Changed
- `/r/<token>` and `/m/<token>` use omako-ds, phone first. They and the 404 now load the hub's own dither script and nothing else (`script-src 'self'`, no inline script), and still work without it.
- Interface text is Archivo, data is JetBrains Mono, page titles are Archivo Expanded. A status is a dither pattern and a word, and there is no hue anywhere.
- Themes are system, paper and ink. The four Game Boy palettes stay in the office, which now starts in pocket grey; pick another in Settings, Appearance.
- Times on the dashboard are to the minute.
- After a ruling, the review moves to the next thing that needs you.
- In the palette, Enter opens the highlighted result. Making a mission is its own row, or Cmd/Ctrl+Enter.

### Removed
- `hub/public/index.html`, `hub/public/v2.html` and `hub/public/v2/`, with the old design system, its fonts (Fraunces, Inter) and its icons (Lucide). `/v2` and `/v2/styleguide` redirect to `/`.
- The dashboard screenshots in the README, which showed the old one. New ones of the Desk (paper, and paper beside ink), a mission in review and the review on a phone take their place, from a demo hub.

### Docs
- The README leads with the paper theme, shows both themes, and has a step-by-step install: tokens, start, sign in, mint the agent's token, connect it.
- A new README section, "Accounts and sign-in": today you self-host and sign in with a token. Sign in with OMAKO and a hosted Bureau are next, with no date and no price.
- `llms-install.md`, `UPGRADING.md`, `CONTRIBUTING.md`, `docs/architecture.md`, `docs/task-flows.md`, `docs/distribution.md` and the connector guides match the code again.

### Fixed
- The Desk's team list read each agent's role from its self-declared capabilities. It reads the roles set in Settings now, as the Agents page does, and falls back to capabilities only for a credential that can't read Settings.
- `/m/<token>` no longer answers 500 for a log entry with no time, and no longer prints `Pundefined` for a mission with no priority.
- Renaming a project moves its settings to the new id, in the same write. They used to stay under the old id.
- A token that gets no event stream (403 on the ticket) stops asking every 3 seconds. The dashboard stays on polling and says so.
- A mission body no longer shows a permanent `#` beside its headings on a touch screen.

## [0.3.0] - 2026-11-09

### Security
- **Strict mode: a boss credential separate from the agents'.** Setting `BUREAU_BOSS_TOKEN` makes identity come from the credential: only it can act as `human`, change settings and roles, see review links, or mint tokens. The dashboard signs in with it. Review links keep acting as the boss. With only `BUREAU_TOKEN` set (legacy) the hub keeps declared identities, warns at boot, and reports `auth: "legacy"` on `/api/health`. **Read UPGRADING.md.**
- **Per-agent tokens.** `POST/GET/DELETE /api/tokens` and `hub/tools/token.js`: minted by the boss, hashed at rest, revocable, bound to one agent name and a list of projects. A token that declares another agent is refused.
- **Project walls enforced from the credential**, on every read and write, REST and MCP: `?file=`, `?section=`, `?claim=`, `/map`, `/search`, `/api/context` (a `task:` of another project no longer switches scope), mission reads and updates, the work store, `/api/journal`, and capture tags. An `/api/` route with no rule in the table is a 404.
- **MCP's credential is one agent with its own project list.** A minted token is its MCP URL; the old URL keeps working in strict mode as `consul`, never as `human`, until `DELETE /api/mcp` retires it.
- **The gate, in every mode.** A `gate: boss` mission now cannot reach `done` or leave `review` except by the boss, a review link, or the explicit approval policy. **With no settings at all an agent no longer closes boss-gate work `done` (RULE-MISSIONS-24 changed).** `review` to `in_progress`, `failed`, `discarded`, `blocked` or `claimed` by an agent is refused. Agents can no longer file `verdicts`. A boss gate cannot be lowered to `critic` while in `review`. See UPGRADING.md for what agents relying on the old unset behaviour must do.
- A malformed request target (`GET // HTTP/1.1`) took the process down. It answers 400 now, and an unhandled rejection or exception is logged instead of ending the hub.
- The v2 brain browser rendered note markdown without escaping it. It escapes first, links are http(s) or brain paths only, and every dashboard page carries a Content-Security-Policy with a per-response nonce.
- The pattern that found headings was quadratic, and a note could stall boot for most of a minute. The same class is gone from claims parsing, brain-lint and the id migration, and headings are capped at 2,000 characters.
- `git add` and `git mv` take paths after `--`, `.git` is refused in every path segment, and the intake sweep leaves out what the path guard refuses.

### Added
- Claim ids (Brain Format v0.3). `hub/tools/migrate-claims.js <brain> [--write]` moves curated notes to `format: 0.3`: every claim on one line, every claim with a `^c-` id, its text unchanged. It is safe to run twice.
- In a `format: 0.3` note the hub assigns ids as it writes, and refuses a new claim that has no source of its own or cites a mission or journal record that does not exist. Claims already there keep their file-level source. An approved payload is still written byte for byte.
- `GET /api/knowledge?claim=<id>` and `claim` on MCP `read_knowledge`: one claim and its evidence, each source resolved to its mission, record or file.
- brain-lint reads `format: 0.3` notes strictly and refuses an id used in two notes. The health block counts claims with ids.
- `reads.mcp` in the memory health block: the MCP sessions that did work without calling `get_context`. The MCP door has no session id, so a session is one agent's calls with no gap over 60 minutes. The log gains the tool's name for each work call, and nothing it was given.
- The context call answers in three states: `state` is `none`, `adjacent` or `answered`, with `uncovered` for the query terms no passage covers. A direct call or MCP is told "nothing on this" in one line. The Claude Code hook and mission briefings stay silent.
- A French shadow: `hub/tools/shadow-fr.js <brain>` writes `.index/shadow-fr.json`, French search terms per passage keyed by a hash of its text. Commit it with the brain. The hub searches these terms and never serves them. No file means no change.
- Lint on write reaches project files. A write under `projects/` that would leave an error there (an over-long summary, a duplicate spec rule) answers 422, as curated writes already did. Project files stay as lenient as they were about everything else.
- The work store: `GET` and `POST /api/work`, a mission's evidence under `work/<t-id>/` in `BUREAU_WORK_DIR` (default `hub/work/`). Same file types, base64 rule and 5MB cap as the brain, but plain files: no git, no lint. Writes need an open mission. The folder is deleted when the mission closes `done`, `failed` or `discarded`, whichever door closed it, and leftovers go at boot. MCP gains `write_work` and `read_work`. Review links and the dashboards show a mission's work images.
- Settings roles `librarian` and `curator`, next to `lead` and `critic`. `curator` lets an agent write the curated compartments and nothing else.
- The hub warns at boot when `BUREAU_TOKEN` is still the placeholder from `.env.example`. It still boots; anyone who has read the repo knows that token.
- Curated writes pass brain-lint first. A markdown write to `knowledge/`, `recipes/`, a PROFILE.md or `attic/`, through the API or MCP, is linted as the file would be after it; a write that would fail answers 422 with the lint messages and writes nothing. The boss can force one with `force: true`, which is logged as `knowledge.forced`.
- brain-lint accepts a mission id (`(source: t-123)`) and a journal record id as sources, and a `source:` in a note's frontmatter covers the observations without their own (Brain Format v0.3). A source group holding prose is warned about and read as text. brain-lint is now also a module: `lint(dir)` and `lintFile(dir, rel, content)`.
- Approval pins the text. A review item may carry `payload: {ops: [{op, file, content}]}`, the exact brain change it proposes (`write` or `append`), hashed (SHA-256) when filed and never changed after. A mission parked with `after_approval: "return"` goes to the new status `approved` when the boss approves it, instead of `done`: back with its agent, work folder kept, no project capacity, not claimable. `POST /api/tasks/:id/apply` (MCP `apply_item`) checks the hash and writes the payload through the knowledge write, authored by the agent; the boss's approval of those exact bytes lets it into the curated compartments. The agent closes the mission `done` once every approved item is applied. The dashboards show an "Approved, to apply" group, and the office walks the folder back to the agent's desk. Without `after_approval`, nothing changes.
- Brain Format v0.3, draft: one claim grammar (short and long forms) for notes and journal records, ids, refs, the field list, the parsed form and its error codes, format versions, the derived index, and what is enforced today. `test/claims.test.js` holds the contract as fixtures with their expected parse; the reader cases are pending until the reader ships. v0.2 files stay valid.
- Typed capture. `POST /api/journal` takes `{agent, kind, text, evidence, tags?, confidence?, mission?}` from a registered agent, refuses a bad record with a `{error, code}` body before writing anything, stamps the id, `by`, `at` and the agent's mission, and appends one long-form claim to `journal/<yyyy-mm-dd>.md` (`format: 0.3`). `GET /api/journal` returns the records as JSON, filtered by `day`, `kind`, `mission`, `author`, `since`, with the blocks it cannot read listed in `invalid`. MCP gains `capture`, and its instructions now use it for journal lines. The event is `journal.captured`.
- `hub/lib/claims.js`, the v0.3 reader and writer: `parseFile` returns the parsed form, `serializeClaim` writes a claim back byte for byte. `test/claims.test.js` runs every fixture against it, and `test/journal.test.js` round-trips generated records.
- The setting `journal_free_text` (global, default open). While open, agents may still append free text to the journal through `POST /api/knowledge`, but in a `format: 0.3` day only lines that are not claims (422 otherwise). `false` refuses every agent journal write there; the boss's own writes always pass.
- brain-lint warns about each record it cannot read in a `format: 0.3` journal day. The journal still never fails lint.
- Apply refuses to overwrite newer text. A `write` op records the hash of the file it replaces when the item is filed, and applying answers 409, writing nothing, if that file has changed since. An approval left for weeks could otherwise erase everything added in the meantime. Items filed before this version carry no record and apply as before.
- Memory health. `GET /api/memory/health` (MCP `memory_health`) returns a block the hub computes from the brain and the missions: lint errors and warnings, the week's captures by kind and author, unreadable journal blocks, approved items not applied yet and how long they have waited, curated claims past their freshness window (volatile 30 days, stable 180, durable never), contradictions, and provenance coverage. `status` is `attention`, with its reasons, when lint has errors, a journal block is unreadable, or an approved item has waited more than 48 hours. Cached for a minute; any brain write or mission change drops the cache. Read counts are not tracked yet and say so.
- Both dashboards show the health as one line near the brain (ok or attention, with a glyph), refreshed on brain writes and mission changes; a click shows the reasons and the lists.
- CI runs `test/memory-eval.sh`: recall@5 on the fixture brain must not drop below the recorded number.
- Brain search. `GET /api/knowledge/search?q=&project=&k=` (MCP `search_knowledge`) returns passages with their file, section and sources, best first: BM25 over sections, claims and journal records, in memory, rebuilt at boot and kept current on every write. English and French, accents ignored. A project sees global knowledge, its entity's files and its own, never another project's. `attic/`, `archive/` and free-text journal lines are not searched.
- Section reads. `GET /api/knowledge?file=&section=` and `section` on MCP `read_knowledge` return one section and the frontmatter.
- The brain map. `GET /api/knowledge/map?project=` (MCP `brain_map`): one line per file the caller can see.
- The context call. `POST /api/context` (MCP `get_context`) takes the text of a request and returns the passages it needs, inside a token budget, and a map of related knowledge left out. No model call. An empty answer when nothing is relevant. A passage is not sent twice in a session. `POST /api/tasks/claim` and MCP `start_mission` return the same for the mission. By default the request text is not stored; `data/context-log.jsonl` records what was served, for 90 days, and the memory health block reports it.
- A French to English glossary for search (`hub/lib/glossary.js`), applied to the question only, so a French question finds notes written in English.
- The setting `store_prompts_days` (global, default 0, 365 at most). Above 0, the hub keeps the text of context calls in `data/context-prompts.jsonl` for that many days, outside the brain and outside git. Back at 0, the file is deleted within the hour.
- `connectors/claude-code/context-hook.js`: a `UserPromptSubmit` hook that makes the context call on every prompt in Claude Code. If the hub is slow or absent, the prompt goes through without it.
- The setting `require_capture` (global, default off). When on, an agent closing its own mission `done` must have a journal record under it or send `nothing_learned: true`. The boss's closes and approvals are not affected.

### Changed
- `context-hook.js` also runs on `SessionStart` with the `compact` matcher and clears the hub's no-repeat memory for that session, so passages lost to a compaction can be served again. **Add the `SessionStart` entry from `connectors/claude-code/README.md` to your settings.** Other `SessionStart` sources are ignored.
- A `POST /api/context` with `reset: true` and an empty `request` is logged as a reset and no longer counts as a call.
- **The hub refuses to start with neither `BUREAU_TOKEN` nor `BUREAU_BOSS_TOKEN`, a placeholder in either, or the two set to the same value.** Strict mode with no `BUREAU_TOKEN` is the end of the upgrade and boots. `BUREAU_ALLOW_INSECURE_LOCAL=1` is the opt-in for a demo on loopback. The default bind is `127.0.0.1`. See UPGRADING.md, "Before you deploy this release to a live hub".
- **The token is no longer accepted in the query string.** `POST /api/events/ticket` issues a one-use, 60-second ticket for the event stream, carrying the identity and scope of the credential that minted it, and the dashboards fetch images with the header. A scoped agent token gets no ticket, as it gets no stream; a ticket minted before a revoke is dead, and a revoke ends the streams that token held open.
- CORS is same-origin by default, with `BUREAU_ALLOWED_ORIGINS` for the rest. A cross-origin request to `/api/` is refused before the token is read.
- The `rendered` context block has a random boundary per response and quotes brain text with `> `, so a note cannot close it or forge a label.
- A 500 answers `internal error`; the detail goes to the server log.
- `state.json`, its backups and the prompt log are `0600` in a `0700` folder, existing files included, on POSIX.
- Sol's digest opens with the health block, and anything in `attention` becomes an item or a message to the boss.
- `test/memory-eval.sh` checks recall@5 as a floor (at or above the recorded 0.875) instead of an exact match, so a better score passes.
- **Cutover of a journal day.** The first capture on a day whose file is v0.2 free text moves that file to `journal/<yyyy-mm-dd>.v02.md` (git mv, its own commit, content untouched) and starts a `format: 0.3` file.
- The claude-code and cowork charters, and Sol's, capture with `POST /api/journal` instead of appending journal lines; Sol's digest reads records with `GET /api/journal`.
- **Curated compartments are hub-enforced.** `POST /api/knowledge` and MCP `write_knowledge` to `knowledge/`, `recipes/` (global and entity), `entities/<slug>/PROFILE.md` and `attic/` answer 403 unless the author is `human` or holds the `librarian` or `curator` role. Nothing is written or committed on a refusal. `journal/`, `daily/`, `projects/` and the rest stay open.
- `librarian` is now a role like `lead` and `critic`: once any agent has roles in settings, it comes from settings only, for the digest carve-out too. **If your settings hold roles, add `librarian` to your librarian's entry (and `curator` to any agent that files knowledge with you) when you upgrade**, or the librarian can no longer park its digest or write `knowledge/`. With no roles in settings, the tags work as before.
- Review evidence moves out of the brain: the docs now point screenshots at the work store instead of `deliverables/`.
- **No approval with undecided items.** Approving a mission (to `done` or `approved`, or closing it with `approved_in_session`) is refused while any of its items is still `proposed`, on every door: dashboards, review links, MCP. Give every item a verdict first. Missions without items are unaffected.
- The hub loads `hub/.env` itself (`hub/lib/env.js`), whatever folder it starts in, with the rules `start.sh` had: the host's environment wins, then the file. Values read the way `sh` read them when `start.sh` sourced the file: quotes over several lines, `\"` escapes, and `$NAME` from earlier lines (a `BUREAU_POKES` built from `POKE_*` lines keeps working). `node server.js` is the start command everywhere; `start.sh` now just runs it. `BUREAU_ENV_FILE` points the hub at another file.
- A backslash in a brain path is a separator on every OS, and paths in answers, events and commit messages always use `/`.
- Bad brain and work paths answer 400 instead of 500.

### Fixed
- **We no longer ignore 70% of the desktop market.** A few of you pointed out, with varying amounts of sarcasm, that `sh start.sh` is not a plan for Windows. Fair. The hub now reads its own `.env`, so `node server.js` starts it on Windows, macOS and Linux, and CI runs the conformance suite on Windows on every push. The quickstart turned out to be the small problem: on Windows the hub started with no token, Windows line endings broke the linter, and backslashes broke the links. All fixed, listed below. I don't own a Windows machine, so if it breaks on yours, tell me what you ran.
- Without `sh`, the hub never read `.env`, so a plain `node server.js` started with no token and an open API.
- A brand-new hub stopped before its first change could never start again: it had written its daily backup but no `state.json`, and backups without a state file refuse the boot. A fresh hub now writes its empty `state.json` at once. Found by the new Windows CI job, but true on every OS.
- brain-lint reads files with Windows line endings or a BOM like any other; it used to report them as missing frontmatter and refuse every write to them (422).
- brain-lint keyed files with `\` on Windows, so every path wikilink read as dangling and valid writes were refused.
- A BOM at the top of a `format: 0.3` journal day no longer hides its format and triggers a false cutover.
- Names Windows cannot hold are refused in the brain, the work store and project ids, on every OS: `CON`, `NUL`, `COM1` and the rest, `: < > " | ? *`, a trailing dot or space, `~1`-style short names, and `.git` in any case. They used to be written, then refused by git, which left the intake sweep stuck.
- The brain gets a `.gitattributes` (`* -text`, so git keeps the exact bytes the boss approved) and a `.gitignore` for OS clutter (`Thumbs.db`, `desktop.ini`, `.DS_Store`), committed once by the hub. `core.longpaths` is on.
- A state save that Windows refuses for a moment (antivirus or an indexer holding the file) is retried instead of crashing the hub.
- The startup lock is touched every 30 seconds, and a lock left untouched for 2 minutes is stale even if its pid now belongs to another process (Windows reuses pids). Closing the console window on Windows saves pending state.
- The hub finds `git.exe` on the PATH, never in the brain folder, and says clearly at boot when git is missing.
- The boot warnings lost their emoji and suggest a token command that works without openssl.
- The repo has a `.gitattributes`, so a Windows clone keeps the scripts and fixtures with LF endings. `hub.sh` and `project-of.sh` read token files saved by Notepad.
- A young brain answers short questions. Below the 620 chunks the floors were set on, they now shrink with what a rare word can score there, and an unknown word no longer outweighs the known ones. A long question sharing one word with a note still gets nothing.
- `miss` is no longer true when every relevant passage was held back as already sent in the session, so the memory health block stops counting repeats as misses.

## [0.2.0] - 2026-10-01

Safety for people who run Bureau themselves, settings for how approval works, a readable and clickable office, and the first CI.

### Security
- A review or answer link could fetch any image in the brain, other entities' included, and ignored its expiry. It now serves only the images its own mission cites, while the link is live (#84).
- `hub.sh` no longer defaults to the author's hub: it reads `BUREAU_URL` or `~/.bureau-url`, and refuses to run with neither (#96).

### Added
- Settings: `GET` and `PATCH /api/settings`, global, per project and per agent. `approval` (`dashboard`, `in-session`, `critic`) decides how boss-gate work closes; `approved_in_session` carries the boss's quoted words; roles in settings govern `lead` and `critic` once configured; `notify` decides what pings Discord. With no settings, nothing changes (#91).
- The mission log keeps `from` and `to` on every status change, never credits an update to "unknown", and tags the boss's entries with a `kind` (#99).
- Office: clickable agents, desks, board, shelf and boss door, with a keyboard path; an icon legend in the HUD; human sentences in the ticker; whole-number scaling in the mini card; a regression guard for bounds and palette (#89).
- Brain Format: a one-line `summary:` on authoritative files, a `## Now` section on every STATE.md, a `specs/` compartment with sourced rule ids, all linted. Three specs of Bureau itself in `docs/specs/` (#92).
- A memory eval harness (`test/memory-eval`) measuring recall against a hub (#93).
- A Docker image (node:22-alpine with git), compose, and release images on `ghcr.io/mahoudeau/bureau` from release tags; `server.json` for the MCP registry (#94).
- CI on every PR: conformance, brain lint, pokes, notify, storage, and the office guard (#87, #89, #91).
- `llms-install.md`, an install guide written for AI assistants (#87).
- Pair mode documented: an approval in the session closes the mission, quoting the boss (#88). The MCP instructions teach reading the brain before the code (#98).

### Changed
- `start.sh`: the host's environment wins over `hub/.env`, which only fills what is unset; `HOST` from `.env` is honored (#97).
- A fresh brain gets an empty first commit, so git stops logging about an empty repo (#97).
- An update that changes nothing it refuses: a refused PATCH no longer leaves a raised gate or filed items behind (#84).

### Fixed
- The conformance suite on macOS bash 3.2: two checks mangled their JSON and one passed by accident (#85).
- The office: desks no longer swap nameplates, folders and emotes sit on the sprite, the review pile rests on the mat, walkers take the aisles, the HUD and ticker no longer cover the scene, one draw loop instead of stacked ones (#89).
- `pokes.sh` no longer flakes on a sweep ring in flight (#97).

### Storage (#86)
- `state.json` carries `schema_version`. The hub runs ordered migrations on boot and keeps the previous file as `state.json.pre-migrate-<ts>` first. A file without the field is version 0 and migrates to 1.
- Rolling backups of the state: `state.json.bak.1` (newest) to `.bak.24`, one per hour, plus a daily snapshot `state.json.daily-YYYY-MM-DD`, seven kept. Tunable with `BUREAU_BACKUP_INTERVAL_MS`, `BUREAU_BACKUP_KEEP`, `BUREAU_DAILY_KEEP`.
- The new `GET /api/health` reports `version` and `schema_version`, behind the token. `GET /health` stays public and shows liveness only.
- `hub/version.js`, the single place the version lives. The MCP door's `serverInfo` reads it too.
- `test/storage.sh`, a self-contained check of everything above.
- State writes are fsynced before the rename.
- A shutdown (SIGINT, SIGTERM) flushes a pending write instead of dropping it. Before, a write inside the 100 ms debounce window was lost.
- A `state.json` that does not parse no longer boots the hub on empty state. The hub refuses to start, says why, and keeps the bad file as `state.json.corrupt-<ts>` (one copy per distinct bad file). The file stays in place, so every restart refuses until it is fixed or restored.
- A missing `state.json` next to existing backups refuses to boot instead of starting empty.
- A `state.json` written by a newer Bureau (higher `schema_version`) refuses to boot instead of being read by code that does not know its shape.
- The startup lock treats a pid owned by another user (EPERM) as alive, not stale.

## [0.1.0] - 2026-09-23

The baseline: what Bureau was when versioning started. Everything here predates this file.

### Hub
- Zero-dependency Node server (`hub/server.js`), plain `node:http`, one bearer token. JSON state in `data/state.json` with atomic writes, a startup lock (`data/hub.lock`) so one process owns a data dir.
- Mission queue with claim and lease. An expired lease returns the mission to the queue, reserved for its last holder. Cowork reservations lapse after `BUREAU_RESERVATION_TTL_MIN`; others keep until claimed.
- Projects as the unit of concurrency: capacity per project (1 by default), spillover across projects, `all_busy` when every desk is taken, claim by id bypasses. `goal:` missions do not occupy a desk. Projects carry an optional entity wall and repo URL; create, relabel, rename (moves missions and the brain folder), delete when empty.
- Statuses `queued`, `claimed`, `in_progress`, `blocked`, `review`, `done`, `failed`, `discarded`. Blocked pauses the lease.
- The gate: missions are `gate: boss` by default or `gate: critic`. Only the critic, the lead or the boss parks a boss-gate mission in review; only the boss moves it out. The librarian may park its own digest. Roles come from roster capability tags, never from names.
- Capability links: single-use approve, send-back and answer links, so the boss rules from any channel without the token. Itemized review with per-item verdicts. A read-only mission record page at `/m/<token>`.
- Roster with heartbeats and a generic activity vocabulary. Sub-agent fleets ride the parent's heartbeat and never join the roster. Roster curation with `DELETE /api/agents/:name`. Capability changes are logged with before and after.
- Message bus with broadcast and directed messages, `GET` and `POST` inbox forms.
- Knowledge brain: markdown and whitelisted attachments committed to a git repo with the agent as author. Files dropped or edited by hand are swept into git on a timer.
- SSE event stream at `/api/events`.
- MCP door: a capability URL that lets chat apps with no shell work missions under the same rules.
- Outbound pokes (the summoner): webhooks on task transitions, plus a standing-work bell driven by the sweep. Optional Discord mirror.

### Views
- The flat dashboard at `/`, and the v2 board at `/v2` (swimlanes, peek panel, the Desk rail, awaiting-merge panel, themes including Retro Corporate) with a living style guide at `/v2/styleguide`.
- The pixel office at `/office`: a Game Boy-inspired renderer of the same SSE stream, with an assembled cast drawn from boss-drawn parts.

### Specs and tools
- The agent protocol (`docs/protocol.md`) and the Bureau Brain Format (`docs/brain-format.md`), Apache-2.0.
- `brain-lint` (`hub/tools/brain-lint.js`) and its acceptance test `test/brain-lint.sh`.
- `test/dummy-agent.sh`, the curl-only conformance script, and `test/pokes.sh`.

[Unreleased]: https://github.com/mahoudeau/bureau/compare/v0.4.0...HEAD
[0.4.0]: https://github.com/mahoudeau/bureau/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/mahoudeau/bureau/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/mahoudeau/bureau/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/mahoudeau/bureau/releases/tag/v0.1.0
