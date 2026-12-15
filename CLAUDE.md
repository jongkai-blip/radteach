# RadTeach (影像醫學部自學推播平台)

A radiologist runs this platform on their own Mac to teach trainees. It posts self-study cases to a LINE group on a schedule; trainees open an encrypted link, look the cases up in PACS, and send back reports. The user is a physician, not a developer.

Read `dev/HANDOFF.md` next: it has the current state and what is still open.

## Rules that must not be broken

**Patient data.** `~/radteach/data/` on the Mac holds chart numbers, diagnoses and trainee reports.

- Never read, print, copy, search, zip or upload anything in `~/radteach/data/`. That includes `db.json`, `backups/`, `media/` and `server.log`. If a log is truly needed to solve a problem, ask the user first.
- Never call the APIs that return case or report content: `/api/state`, `/api/cases`, `/api/reports`, `/api/discussions*` (LINE group chat with chart numbers), `/api/export/*`.
- Status comes from `/api/health` only (numbers and names of rotations and LINE groups, no case content). `POST /api/tunnel/test` and `POST /api/tunnel/restart` are also safe: they return only the webhook tunnel status.
- The admin page at http://localhost:8787 shows chart numbers and diagnoses on most screens. Do not screenshot or scrape it. Open it for the user with `open` and tell them what to click.
- Do not start a Claude Code session with `~/radteach` as the working folder, and do not run recursive searches from the home folder.

**Cases are never lost.** An update must not remove or change the user's cases. Never delete, move or overwrite `~/radteach/data/`. Before publishing any new platform version, run `dev/upgrade-rehearsal.js` (below) and confirm it passes.

**This repository is public.** It is the GitHub Pages site. Never commit anything taken from `~/radteach` (especially `data/`), API keys, the LINE channel secret, or the LINE official account ID. Build packages only with `dev/build-package.sh`, which refuses to package the live folder.

**Merging and publishing need the user's say-so.** Do not merge a pull request, or push to `main` or `gh-pages`, unless the user asks in their own words.

## Where things are

| What | Where |
|---|---|
| This repo (public site + installer + packages) | `jongkai-blip/radteach`. GitHub Pages serves the **`gh-pages`** branch (not `main`) at https://jongkai-blip.github.io/radteach/. `gh-pages` is kept identical to `main` |
| Student decoder page | `index.html` at the repo root. Must stay identical to `public/student/index.html` and `github-pages/index.html` inside the package |
| Installer | `install.sh` downloads `download/radteach-latest.zip` from Pages, unzips it into `~`, runs `~/radteach/install.sh` |
| Setup helper for the Mac | `finish-setup.sh` (updates, explains `/api/health`, opens LINE pages, retests the webhook) |
| Platform source | Only inside `download/radteach-vX.Y.Z.zip` (top folder `radteach/`: `server.js`, `lib/`, `public/`, `tests/`, bundled `node_modules`). There is no separate source tree |
| Running platform on the Mac | `~/radteach` (code), `~/radteach/data` (patient data), `~/radteach/bin/cloudflared` |
| Background service | launchd agent `tw.radteach.server` (`~/Library/LaunchAgents/tw.radteach.server.plist`), starts at login |
| Admin page | http://localhost:8787 (this Mac only). API calls need the header `x-radteach: 1` |
| LINE webhook | port 8788 behind a cloudflared quick tunnel. The public address changes at every restart; the platform saves the new one into LINE by itself |

## Checking status on the Mac

```bash
curl -s -H 'x-radteach: 1' http://localhost:8787/api/health
```

What to read in the answer:

