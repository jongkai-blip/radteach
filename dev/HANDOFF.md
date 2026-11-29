# Handoff: cloud session to a local session on the Mac

Written 2026-11-29 by the cloud session that built v1.3. That session could not reach the Mac, so everything on the Mac was done by the user pasting commands. The user is moving to a local Claude Code session so that Claude can do those steps directly. Read `CLAUDE.md` first for the rules; this file is the state of play.

## What exists

- Pull request [jongkai-blip/radteach#1](https://github.com/jongkai-blip/radteach/pull/1), branch `claude/wizardly-noether-yqgihu`. It contains `finish-setup.sh`, platform v1.3.1 (`download/radteach-v1.3.1.zip`, also copied to `radteach-latest.zip`; v1.3.0 differs only in one label), the updated student decoder page, and this guide (`CLAUDE.md`, `dev/`, `.claude/settings.json`).
- The user asked for the merge and it was done on 2026-11-29: `main` now has all of it (merge commit `7f0fdd5`).
- **The public site was not updated by that merge.** GitHub Pages deploys from the `gh-pages` branch, which was still at v1.2.5 when this was written. The cloud session was not permitted to push `gh-pages`. Check first: if `git rev-parse origin/gh-pages` differs from `origin/main`, the site is still old.
- While the site is old: the public installer (`https://jongkai-blip.github.io/radteach/install.sh`) and `finish-setup.sh` still install v1.2.5 code, and the student decoder page is the old one (it still opens the new links; it just does not show case numbers or the session intro). Running either on the Mac after installing v1.3 would put the old program back (the data folder is not affected). Install from the package file in this clone instead.
- Publishing is one command, `git fetch origin && git push origin origin/main:gh-pages`, and needs the user to say so. Verify afterwards as described in `CLAUDE.md`.
- A second pull request, [jongkai-blip/radteach#2](https://github.com/jongkai-blip/radteach/pull/2) (same branch), holds this correction to the guide (the first version said the site is published from `main`) and platform v1.3.2 from the local session: `download/radteach-v1.3.2.zip`, also copied to `radteach-latest.zip`, with the 大六 rule below. Work from the branch `claude/wizardly-noether-yqgihu` until it is merged; v1.3.2 reaches the public site only after #2 is merged and `gh-pages` is fast-forwarded.

## State of the Mac (checked by the local session, 2026-11-29)

- Platform v1.3.2 installed from this clone (was v1.3.0, then v1.3.1). `counts.cases` = 673 before and after every install.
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

- Publish to the public site (see above): merge pull request #2 (guide correction and v1.3.2), then fast-forward `gh-pages`.
- 大六 rule (decided by the user 2026-11-29, built in v1.3.2): only CAD, MI and ECMO cases go to the 大六 week; aorta and other cardiac cases are scheduled normally; with no 大六 dates the cases are scheduled in the first month. December has 39 such cases, scheduled normally until clerk dates are set.
- "All the cases should be allocated into two months" was implemented as: each case belongs to the first-month or second-month course through its category, and all of them are scheduled within the month. The user has not confirmed that this is what they meant.
- Sessions are capped at 8–10 cases. With too few cases some time slots stay empty; with too many, sessions grow past 10. The user has not said whether they prefer something else.

## Not tested yet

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
