# Publishing AI Point of No Return

How to put the game online so anyone can play it in a web browser, how to offer downloadable versions, and how to switch on the shared online leaderboard.

The short version: **upload the web build to itch.io as an HTML game.** It's free, it takes about ten minutes, and players get a link that runs the game right in their browser, with nothing to install.

---

## 1. Make the web build

You can skip this step the first time: `DryCityCombat_web.zip`, sent with this project, is a finished web build of this version, ready to upload. Do this step whenever you change the game.

1. Open the project in **Godot 4.7.1** (the editor version and the export templates have to match).
2. Install the export templates once: **Editor → Manage Export Templates → Download and Install**. It's a large download (around a gigabyte), and you only need it once per Godot version.
3. **Project → Export…** The **Web** preset is already set up in `export_presets.cfg`. It uses the Compatibility renderer and **no threads**, so it runs on itch.io, GitHub Pages and Netlify without special server settings.
4. Click **Export Project**. Choose an **empty folder outside the project folder** (for example `Desktop/DryCityWeb`), keep the file name `index.html`, untick **Export With Debug**, and save.
5. Zip the **contents** of that folder, not the folder itself, so `index.html` sits at the top of the zip.
   - Windows: open the folder, select every file, right-click, then **Send to → Compressed (zipped) folder**.
   - Mac: open the folder, select every file, right-click, then **Compress**.

The zip holds about nine files: `index.html`, `index.js`, `index.wasm` (the engine, about 40 MB unzipped), `index.pck` (the game itself, about half a megabyte), two audio worklets and some icons. Zipped, the whole thing is around 10 MB.

**Try it before uploading.** Browsers won't run `index.html` by double-clicking it (they block the engine from `file://`). Either:
- click **Run in Browser**: the small HTML5 icon at the top right of the Godot editor, next to the play buttons. Godot serves the game at `http://localhost:8060` and opens it in your browser; or
- run a tiny local server in the export folder and open `http://localhost:8000`:

```bash
python -m http.server 8000
```

---

## 2. Put it on itch.io (recommended)