- `version`, `counts.cases` (note the case count before and after any update: it must not drop).
- `line.configured`; `webhook.status` (`up`), `webhook.endpoint`, `webhook.setAt`, `webhook.test.success` and `webhook.test.active` (`active=false` means the Webhooks switch in LINE Official Account Manager is off).
- `rotations[]`: `groupBound`, `plan` (cases and sessions per group; `notScheduled` and `waitingClerkDates` should be 0), `intros` (how many sessions have a Claude-written, teacher-written or default intro).
- `ai.enabled`, `ai.hasKey`, `ai.autoIntro`, `ai.introJob`; `recentErrors`.
- `discussions`: `open` (still collecting replies), `drafted` (Claude's draft waiting for the teacher), `added`, `dismissed`, `lastMessageAt`.
- `links` (v1.4.3): `format` (`v2`), `limit` (1000), `relinkPending` (sent slots whose old link was too long and are still waiting for the 連結修正版 re-send), `relinkSent`, `relinkLastAt`; `buttons` (v1.4.4): `enabled`, `ok` (last LINE format check of the link-button card: true, false, or null before the first push), `at`, `error`, `fallbacks` (pushes that went out with text links instead).
- `webReport` (v1.4.5): `enabled` (the 系統設定 switch), `available` (the tunnel is up, so new pushes carry a report address), `received` (reports that came from the website), `lastAt`, `refused` (submissions turned away since the last start).

After a restart the tunnel needs 20–60 seconds. A result counts only when `webhook.test.at >= webhook.setAt`. Known wart: if saving the address into LINE fails once at startup, the platform's 10-minute check repairs LINE but never fills `setAt`, so health keeps looking unfinished. `POST /api/tunnel/restart` (or the 「🔄 重建」 button in 系統設定) clears it.

## Changing the platform

```bash
dev/unpack-source.sh                      # unpacks the latest package into .work/radteach (not tracked by git)
# edit .work/radteach/… ; bump the version in server.js (VERSION) and package.json for a release
(cd .work/radteach && node tests/run-tests.js)   # everything must pass
dev/build-package.sh                      # runs the tests, writes download/radteach-vX.Y.Z.zip + radteach-latest.zip, syncs index.html
node dev/upgrade-rehearsal.js download/radteach-v<previous>.zip download/radteach-v<new>.zip   # cases must survive the update
```

- The platform's tests use temporary folders, random ports and simulated LINE and Claude servers. They do not touch `~/radteach`. On macOS they may pop up a few test notifications.
- If a screen under `public/` changed, also run `node dev/ui-smoke.js "$PWD/.work/radteach" /tmp/shots` when Playwright is available.
- Install a build on this Mac the same way the installer does (keeps `data/`): `unzip -oq download/radteach-vX.Y.Z.zip -d ~ && bash ~/radteach/install.sh`. Check `/api/health` before and after.
- Publishing for everyone (the public installer and the student decoder page) takes two steps, each only when the user says so: merge the pull request into `main`, then fast-forward `gh-pages` to it with `git fetch origin && git push origin origin/main:gh-pages` (never force). Pages rebuilds about half a minute after `gh-pages` moves. Confirm by downloading `https://jongkai-blip.github.io/radteach/download/radteach-latest.zip` and reading the version in its `radteach/package.json`. A merge into `main` alone changes nothing on the public site.
- Claude API code lives in `lib/ai.js` and uses the official SDK bundled in the package. Only de-identified diagnosis text is sent (see `deidentify`); chart numbers never leave the Mac. Keep it that way.

## How the platform schedules and posts (v1.5.2)

- A rotation (梯次) is one month of trainees. Categories belong to the first-month or second-month course; first-month trainees get `setA`, second-month ("資深") trainees get `setB` when the rotation has them.
- A session is one time slot for one group: 8–10 cases by default (`sessionMin`/`sessionMax`), one category, split along learning units. All cases of the month's course are scheduled; too many raises the session size, too few spreads sessions over the workdays.
- 大六 (clerk) week cases: only coronary artery disease, myocardial infarction and ECMO. A case counts when its diagnosis matches 「🎓 大六週個案關鍵字」 in 系統設定 (`settings.clerkKeywords`; English keywords of 3 letters or fewer must match a whole word, so `mi` does not match MIA) and does not match 「不算大六週個案」 (`settings.clerkExclude`, e.g. `aortic dissection`, `coronary sinus`). `ami` is deliberately left out (acute mesenteric ischemia). Aorta and other cardiac cases are scheduled normally. The user set this rule on 2026-11-29.
- If the rotation has clerk dates (「🎓 大六醫學生在科日期」), clerk cases go only on those dates, pooled into their own sessions across categories. If it has none, or none of them is still free (the clerk week is over), they are scheduled like the other first-month cases. `/api/health` shows `plan.clerkCases` and `plan.clerkHeld` (true = held for clerk dates); `waitingClerkDates` is above 0 only if the clerk dates cannot hold them all.
- The old per-category 「只在大六日期」 tick still works the same way (whole category), but no category has it by default. Upgrading to v1.3.2 unticks 心臟大血管 once and saves `data/backups/db-before-v1.3.2-<date>.json` first.
- Welcome words appear only when someone joins a rotation's LINE group: the platform replies to LINE's `memberJoined` event with the text in 「⚙️ 系統設定 → 👋 新成員歡迎詞」 (`settings.welcome`; `{名字}`, `{梯次}`, `{時間}` are filled in; the rotation passphrase is never sent). A reply costs no LINE quota. The two daily session posts never carry a welcome: Claude is told not to write one, and `stripWelcome` removes any 歡迎/welcome clause from Claude-written intros (teacher-written intros are left as they are). `/api/health` shows `welcome.enabled`, `sent`, `members`, `lastAt`. Added in v1.3.3 at the user's request (2026-11-29).
- Intros never mention the weather. They are written days or weeks ahead and Claude gets no weather data or posting date, so any weather remark was made up. Claude is told not to mention weather, season, date or holidays, and `stripWeather` (`WEATHER_RE` in `lib/intro.js`) removes weather and season clauses from Claude-written intros. The list avoids words that collide with medicine (中風, 陰性, 冷結節, snowman sign, 低溫治療). At every start, saved unsent Claude intros are cleaned the same way; one left with only a greeting is cleared and rewritten. `/api/health` shows `weather.introsCleanedAtStart` and `welcome.introsCleanedAtStart`. The user chose removal over real weather on 2026-11-29.
- Group discussions become new cases (v1.4.0, asked for by the user on 2026-11-29). The teacher posts a chart number in a rotation's bound LINE group **from their personal LINE** (LINE never delivers messages the official account itself sends). The user chose this, together with: any chart number starts a discussion, Claude's result is only a draft the teacher confirms, and only discussions from now on (there is no LINE API for past chat). `lib/discuss.js` groups messages: a chart number opens or joins the discussion for that number; a quoted reply joins the quoted discussion; any other message joins the group's most recently started discussion for 14 days, until it is added or dismissed. Numbers next to lab names or units (PLT 150000/uL) are not chart numbers. After 24 quiet hours (`RADTEACH_DISCUSS_QUIET`) `summarizeDiscussion` in `lib/ai.js` drafts diagnosis, basis, teaching points, modality and confidence. Before sending, the chart number becomes [本病例], other chart numbers become [另一病例A], speakers become 出題者/學員N, LINE names, @mentions and names before 學長, 醫師, 先生 and similar become labels or [姓名], dates become day numbers, and `deidentify` runs last, so chart numbers, names and 5+ digit numbers never leave the Mac. Images are noted only as [圖片]. The teacher confirms on 「💬 群組討論」. A new case is added to the discussion's rotation's `excluded` list (those trainees already discussed it) and rotations starting later are re-planned; if the chart number is already in the case database the teacher can update that case instead. Chat is stored only in `db.discussions`; unsent messages are removed, and chat of handled discussions is cleared after 90 days.
- The rotation passphrase (梯次密語) goes out with the pushes (v1.4.1; the user asked on 2026-11-30: put it in the first push of the month, and announce it again when a trainee joins mid-month). With 「⚙️ 系統設定 → 🔑 把梯次密語放進推播」 ticked (`settings.passInPush`, on by default), the rotation's first push carries the passphrase. Since v1.4.4 it is a separate last message holding only the passphrase, so a long-press → 「複製」 in LINE copies just the passphrase (the user reported on 2026-12-01 that the 🔑 line inside the post could not be copied on the phone; long-press only showed LINE's emoji reactions). The first message says under its title where it is (`PASS_LINE` in `lib/messages.js`); `texts` from `buildBundleMessage` ends with it and `passText` holds it; report feedback in the same push goes before it. After that, the next push carries it once more when someone joins the rotation's LINE group (`memberJoined`), when the teacher presses 「下次推播再公布一次」 beside 「本梯次密語」 on the main page (`POST /api/rotations/announce`), or when the passphrase is changed. The state is on the rotation (`passAnnouncedAt`, `passPending`, `passPendingWhy` = `join`, `manual` or `newpass`) and `passDue` in `server.js` decides. "Next push" means the next one after the join, so a trainee added after the morning push gets it in the evening push. A rotation already running when v1.4.1 is installed is not announced by itself. The join welcome reply still never contains the passphrase: its `{密語}` placeholder becomes a hint about where to find it. `/api/health` shows `rotations[].passphrase` (`inPush`, `announcedAt`, `nextPush`, `why`), never the passphrase itself. Tradeoff, told to the user on 2026-11-30: the passphrase now sits in the same LINE group as the encrypted links, so anyone who can read that group can open chart numbers and diagnoses. Unticking the setting goes back to telling trainees in person.
- Each session gets a short intro. With Claude enabled it is written from the session's diagnoses (background job, and again just before a push if missing); the teacher can edit it; otherwise a default sentence is used.
- When one post carries both groups of a time slot (first-month and second-month), the second-month (資深) group's intro opens with 「給資深的醫師：」 instead of 「各位醫師」 (v1.4.2, the user asked on 2026-11-30). `seniorIntro` in `lib/intro.js` does this when the post is built, so it covers Claude-written, default and teacher-written intros, in the LINE text and the decoder page alike; the saved intro text is not changed. A slot with only the second-month group keeps its intro as written. Claude is also told not to address the second-month group itself.
- A LINE post is: title, `Case 1…N` with case codes, the intro, then the encrypted link(s). Chart numbers and diagnoses exist only inside the links. Long posts are split into several messages.
- Every decoder link is at most 1,000 characters (`LINK_LIMIT` in `lib/messages.js`), v1.4.3. Before that a session had one link; with 8–10 cases it was over 3,000 characters, and on 2026-12-01 the user reported the 08:00 post's link would not open in LINE. Now each session's cases are split into as many links as needed, each labelled `🔓 Case a–b 點連結解碼（需本梯次密語）：` (a session that fits in one link looks exactly as before). Tokens are `v2.salt.iv.ct`: the JSON is zlib-deflated before AES-256-GCM (`encryptPayloadV2`), about half the length of `v1`. The intro is no longer inside the link (it is in the LINE text right above). If one case alone does not fit, its teaching point, then hint, then diagnosis are shortened inside the link with 「…（內容較長，完整內容請問老師）」. The decoder page reads `v1` and `v2`, inflates with its own small zlib decoder (no browser feature needed), and finds every token in pasted text, so a trainee can long-press a whole LINE post, copy, and paste it on the page.
- Link buttons (v1.4.4, the user asked on 2026-12-01 why the links could not be short): the decoder links are no longer written into the LINE text. Since v1.4.7 a push is a single Flex card (`caseCards`/`bubbleOf` in `lib/messages.js`; the user said on 2026-12-07 that the separate text message before the card was redundant). The card holds the title, the 🔑 hint when the passphrase follows, then per group 【組別】topic, `Case 1…N`, the intro and one URI button per link (label like 「第一個月組 Case 1–5」, at most 20 characters), and a closing 「📝 看完請回傳學習報告」 line. A card (bubble) is kept under 25 KB. More bubbles go side by side in one message (a carousel, under 45 KB and at most 12 bubbles), and only then into more messages. `altText` (≤ 400 characters) is the notification preview. No URL shortener: a third-party shortener would store the encrypted case content and break old links if it shut down, so the user was told buttons do the same job without one. Before each push `buttonsUsable` in `server.js` calls LINE's `POST /v2/bot/message/validate/push` (no message sent, no quota); if that fails, or LINE still rejects the push with 400, the push goes out with the text links (`texts`) and a derived retry key. `settings.linkButtons = false` turns buttons off (no UI). Manual copy (`/api/message`), the 「今日」 reply and the 連結修正版 re-send stay text. Not yet seen on a real phone.
- 連結修正版 (v1.4.3): slots sent in the last 3 days by an older version (`linkV` missing) whose old single link would have been over 1,000 characters (`legacyLinkLength`) are re-pushed once, with 「🔁 連結修正版：…」 under the title and the passphrase again if the original post carried it. Only between 07:30 and 21:30 (`RADTEACH_RELINK_WINDOW` for tests), only when the quota guard allows, one push per date, idempotent retry key. Entries get `relinkedAt` and `linkV: 2`; new pushes get `linkV: 2` in `markSent`. `settings.relink = false` turns it off (no UI).

