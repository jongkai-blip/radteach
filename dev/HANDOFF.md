# Handoff: cloud session to a local session on the Mac

Written 2026-11-29 by the cloud session that built v1.3. That session could not reach the Mac, so everything on the Mac was done by the user pasting commands. The user is moving to a local Claude Code session so that Claude can do those steps directly. Read `CLAUDE.md` first for the rules; this file is the state of play.

## What exists

- Pull request [jongkai-blip/radteach#1](https://github.com/jongkai-blip/radteach/pull/1), branch `claude/wizardly-noether-yqgihu`. It contains `finish-setup.sh`, platform v1.3.1 (`download/radteach-v1.3.1.zip`, also copied to `radteach-latest.zip`; v1.3.0 differs only in one label), the updated student decoder page, and this guide (`CLAUDE.md`, `dev/`, `.claude/settings.json`).
- The user asked for the merge and it was done on 2026-11-29: `main` now has all of it (merge commit `7f0fdd5`).
- GitHub Pages deploys from the `gh-pages` branch, not `main`; a merge alone changes nothing on the public site. Publishing is `git fetch origin && git push origin origin/main:gh-pages` and needs the user to say so. Verify afterwards as described in `CLAUDE.md`.
- While the public site is older than the Mac: the public installer and `finish-setup.sh` install the published version, so running either on the Mac would put the older program back (the data folder is not affected). Install from the package file in this clone instead.
- A second pull request, [jongkai-blip/radteach#2](https://github.com/jongkai-blip/radteach/pull/2) (same branch), held the guide correction (the first version said the site is published from `main`) and platform v1.3.2 with the 大六 rule below. The user asked for it to be merged and published on 2026-11-29: `main` and `gh-pages` are both at `be4a0e5`, and the public installer serves v1.3.2.
- After that came v1.3.3 (the welcome message is sent only when someone joins the group; daily intros carry no welcome and no weather), v1.4.0 (LINE group discussions become new cases), v1.4.1 (the rotation passphrase goes out with the pushes) and v1.4.2 (the senior group's intro opens with 「給資深的醫師：」); see `CLAUDE.md`. All four are **published** (2026-11-30): pull requests [jongkai-blip/radteach#3](https://github.com/jongkai-blip/radteach/pull/3) and [jongkai-blip/radteach#4](https://github.com/jongkai-blip/radteach/pull/4) are merged, `gh-pages` = `main` = `ef46ac9`, and the public `radteach-latest.zip` was checked byte-identical to `download/radteach-v1.4.2.zip`. The public installer and `finish-setup.sh` now install v1.4.2.

- 2026-11-30, cloud session: v1.4.1 built on this branch (`download/radteach-v1.4.1.zip`, also `radteach-latest.zip`). It puts the rotation passphrase into the rotation's first push and into the next push after someone joins the group (see `CLAUDE.md`). It was published together with v1.4.2 (below). Whether the Mac runs v1.4.1 or v1.4.2: read `version` in `/api/health`; the cloud session could not check. December's first push is 2026-12-01 08:00 Taipei; if the Mac still runs v1.4.0 then, that push goes out without the passphrase, and after installing v1.4.1 the teacher presses 「下次推播再公布一次」 on the main page to put it in the next one.

- 2026-11-30, cloud session: pull request jongkai-blip/radteach#3 (v1.3.3 to v1.4.1) was merged by the user. Then v1.4.2 was built: when a post has both groups, the second-month group's intro opens with 「給資深的醫師：」 (see `CLAUDE.md`). The user said to deploy it if nothing was wrong ("沒問題就部署"), so it was merged and published the same day. The local Mac session ("RadTeach on the Mac (local session)") was archived at 04:35 UTC that day, before it confirmed any install; the user was given the public installer line to install v1.4.2. Later that day the user said it is installed on the Mac; the cloud session could not read `/api/health` to confirm the version or case count.

- 2026-12-01, cloud session: at 08:08 Taipei the user wrote from their phone 「這個連結太長無法打開」 (eight minutes after December's first push at 08:00), then 「製作完之後幫我在LINE官網重新發佈」 (when it is made, republish it on LINE). Measured with the v1.4.2 code and fake cases: one link per session, 3,100–3,700 characters for 8–10 cases, more with a long intro. LINE's documented limit for links is 1,000 characters. What was done:
  - The student decoder page went to `gh-pages` first (commit `49cf63d`) so trainees could use this morning's post at once: it finds every decoder code in pasted text (long-press the LINE post → copy → paste on https://jongkai-blip.github.io/radteach/) and reads the new `v2` codes; `v1` codes still work.
  - Platform v1.4.3: every link is at most 1,000 characters (`v2` = zlib before AES-GCM; sessions are split into several links labelled by Case range; the intro is no longer inside the link), and the one-time 連結修正版 re-send of slots that older versions sent with too-long links in the last 3 days (07:30–21:30, quota guard, once per slot). See `CLAUDE.md`. All tests pass (88 unit, 40 integration, 27 sessions, 9 passphrase, 8 relink, 3 fallback), `dev/upgrade-rehearsal.js` 1.4.2 → 1.4.3 passes (180 cases identical), `dev/ui-smoke.js` shows no errors.
  - Publishing is **not done**: this session's permission check refused to merge pull request jongkai-blip/radteach#6 twice (it is marked ready for review). Until it is merged and `gh-pages` is fast-forwarded to `main`, the public installer and `finish-setup.sh` still install v1.4.2, and running them after a v1.4.3 install puts v1.4.2 back (long links again; `data/` is not affected).
  - The user was given this line to install v1.4.3 on the Mac straight from the PR branch: `curl -fsSL https://raw.githubusercontent.com/jongkai-blip/radteach/claude/short-push-link/download/radteach-v1.4.3.zip -o /tmp/radteach-v1.4.3.zip && unzip -oq /tmp/radteach-v1.4.3.zip -d ~ && bash ~/radteach/install.sh`. On its first start between 07:30 and 21:30, v1.4.3 re-pushes the slots of the last 3 days whose links were too long, once, with the passphrase again if the original post had it. Check `version`, `links.relinkSent` and `links.relinkPending` in `/api/health`.
  - Not verified with real LINE: that LINE opens a 1,000-character link (it is LINE's documented URI limit; the only real data point is the user's report about the 3,000+ character link).

- 2026-12-01, cloud session (later the same morning): the user reported 「目前連結可以連上去 但是密碼在手機上無法複製 因為按下去會出現line的表情符號選擇. 應該是要另外一個推播把密碼送上去 目前的連結還是很長 雖然可以連上去 難道不能去申請短的連結嗎」. v1.4.4 answers both: the passphrase is a separate last message holding only the passphrase, and the links became buttons on a LINE card instead of a URL shortener (see `CLAUDE.md`). The user said 「部署」: pull request jongkai-blip/radteach#7 was merged and `gh-pages` fast-forwarded to `d45142b` at 12:34 Taipei; the public `radteach-latest.zip` was checked byte-identical to `download/radteach-v1.4.4.zip`. Whether the Mac has installed it: read `version` in `/api/health`. Not tried on a real phone: how the button card looks, and whether LINE accepts it (the platform checks with LINE first and falls back to text links).

- 2026-12-02, cloud session: the user sent a photo of a trainee's report on the decoder page (v2 link in the address bar, so the short links work) and asked: 「目前學員寫報告只能貼在群組，應該要能夠在網站上按送出，直接儲存並且在我的電腦審視，也就是有兩個機制，一個是line群組上傳報告，一個是學習網站上發報告」. Platform v1.4.5 adds 「✅ 直接送出給老師」 on the decoder page:
  - The report and screenshots are encrypted on the phone with the rotation key, posted to the Mac's tunnel (`/s/api/report`), and stored as an ordinary report (`source: 'web'`, shown as 「🌐 學習網站」). The LINE route is unchanged. See 「Reports from the learning website」 in `CLAUDE.md`.
  - A switch in 系統設定 controls it (`settings.webReport`, on by default). `/api/health` → `webReport`.
  - Tests: 91 unit, 40 integration, 27 sessions, 11 passphrase, 8 relink, 11 web report (new) and 3 fallback. `dev/web-report-smoke.js` covers the browser flow.
  - Fixed on the way: `tests/passphrase.js` seeded a slot at today + 3 days, which fails whenever that lands on a weekend (it failed on Wednesday 2026-12-02 with the untouched v1.4.4 package too). It now uses the next workday.
  - Order of install does not matter. An old page ignores the address. A page that knows no address shows only the LINE buttons. Links pushed before a Mac restart point to the old tunnel address, and the page then tells the trainee to type 「今日」 or use LINE.

- 2026-12-02, cloud session (later): v1.4.5 was merged (pull request jongkai-blip/radteach#9) and published at the user's 「Merge」 (`gh-pages` = `main` = `97217fd`, live zip checked byte-identical).
  - The user then asked why the afternoon push had no senior group. The rotation was recorded on 11-29 as having no senior trainees. The user was told to switch 「資深醫師」 on, on the main page, and that senior sessions are spread over fewer slots than first-month ones. Whether they did is unknown.
  - Then the user asked how to read a resident's image-only reply and merge it into the teaching material. v1.4.6 adds 「📝 建立成報告」 and 「📚 加到個案教材」 for LINE images, and case teaching images (see `CLAUDE.md`).
  - Tests: all suites plus `tests/images.js` (9) pass. The admin flow was checked in Chromium with no errors.

- 2026-12-07, cloud session: v1.4.6 is published (pull request jongkai-blip/radteach#10, `gh-pages` = `main` = `dadf245`).
  - The user said each push showed two messages and the first (text) was redundant next to the button card. v1.4.7 sends one card: title, cases, intro and buttons together. The passphrase is still the separate last message when due, and text links remain the fallback when LINE refuses the card.
  - The user also asked how to stop LINE's 「we are not available now…」 auto-reply in the group. That is the official account's own auto-response, not the platform. They were told: LINE Official Account Manager → Settings → Response settings → turn off auto-response (and the chat away message).
  - Tests: 92 unit, 40 integration, 27 sessions, 11 passphrase, 8 relink, 11 web report, 9 images and 3 fallback pass.

- 2026-12-14, cloud session: v1.4.7 is published (pull request jongkai-blip/radteach#11, `gh-pages` = `main` = `511343e`).
  - The user will add a medical student (大六) to the December group this week and asked that the period's cases and the passphrase be sent again when someone joins. v1.4.8 does this with one free reply on `memberJoined` (see 「New members get a catch-up」 in `CLAUDE.md`).
  - The user was also reminded to set this week's 「🎓 大六醫學生在科日期」 so the CAD, MI and ECMO cases go to those days.
  - Tests: 94 unit, 40 integration, 27 sessions, 13 passphrase, 8 relink, 11 web report, 9 images and 3 fallback pass.
  - Fixed on the way: `tests/integration.js` created its rotation starting today, so from mid-month the quota estimate covered only half a month and the auto once-a-day steps failed. The untouched v1.4.7 package failed the same way on 2026-12-14. The rotation now starts on the 1st of the month.

- 2026-12-15, cloud session: v1.4.8 is published (pull request jongkai-blip/radteach#12, `gh-pages` = `main` = `8402445`).
  - The user reported that old chart numbers are the patient's national ID (letter + 9 digits) and are not recognised.
  - They sent a photo of an answer with the numbers partly masked: 「Miliary TB. CXR.」 followed by nine ID-format lines.
  - They asked to fix it and resend this morning's cases. v1.4.9 does both: recognition, a one-time repair at start, and a one-time 更正版 of affected slots from the last 3 days (see `CLAUDE.md`).
  - The user should re-import the original case files once after updating, so lines that had been dropped come in too.
  - Tests: 97 unit, 40 integration, 27 sessions, 13 passphrase, 8 relink, 11 web report, 9 images, 6 idfix and 3 fallback pass.

- 2026-12-15, cloud session: v1.4.9 is published (pull request jongkai-blip/radteach#13, `gh-pages` = `main` = `733eba4`).
  - The user then wrote that they are not sure they still have the original txt/docx files and that the Mac should keep them.
  - Nothing before v1.5.0 kept them. v1.5.0 stores every imported file under `data/imports/` and can re-read it with the current rules (see 「Imported originals are kept on the Mac」 in `CLAUDE.md`).
  - The user was told how to find older files: 「📚 個案庫」 → 「編輯」 → 「來源：」 shows the file name, then Spotlight.
  - Tests: 97 unit, 40 integration, 27 sessions, 13 passphrase, 8 relink, 11 web report, 9 images, 6 idfix, 6 import files and 3 fallback pass.

- 2026-12-15, cloud session: v1.5.0 is published (pull request jongkai-blip/radteach#14, `gh-pages` = `main` = `57f2030`; the live zip was checked byte-identical).
  - The user then asked for one free-text question on the trainee report: 「本次個案的診斷依據？是病理報告還是實驗數據，還是只有影像報告？」.
  - v1.5.1 adds it to the student page, the report image and the LINE text (as the last line), stores it as `basis` on every report path, and shows it in 「📝 報告批閱」 (see `CLAUDE.md`).
  - It is not graded. A blank answer gets one reminder.
  - The student page goes live with the publish. The Mac must be updated for the answer to be stored separately; until then LINE reports keep it inside 心得, and web reports drop it.
  - Tests: 100 unit, 40 integration, 27 sessions, 13 passphrase, 8 relink, 12 web report, 9 images, 6 idfix, 6 import files and 3 fallback pass. `dev/web-report-smoke.js` passes in Chromium.

- 2026-12-15, cloud session: v1.5.1 is published (pull request jongkai-blip/radteach#15, `gh-pages` = `main` = `4807ccd`; the live zip and student page were checked identical).
  - The user then said trainees find the 「送出給老師」 button hard to see and asked for a bigger one at the top and at the bottom.
  - v1.5.2 puts a big green button above and below the report preview (website and LAN portal), keeps both in step, and adds a hint under 「產生報告」 (see `CLAUDE.md`).
  - This is a student-page change: it goes live on GitHub Pages with the publish. The Mac update only matters for the LAN portal and the `/s/` fallback page.
  - Tests: all suites pass (100 unit, 40 integration, 27 sessions, 13 passphrase, 8 relink, 12 web report, 9 images, 6 idfix, 6 import files, 3 fallback). `dev/web-report-smoke.js` passes, and the LAN mode was checked in Chromium.

## State of the Mac (checked by the local session, 2026-11-29)

- Platform v1.4.0 installed from this clone (v1.3.0 → 1.3.1 → 1.3.2 → 1.3.3 → 1.4.0). `counts.cases` = 673 before and after every install. At the v1.3.3 starts, welcome phrases were removed from 19 of the 41 December intros and weather phrases from 9; all 41 are still Claude-written.
- LINE official account set up (its name and ID are kept out of this public repo); channel ID and secret entered; LINE group 「2026-12影醫教學」 bound to the 「2026-12 梯次」 rotation (Dec 1–31, twice a day, 44 slots, no senior trainees, no clerk dates yet).
- Claude is enabled with a key; intros are written in the background.
- Webhook: every restart logs 「更新 Webhook 失敗：LINE API 400 Invalid webhook endpoint URL」 because the address is sent to LINE the instant the tunnel opens. LINE can reach it seconds later (the test succeeds), and the 10-minute check re-saves it, so it heals by itself, but `setAt` stays empty and LINE events in those first minutes can be missed. 「🔄 重建」 hits the same race. A fix (retry the save after a delay, fill `setAt` when the 10-minute check repairs it) was offered and not yet taken up.
- GitHub sign-in works on the Mac (`gh` as jongkai-blip, `git push --dry-run` fine).

## First steps on the Mac

1. Confirm the basics: `uname` says Darwin, `node -v` is 18 or newer, `~/radteach` exists. Do not list or open `~/radteach/data`.
2. Run the health check from `CLAUDE.md`. Write down `version` and `counts.cases`.
3. If `version` is below 1.3.1, install it from this clone: `unzip -oq download/radteach-latest.zip -d ~ && bash ~/radteach/install.sh`. Wait for the tunnel (up to a minute), run the health check again, and confirm `version` is 1.3.1 and `counts.cases` is the same number as before. On its first start after v1.2.x, v1.3 re-plans the not-yet-sent slots and saves a copy of the data file as `data/backups/db-before-v1.3-<date>.json`.
4. Read the health answer and tell the user in plain words:
   - how many cases there are (this answers "are my cases still there?");
   - webhook: fine, or what is wrong. If `webhook.setAt` is empty while `status` is `up`, call `POST /api/tunnel/restart`, wait, and check again. If `webhook.test.active` is false, open https://manager.line.biz and tell the user: Settings → Response settings → Webhooks on;
   - each current rotation's `plan`: cases, sessions, session sizes, and anything in `notScheduled` or `waitingClerkDates`;
   - `intros`: if `ai.hasKey` is false, open http://localhost:8787 and tell the user to go to 「⚙️ 系統設定」, turn on 「開啟 Claude 協助」 and paste their Anthropic API key there (not into the chat), then save. Intros are then written in the background within a minute.
5. If `waitingClerkDates` is above 0 (v1.3.2): the rotation's clerk dates cannot hold all 大六-week cases (CAD, MI, ECMO). Ask the user to add clerk dates on the main page (「🎓 大六醫學生在科日期」) or to edit 「🎓 大六週個案關鍵字」 in 「⚙️ 系統設定」.
6. Tell the user what is left in three lines or fewer.

## Decisions waiting for the user

- 大六 rule (decided by the user 2026-11-29, built in v1.3.2): only CAD, MI and ECMO cases go to the 大六 week; aorta and other cardiac cases are scheduled normally; with no 大六 dates the cases are scheduled in the first month. December has 39 such cases, scheduled normally until clerk dates are set.
- "All the cases should be allocated into two months" was implemented as: each case belongs to the first-month or second-month course through its category, and all of them are scheduled within the month. The user has not confirmed that this is what they meant.
- Sessions are capped at 8–10 cases. With too few cases some time slots stay empty; with too many, sessions grow past 10. The user has not said whether they prefer something else.

## Not tested yet

- The join welcome (v1.3.3) and the group-discussion flow (v1.4.0) with real LINE: a member joining the group, and a chart number posted from the teacher's personal LINE followed by replies. Check `welcome.sent` and `discussions.open`/`drafted` in `/api/health` afterwards (numbers only).
- The passphrase line (v1.4.1) with real LINE: the first push of a rotation, and the push after a member joins. Check `rotations[].passphrase` in `/api/health` (`announcedAt`, `nextPush`, `why`; no secret in it).
- v1.3 against the real Claude API and real LINE (the tests simulate both). Read the first few Claude-written intros with the user and adjust the wording guidance in 系統設定 (「導言的補充說明」) or the prompt in `lib/ai.js` if the style is off.
- Installing on macOS. The inner `install.sh` is unchanged from v1.2.5.
- `finish-setup.sh` on the macOS built-in bash 3.2.

## Known rough edges

- The schedule page shows Monday to Friday only, so a Saturday make-up workday's session is not visible there.
- Categories with weight 0, and cases whose category was deleted, are left out of the schedule without a warning.
- `finish-setup.sh` can keep saying the webhook address is not saved after the platform has repaired it (see the wart in `CLAUDE.md`).
- With 8–10 cases per session the "學習成果" page expects a report for every case, so completion percentages will look low.

## Pushing from the Mac

Publishing needs GitHub sign-in on the Mac. Check with `git push --dry-run`. If it is not set up, tell the user what is needed before installing anything; the Mac-side setup does not depend on it.
