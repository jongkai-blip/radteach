# Handoff: cloud session to a local session on the Mac

Written 2026-11-29 by the cloud session that built v1.3. That session could not reach the Mac, so everything on the Mac was done by the user pasting commands. The user is moving to a local Claude Code session so that Claude can do those steps directly. Read `CLAUDE.md` first for the rules; this file is the state of play.

## What exists

- Pull request [jongkai-blip/radteach#1](https://github.com/jongkai-blip/radteach/pull/1), branch `claude/wizardly-noether-yqgihu`. It contains `finish-setup.sh`, platform v1.3.1 (`download/radteach-v1.3.1.zip`, also copied to `radteach-latest.zip`; v1.3.0 differs only in one label), the updated student decoder page, and this guide (`CLAUDE.md`, `dev/`, `.claude/settings.json`).
- The user asked for the merge and it was done on 2026-11-29: `main` now has all of it (merge commit `7f0fdd5`).
- **The public site was not updated by that merge.** GitHub Pages deploys from the `gh-pages` branch, which was still at v1.2.5 when this was written. The cloud session was not permitted to push `gh-pages`. Check first: if `git rev-parse origin/gh-pages` differs from `origin/main`, the site is still old.
- While the site is old: the public installer (`https://jongkai-blip.github.io/radteach/install.sh`) and `finish-setup.sh` still install v1.2.5 code, and the student decoder page is the old one (it still opens the new links; it just does not show case numbers or the session intro). Running either on the Mac after installing v1.3 would put the old program back (the data folder is not affected). Install from the package file in this clone instead.
- Publishing is one command, `git fetch origin && git push origin origin/main:gh-pages`, and needs the user to say so. Verify afterwards as described in `CLAUDE.md`.
- A second pull request holds this correction to the guide (the first version said the site is published from `main`). Work from the branch `claude/wizardly-noether-yqgihu` until it is merged.

## What is known about the Mac (not verified by the cloud session)

- The platform was installed at `~/radteach` and running under launchd. Version unknown: v1.2.5, or v1.3.0 if the user ran the install line the cloud session gave them.
- LINE: channel ID and secret are entered; the user reported on 2026-11-29 that the LINE group is linked. A December 2026 rotation exists.
- Earlier the setup helper reported that the new webhook address had not been saved into LINE; whether that cleared is unknown.
- The user uploaded cases before and is not sure they are still there. Nobody has checked. `counts.cases` in `/api/health` answers it without reading any case.
- Unknown: whether a Claude API key is entered in the platform (needed for Claude-written intros), and whether clerk dates are set for December.

## First steps on the Mac

1. Confirm the basics: `uname` says Darwin, `node -v` is 18 or newer, `~/radteach` exists. Do not list or open `~/radteach/data`.
2. Run the health check from `CLAUDE.md`. Write down `version` and `counts.cases`.
3. If `version` is below 1.3.1, install it from this clone: `unzip -oq download/radteach-latest.zip -d ~ && bash ~/radteach/install.sh`. Wait for the tunnel (up to a minute), run the health check again, and confirm `version` is 1.3.1 and `counts.cases` is the same number as before. On its first start after v1.2.x, v1.3 re-plans the not-yet-sent slots and saves a copy of the data file as `data/backups/db-before-v1.3-<date>.json`.
4. Read the health answer and tell the user in plain words:
   - how many cases there are (this answers "are my cases still there?");
   - webhook: fine, or what is wrong. If `webhook.setAt` is empty while `status` is `up`, call `POST /api/tunnel/restart`, wait, and check again. If `webhook.test.active` is false, open https://manager.line.biz and tell the user: Settings → Response settings → Webhooks on;
   - each current rotation's `plan`: cases, sessions, session sizes, and anything in `notScheduled` or `waitingClerkDates`;
   - `intros`: if `ai.hasKey` is false, open http://localhost:8787 and tell the user to go to 「⚙️ 系統設定」, turn on 「開啟 Claude 協助」 and paste their Anthropic API key there (not into the chat), then save. Intros are then written in the background within a minute.
5. If `waitingClerkDates` is above 0: those cases belong to a category that is posted only on clerk dates (default 心臟大血管, which is where PE, aorta and line or ECMO cases usually land). Ask the user which they want: set the clerk dates on the main page (「🎓 大六醫學生在科日期」), or untick 「只在大六日期」 for that category in the category table of 「⚙️ 系統設定」.
6. Tell the user what is left in three lines or fewer.

## Decisions waiting for the user

- Publish to the public site (see above), and merge the small pull request that corrects the guide.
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