## Reports from the learning website (v1.4.5)

The user asked on 2026-12-02 for a second way to hand in reports: press 送出 on the decoder page and have the report stored on the Mac for review, alongside the LINE-group route (which is unchanged).

- Every push payload carries `w` (the report address, `<tunnel url>/s/api/report`) and `wt` (minutes since 1970) while the tunnel is up and `settings.webReport` is not false. The decoder page keeps the newest address per rotation salt (`localStorage` `rt.ep`) and the salt of each case code (`rt.codes[].s`).
- After 「產生報告」 the page shows 「✅ 直接送出給老師」 only when it knows an address and the passphrase for that case's rotation; otherwise only the LINE buttons. The page encrypts `{rid, code, name, role, findings, diagnosis, reflection, images[], at}` with the rotation key (PBKDF2-SHA256 150k → AES-256-GCM, `encryptReport` in the page's CRYPTO block) and POSTs `{v:'r1', s, iv, ct}` as `text/plain` (a simple CORS request, no preflight).
- `handleWebReport` in `server.js`, on the webhook port only (the tunnel), does the following:
  - Finds the rotation by salt and decrypts with `cipher.decryptReport`. A failed decryption means a wrong passphrase or tampering (403).
  - Checks: the rotation is not archived or expired, the case code exists, a name is given, and findings or a diagnosis is filled in. Images must be real pictures (`saveImage`), at most 4, and the body at most 25 MB (413, read via `Content-Length` and drained so the browser gets the message).
  - Allows 60 submissions per 10 minutes per `CF-Connecting-IP`. A repeated `rid` returns `duplicate`.
  - Stores the report with `createReport({source: 'web'})`, so it is auto-graded and shown on 「📝 報告批閱」 as 「🌐 學習網站」. Feedback goes back to the rotation's LINE group as usual.
  - Responses hold only `ok`/`id` or an error sentence, never case content. Every other path on the webhook port still answers 404.