1. Make a free account at [itch.io](https://itch.io).
2. Open the menu under your name (top right) and choose **Upload new project**.
3. Fill in the basics:
   - **Title**: AI Point of No Return. The **Project URL** fills in by itself (`ai-point-of-no-return`).
   - **Short description**: one line, e.g. *"2060. The water is disappearing. The screens are not."*
   - **Classification**: Games. **Kind of project: HTML.**
   - **Pricing**: No payments (or "Donate" if you like).
4. **Uploads**: click **Upload files**, pick the zip from step 1, then tick **This file will be played in the browser**.
5. **Embed options**:
   - **Embed in page**, with **Viewport dimensions** set manually to **960 × 600** (the game's size).
   - Tick **Fullscreen button**. Leave **Mobile friendly** off: the game needs a keyboard.
   - Leave **SharedArrayBuffer support** off. This build doesn't use threads, so it doesn't need it, and the option is marked experimental.
6. **Details** (optional, but they make the page look finished): a cover image (630 × 500 is the usual size), a few screenshots (the `previews/` folder has three, or use your computer's screenshot tool while playing), genre **Action**, and tags such as *story rich, beat 'em up, 2D, climate, short*. Paste the controls from the README into the description. Mention it's playable with a keyboard on a desktop browser.
7. **Visibility & access**: start with **Draft**, press **Save & view page**, and play it there. When it works, change it to **Public** (or **Restricted** with a password if it's only for your class), and save.

Share the page link (`https://<your-name>.itch.io/<project>`). To update the game later, export again, zip again, and on the project's **Edit** page replace the old upload with the new zip. The link stays the same.

Notes:
- Players click the game once so it gets the keyboard.
- Saves, achievements and the local leaderboard are kept in the player's browser storage (per browser and per site). Clearing site data resets them.
- itch.io's browser games are limited to 1,000 files and 500 MB unzipped; this game is far under both.

---

## 3. Other places to host the web build

**Netlify Drop** (quickest, no account needed to try): open [app.netlify.com/drop](https://app.netlify.com/drop) and drag the exported **folder** onto the page. You get a link at once. Make a free account to keep it.

**GitHub Pages** (good for a class link):
1. Make a new **public** repository on GitHub.
2. Put the exported files (`index.html`, `index.js`, `index.wasm`, `index.pck` and the rest) at the top of the repository. `index.wasm` is about 40 MB, and GitHub's website only accepts uploads up to 25 MB, so push with **GitHub Desktop** or `git` instead of the browser's "Upload files".
3. **Settings → Pages**: under *Build and deployment*, choose **Deploy from a branch**, pick `main` and `/ (root)`, and save.
4. After a minute or two the game is live at `https://<your-name>.github.io/<repository>/`.

Other sites such as Newgrounds and Game Jolt also take HTML5 zips; the same zip works there.

---

## 4. Downloadable versions (Windows, Mac, Linux)

1. In **Project → Export…**, click **Add…** and add **Windows Desktop**, **macOS** and/or **Linux**.
2. For Windows and Linux, tick **Embed PCK** so the game is a single file. Export each to its own empty folder (`DryCity.exe`, `DryCity.x86_64`; macOS exports a `.zip` holding `DryCity.app`).
3. Zip each one and add it to the same itch.io page as a download (leave **played in the browser** unticked, and tick the matching Windows, macOS or Linux box).

These builds aren't code-signed, so Windows SmartScreen shows "Windows protected your PC" (players click **More info → Run anyway**). On a Mac, players right-click the app and choose **Open** the first time. Say so on the page. The web version has neither problem, which is why it's the main one.

---

## 5. Switch on the online leaderboard (optional)

Without this, every player has their own leaderboard on their own device. With it, everyone who plays your upload shares one board per level plus the Full Run board, and the Leaderboards screen shows the online top 10 next to the player's own.

The game talks to a free **Supabase** database.

1. Make a free account at [supabase.com](https://supabase.com) and create a **New project** (any name, e.g. *point-of-no-return*; pick a region near your players; save the database password somewhere, though the game doesn't need it).
2. Open the **SQL Editor**, start a new query, paste this, and press **Run**:

```sql
-- One row per posted score. Board is level1-level4 or run.
create table public.scores (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  board text not null check (board in ('level1', 'level2', 'level3', 'level4', 'run')),
  name text not null check (char_length(name) between 1 and 12),
  score integer not null check (score between 0 and 200000),
  time integer not null check (time between 0 and 86400),
  fists boolean not null default false
);

-- Anyone may read the boards and add a score. Nobody can edit or delete through the game's key.
alter table public.scores enable row level security;
create policy "Anyone can read scores" on public.scores for select to anon using (true);
create policy "Anyone can add a score" on public.scores for insert to anon with check (true);
grant select, insert on public.scores to anon;

-- Keeps the top-10 lookups fast as the table grows.
create index scores_board_rank on public.scores (board, score desc, time asc);
```

3. Find the project's **URL** and **key**. The **Connect** button on the project's home page shows both. The key is also under **Settings → API Keys**: use the **publishable** key (`sb_publishable_…`). Older projects call it the **anon** key (a long string starting with `eyJ`). Either works. **Never** use the *secret* / *service_role* key in the game.
4. Open `scripts/leaderboard.gd` and fill in the two lines near the top:

```gdscript
const ONLINE_URL: String = "https://abcdefghijklmnop.supabase.co"
const ONLINE_KEY: String = "sb_publishable_..."
```

5. Export the web build again (step 1) and upload the new zip (step 2).
6. Test it: finish Level 1. The results line should say *"(also sent online)"*, and **Leaderboards** should show **ONLINE · EVERYONE** with your score. In Supabase, **Table Editor → scores** shows the row.

Good to know:
- **The publishable / anon key is meant to be public.** It ships inside the game, and that's fine: the database rules above only let it read scores and add new ones.
- **Cheating:** like every leaderboard in a game that runs on the player's computer, someone determined could post a made-up score. The checks above stop silly values (names over 12 characters, impossible scores). To remove a bad entry, open **Table Editor → scores**, select the row and delete it.
- **Free projects pause** after about a week with very little activity. Supabase emails a warning first, and you can restore the project from the dashboard. While it's paused the game simply says it *couldn't reach the online board* and keeps scores on the device, so nothing breaks.
- If the board can't be reached at all (no internet, a school network that blocks it), the game behaves the same way: local scores keep working.

To turn the online board off again, set both lines back to `""` and export again.

---

## Before you share it

- **Credits**: put your team's names on the itch.io page. Add a line for the font: *Symbols from DejaVu Sans (Bitstream Vera license)*. The license is in `assets/fonts/DejaVu-LICENSE.txt`.
- **Try a full run in the uploaded version**, in Chrome and in Firefox if you can, before you send the link around.
- **For a school project page**: a short paragraph on the message (where the water goes, who decides, the cost of "effortless"), how long it takes to play, and the controls.