- Cloudflare sees only ciphertext. The tunnel address changes on restart; links pushed before a restart point to the old address, and the page tells the student to type 「今日」 (fresh links) or use LINE.
- Browser check: `node dev/web-report-smoke.js "$PWD/.work/radteach"` (Playwright).

## Images posted in the LINE group (v1.4.6)

The user asked on 2026-12-02 how to read a resident's reply that was only an image crop, and to merge it into the teaching material.

- A LINE image from someone with a report in the last 30 minutes is attached to that report. Otherwise it goes to `db.pendingImages`, which 「📝 報告批閱」 shows at the top under 「🖼️ LINE 上收到、尚未配對的圖片」; click an image to enlarge it.
- 「📝 建立成報告」 (`POST /api/pending/report {id, code, name}`) creates the resident's report from the image (`source: 'line'`, `imageOnly: true`, text fields empty, rotation found from the group). The teacher reads the image and grades by hand.
- 「📚 加到個案教材」 (`POST /api/cases/images/add`) stores teaching images on the case as `case.images[]` = `{file, at, from, by, note}`, at most 12:
  - from a pending image (`pendingId`): the file moves to the case;
  - from a report image (`reportId` + `file`): the file is copied to `case-<random>.ext`, because `/api/reports/detach` deletes report files.
- `POST /api/cases/images/delete` removes an image. The case editor and the report answer panel show the images. Merging duplicate cases keeps both cases' images (`lib/dedupe.js`). `/api/health` → `counts.teachingImages`.
- Images stay in `data/media/` on the Mac. The webhook port does not serve `/media`, and teaching images are not sent to LINE or the decoder page.

## New members get a catch-up (v1.4.8)

The user asked on 2026-12-14, before adding a medical student mid-month, for the cases and passphrase to be sent again whenever someone joins (new members cannot see messages from before they joined).

- On `memberJoined` in a bound group, `greetNewMembers` in `server.js` sends one **reply**, which costs no quota and has a limit of 5 messages:
  - first, the welcome text, with a line 「🆕 下面補傳本梯次到目前為止的 N 節個案…」 added (just a short line if the welcome is off);
  - next, the catch-up cards;
  - last, a message holding only the passphrase.
  The passphrase is included only when `passInPush` is on, and the welcome's `{密語}` then says 「在下面最後一則，長按就能複製」.
- The catch-up cards come from `M.buildCatchUp`: one card per slot already sent (status `sent`), plus sent instant cases, oldest first, the same cards as the original pushes. They go into carousels (12 bubbles, 45 KB each). If they do not fit, the newest are kept and the welcome says how many earlier slots were left out.
- If LINE refuses the cards (400), the same reply token is reused with only the welcome and the passphrase. After a passphrase is sent, `passPending` is cleared (the next push does not repeat it). If the reply fails, or `settings.joinCatchUp` is false (系統設定 switch, on by default), the v1.4.1 behaviour applies: `passPending = 'join'` and the next push carries the passphrase.
- `/api/health` → `welcome.catchUp` (`enabled`, `sent`, `lastAt`, `lastSessions`, `lastOmitted`).

## Old chart numbers in national-ID format (v1.4.9)

The hospital's old chart numbers are the patient's national ID: one letter, then 1/2/8/9 or A–D, then 8 digits. Before v1.4.9 the importer only knew 6–10 digit numbers.
- On 2026-12-15 senior trainees saw an answer like 「Miliary TB. CXR.」 followed by nine lines of other patients' ID-format numbers, diagnoses and dates.
- What had happened: consecutive lines without a recognised number are appended to the previous case's diagnosis, so those nine cases were never created and one answer held them all. After a blank line, such lines are dropped instead.

What v1.4.9 does:
- **Recognition.** `ID_CHART`, `chartRegex` and `normalizeChartNo` in `lib/importer.js` recognise this format in imports (free text and tables, even with a custom `chartPattern`) and in group discussions (`lib/discuss.js`), and store it upper case (also in `upsertCase`). `deidentify` removes it before anything goes to Claude.
- **One-time repair at start** (`db.idChartFix`). `lib/repair.js` → `findIdContamination` finds cases whose diagnosis has an ID-format number of another patient on line 2 or later, and the server then:
  - saves `data/backups/db-before-v1.4.9-<date>.json`;
  - cuts the diagnosis back (the original text stays on the case as `diagnosisBeforeIdFix`);
  - re-parses the cut lines with the importer into new cases (`idFixFrom`), skipping chart numbers already in the library. A new case keeps the original case's category only when that category came from a section heading (`catSource: 'header'`); otherwise each line is classified on its own, and Claude re-classifies them when auto-classify is on;
  - re-plans unsent slots.

  A case whose diagnosis starts with such a number is not changed; it is listed in the log for the teacher.
- **更正版 (corrected re-push).** Slots sent in the last 3 days that contain a repaired case are re-pushed once (`fixPending` → `fixedAt`), using the same window, quota guard and retry-key rules as the 連結修正版.
- `/api/health` → `idChartFix` (numbers only).
- Lines that were dropped (after a blank line) were never stored, so only re-importing the original files brings them back. Duplicates are merged.

## Imported originals are kept on the Mac (v1.5.0)

On 2026-12-15 the user was not sure they still had the original txt/docx files and said the Mac should keep them. Before v1.5.0 the platform parsed uploads in memory and kept only the cases, so lines dropped by older importers (see v1.4.9) could only come back from the user's own copies.

- `POST /api/import/parse` (`server.js`) now also calls `keepImportFile`: the bytes go to `data/imports/<id>.<ext>` (folder 700, file 600), one copy per SHA-256. `db.importFiles[]` holds `{id, name, file, sha, size, at, lastReadAt, rows, committed, committedAt}`. Every preview row carries `importId`.
- `POST /api/import/commit` marks the files of the committed rows as `committed`. Files that were only previewed are deleted after 3 days (`pruneImportFiles`, on every parse and at start).
- `POST /api/import/reparse {id}` parses a kept file again with the current importer. `markDuplicates` flags rows already in the library (`duplicateOf`, flag 「已在個案庫」); the admin page leaves those unticked. `POST /api/import/files/delete {id}` removes the file and its record; cases stay.
- Admin: 「📚 個案庫」 shows 「📂 匯入過的原始檔」 with 「🔁 用最新規則重新讀取」 and 刪除. `/api/state` sends only `id, name, size, at, lastReadAt, committedAt, rows, committed` (no file path or hash); `/api/health` → `counts.importFiles` (committed files, a number only).
- Files imported before v1.5.0 were not kept. Each case's file name is in 「編輯」 → 「來源：」, which the user can search with Spotlight.
- `data/imports/` holds chart numbers and diagnoses: the same rules as the rest of `data/` apply (never read, list, copy or upload it).
- Tests: `tests/importfiles.js`.

## Reports ask for the diagnosis basis (v1.5.1)

On 2026-12-15 the user asked for one free-text question on the trainee report: 「本次個案的診斷依據？是病理報告還是實驗數據，還是只有影像報告？」.

- Student page (`public/student/index.html`): textarea `#rBasis` under 「診斷」.
  - If it is left empty, 「產生報告」 asks once with `confirm()` and still lets the trainee go on.
  - The report image shows a 「診斷依據」 section, and the encrypted web report carries `basis`.
- **LINE report text.** `reportText` adds `診斷依據：…` as the **last** line, and only when it is filled. An older Mac (v1.5.0 or earlier) does not know this label, so it appends the line to 心得. 診斷 stays clean and the auto-grade is not changed.
- **Parser.** `lib/reports.js` reads the labels 診斷依據 / 確診依據 / 診斷根據 / basis in any order. The 診斷 field is not affected.
- **Server.** Every intake path stores `basis` on the report: web, LINE, LAN, paste/import and manual. It is limited to 4,000 characters.
  - The teacher can edit it in 「📝 報告批閱」 (`/api/reports/save`); editing it does not regrade.
  - It is not graded and not sent anywhere.
- Tests: `tests/unit.js` (parser, report text, grading unchanged), `tests/webreport.js` (web + LINE + edit), `tests/integration.js` (LAN). `dev/web-report-smoke.js` fills the field and checks the reminder.

## Send buttons on the student page (v1.5.2)

On 2026-12-15 the user said trainees had trouble sending their reports. The send button was not obvious: it sat under the report image, which is very tall on a phone once screenshots are added, and it was the same size and color as the LINE buttons. The user asked for a bigger button, at the top and at the bottom.

- `#outBox` now has a big green full-width button (`.btn.big.pulse`) **above** the report preview (`#webSubmitTop` / `#submitTop` for the LAN portal) and **below** it (`#webSubmitBtn` / `#submitBtn`).
  - After 「產生報告」 the page scrolls to the preview, so the top button is on screen without scrolling.
  - The pulse stops when a button is disabled and under `prefers-reduced-motion`.
- The two buttons share one handler (`webSubmit` / `lanSubmit`) and are kept in step by `setSendBtns`; messages go to both `.webMsg` places (LAN: `#lanMsgTop` and `#outMsg`).
- After a LAN send succeeds, both buttons stay locked on 「✅ 已送出」. Before, the button was re-enabled and could send an empty duplicate.
- A hint under 「產生報告」 says the report still has to be sent.
- Checked by `dev/web-report-smoke.js`: the top button is in the viewport right after 「產生報告」, both are at least 50 px tall, clicking the top one sends, and both show the result. The LAN mode was checked in Chromium by a scratch script; there is no permanent test for it.

## Working with this user

- Do things yourself on the Mac. When something needs a click, open the page (`open "https://…"`) and say in one sentence what to click. Do not ask the user to paste output you can fetch yourself.
- Keep answers short and concrete, and answer the question that was asked first.
- Test before you present: run the real functions in Node and show the actual output. Say plainly what was not tested.
- The admin page and LINE messages are in Traditional Chinese; quote labels exactly as they appear on screen (for example 「👥 梯次與群組」).
