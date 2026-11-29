#!/bin/bash
# 影像醫學部自學推播平台（RadTeach）— 最後設定小幫手（macOS）
# 在「終端機」貼上（後面的 @ID 換成你的 LINE 官方帳號 ID，可省略）：
#   curl -fsSL https://jongkai-blip.github.io/radteach/finish-setup.sh | bash -s -- @你的官方帳號ID
# 依序做：1 更新平台（保留 data/）→ 2 檢查狀態並用白話說明 → 3 需要時打開 LINE 官方帳號後台、說明要點哪裡
#         → 4 自動測試 Webhook（每 30 秒，按 Enter 立即測）→ 5 檢查梯次與群組，最後列出還剩什麼
# 個資：只呼叫 /api/health 與 POST /api/tunnel/test（兩者都不含病歷號與診斷），不讀取 ~/radteach/data/。
# 可重複執行；中途關掉視窗也不會弄壞任何東西。

main() {
  RT_BASE="${RT_BASE:-http://127.0.0.1:8787}"
  RT_ADMIN="${RT_ADMIN:-http://localhost:8787/}"
  RT_INSTALL_URL="${RT_INSTALL_URL:-https://jongkai-blip.github.io/radteach/install.sh}"
  RT_POLL="${RT_POLL:-30}"            # 等你點 LINE 後台時，每幾秒自動測一次 Webhook
  RT_WAIT_MAX="${RT_WAIT_MAX:-900}"   # 最多等幾秒（15 分鐘）
  RT_FRESH_MAX="${RT_FRESH_MAX:-120}" # 更新後最多等幾秒讓通道換新網址並自動測試
  RT_STEP_WAIT="${RT_STEP_WAIT:-600}" # 等你建梯次／邀機器人，最多等幾秒
  RT_TICK="${RT_TICK:-5}"
  RT_TTY="${RT_TTY:-/dev/tty}"

  RT_BOT="${1:-}"
  case "$RT_BOT" in *[!A-Za-z0-9@._-]*) RT_BOT="" ;; esac
  case "$RT_BOT" in ''|@*) ;; *) RT_BOT="@$RT_BOT" ;; esac
  export RT_BASE RT_BOT RT_ADMIN

  NODE="$(command -v node 2>/dev/null)"
  for p in /opt/homebrew/bin/node /usr/local/bin/node; do [ -z "$NODE" ] && [ -x "$p" ] && NODE="$p"; done
  if [ -z "$NODE" ]; then
    echo "❌ 找不到 Node.js（平台需要它）。請到 https://nodejs.org 安裝 LTS 版後，再貼一次同一行指令。"
    open_url "https://nodejs.org"; return 1
  fi

  RT_TMP="$(mktemp -d "${TMPDIR:-/tmp}/radteach-setup.XXXXXX")" || return 1
  trap 'rm -rf "$RT_TMP"' EXIT
  trap 'echo; echo "已中止。之後再貼一次同一行指令即可（可重複執行）。"; exit 130' INT
  write_js "$RT_TMP/rt.js"

  HAVE_TTY=0
  if [ -z "${RT_NO_TTY:-}" ] && ( : < "$RT_TTY" ) 2>/dev/null; then HAVE_TTY=1; fi

  # ── 1 ──────────────────────────────────────────────
  hr "1/5 更新平台（data/ 會保留）"
  if [ -n "${RT_SKIP_INSTALL:-}" ]; then
    echo "（略過更新）"
  elif curl -fsSL --retry 3 "$RT_INSTALL_URL" -o "$RT_TMP/install.sh"; then
    bash "$RT_TMP/install.sh" || echo "⚠️ 更新程式回報錯誤（見上方訊息），先繼續檢查目前在跑的平台。"
  else
    echo "⚠️ 下載更新失敗（網路？），先繼續檢查目前在跑的平台。"
  fi

  # ── 2 ──────────────────────────────────────────────
  hr "2/5 檢查狀態"
  rtjs wait "$RT_FRESH_MAX"
  if ! rtjs report "$RT_TMP/needs"; then
    echo "❌ 平台沒有回應（$RT_ADMIN）。請再貼一次同一行指令；若仍失敗，重新開機後再試。"
    return 1
  fi
  read_needs

  # ── 3 ──────────────────────────────────────────────
  hr "3/5 LINE 官方帳號後台（LINE 沒有 API 可改，只能手動點）"
  if [ "$N_WEBHOOK" = toggle_off ] || [ "$N_WOFF" = 1 ] || [ "$N_GROUPS" = 0 ]; then
    open_url "https://manager.line.biz"
    if [ -n "$RT_BOT" ]; then acct="$RT_BOT"; else acct="你的官方帳號"; fi
    echo "已幫你打開 LINE Official Account Manager，選 $acct 後："
    echo "  ① Settings → Response settings：Webhooks「開」、Auto-response messages「關」、Greeting message「關」"
    echo "  ② Settings → Account settings → Toggle features：Join groups and multi-person chats 選「Accept invitations」"
    if [ "$N_WEBHOOK" = toggle_off ]; then
      if [ "$HAVE_TTY" = 1 ]; then
        echo "點完不用回來按鍵：這裡每 ${RT_POLL} 秒自動測一次（想立刻測就回到這個視窗按 Enter）。"
      else
        echo "點完後這裡每 ${RT_POLL} 秒會自動測一次。"
      fi
    fi
  else
    echo "✅ 不用點：Webhooks 已打開，機器人也已在 LINE 群組裡。"
  fi

  # ── 4 ──────────────────────────────────────────────
  hr "4/5 Webhook 測試（POST /api/tunnel/test → 再查 /api/health）"
  case "$N_WEBHOOK" in
    line_missing|no_cloudflared|auto_off) echo "略過測試：先處理上面第 ② 項的問題。" ;;
    *) webhook_loop ;;
  esac
  rtjs check

  # ── 5 ──────────────────────────────────────────────
  hr "5/5 梯次與 LINE 群組"
  rtjs rot "$RT_TMP/needs"
  read_needs
  if [ -n "$N_ROTNEED" ]; then
    open_url "$RT_ADMIN"
    echo "已幫你打開管理介面：點左側「👥 梯次與群組」→ 右上「＋ 新增梯次」→ $(rtjs rotform "$N_ROTNEED") → 按「建立並產生排程」。"
    if [ "$HAVE_TTY" = 1 ]; then
      echo "建好後這裡會自動偵測（最多等 $(dur "$RT_STEP_WAIT")；不想等就按 Enter 跳過）。"
      wait_until rotok
    fi
  fi

  # ── 還剩什麼 ────────────────────────────────────────
  hr "還剩什麼"
  rtjs summary "$RT_TMP/needs"
  read_needs
  if [ "$N_ONLYGROUP" = 1 ] && [ "$HAVE_TTY" = 1 ]; then
    echo
    echo "（邀請後這裡會自動確認綁定，最多等 $(dur "$RT_STEP_WAIT")；按 Enter 或關掉視窗都可以）"
    wait_until bound
  fi
  return 0
}

rtjs() { "$NODE" "$RT_TMP/rt.js" "$@"; }
dur() { if [ "$1" -lt 60 ]; then echo "$1 秒"; else echo "$(( $1 / 60 )) 分鐘"; fi; }
hr() { printf '\n━━ %s ━━\n' "$*"; }
open_url() {
  if [ -n "${RT_OPEN:-}" ]; then $RT_OPEN "$1"; else open "$1" >/dev/null 2>&1; fi
}

read_needs() {
  N_WEBHOOK=""; N_WOFF=""; N_GROUPS=""; N_ROTNEED=""; N_DONE=""; N_ONLYGROUP=""
  [ -f "$RT_TMP/needs" ] || return 0
  while IFS='=' read -r k v; do
    case "$k" in
      WEBHOOK) N_WEBHOOK="$v" ;;
      WOFF) N_WOFF="$v" ;;
      NGROUPS) N_GROUPS="$v" ;;
      ROTNEED) N_ROTNEED="$v" ;;
      DONE) N_DONE="$v" ;;
      ONLYGROUP) N_ONLYGROUP="$v" ;;
    esac
  done < "$RT_TMP/needs"
}

# 最多等 $1 秒；在這個視窗按 Enter 會提早結束（回傳 0），時間到回傳 1
wait_or_enter() {
  local t0=$SECONDS left
  if [ "$HAVE_TTY" = 1 ]; then
    if read -r -t "$1" _rt_line < "$RT_TTY" 2>/dev/null; then return 0; fi
    left=$(( $1 - (SECONDS - t0) ))
    [ "$left" -gt 0 ] && sleep "$left"
    return 1
  fi
  sleep "$1"
  return 1
}

# 等你在 LINE 後台點完：自動重測 Webhook，直到 success 與 active 都是 true
webhook_loop() {
  local tries=0 fails=0 t0=$SECONDS wait=0 label rc last=""
  [ "$N_WEBHOOK" = toggle_off ] && wait=$RT_POLL
  while :; do
    if [ "$wait" -gt 0 ]; then wait_or_enter "$wait"; fi
    tries=$((tries + 1))
    label="$(rtjs test --quiet)"; rc=$?
    if [ "$rc" -eq 0 ]; then
      [ -n "$last" ] && echo
      echo "✅ 第 $tries 次測試：LINE 連得到這台 Mac，後台 Webhooks 也已打開。"
      return 0
    fi
    if [ "$rc" -eq 3 ] || [ "$rc" -ge 4 ]; then fails=$((fails + 1)); else fails=0; fi
    if [ "$label" != "$last" ]; then
      [ -n "$last" ] && echo
      printf '⏳ 第 %s 次測試：%s ' "$tries" "$label"
      last="$label"
    else
      printf '.'
    fi
    if [ "$fails" -ge 3 ]; then echo; echo "連續 $fails 次失敗，先停在這裡（平台每 10 分鐘會自動重測，連續失敗會自動重建通道）。"; return 1; fi
    if [ $((SECONDS - t0)) -ge "$RT_WAIT_MAX" ]; then echo; echo "⏱️ 等了 $(dur "$RT_WAIT_MAX")還沒成功，先停在這裡。"; return 1; fi
    if [ "$rc" -eq 3 ] || [ "$rc" -ge 4 ]; then wait=10; else wait=$RT_POLL; fi
  done
}

# 每 RT_TICK 秒查一次 /api/health，直到 rtjs $1 成功、時間到，或按 Enter
wait_until() {
  local t0=$SECONDS
  while [ $((SECONDS - t0)) -lt "$RT_STEP_WAIT" ]; do
    if rtjs "$1"; then return 0; fi
    if wait_or_enter "$RT_TICK"; then echo "（已跳過）"; return 1; fi
  done
  echo "（等太久了，先結束；之後再貼一次同一行指令就會重新檢查）"
  return 1
}

write_js() {
cat > "$1" <<'RTJS'
'use strict';
// 只呼叫 /api/health 與 POST /api/tunnel/test（不含病歷號與診斷）；不讀取 data/
const http = require('http');
const fs = require('fs');
const BASE = new URL(process.env.RT_BASE || 'http://127.0.0.1:8787');
const BOT = process.env.RT_BOT || '';
const BOT_TXT = BOT ? ` ${BOT} ` : '官方帳號（機器人）';

function api(method, path, ms) {
  return new Promise(resolve => {
    const r = http.request({ hostname: BASE.hostname, port: BASE.port || 80, path, method,
      headers: { 'x-radteach': '1', 'content-length': '0' }, timeout: ms || 10000 }, res => {
      let b = '';
      res.setEncoding('utf8');
      res.on('data', c => { b += c; });
      res.on('end', () => { let j = null; try { j = JSON.parse(b); } catch (_) { /* not json */ } resolve({ status: res.statusCode, json: j }); });
    });
    r.on('timeout', () => r.destroy(new Error('逾時')));
    r.on('error', e => resolve({ status: 0, error: e.message }));
    r.end();
  });
}
async function health() { const r = await api('GET', '/api/health'); return r.status === 200 && r.json && r.json.webhook ? r.json : null; }
const sleep = ms => new Promise(r => setTimeout(r, ms));

// ---- 日期
const pad = n => String(n).padStart(2, '0');
const ymd = d => d.getUTCFullYear() + '-' + pad(d.getUTCMonth() + 1) + '-' + pad(d.getUTCDate());
const addDays = (s, n) => { const d = new Date(s + 'T00:00:00Z'); d.setUTCDate(d.getUTCDate() + n); return ymd(d); };
const monthEnd = ym => { const [y, m] = ym.split('-').map(Number); return ymd(new Date(Date.UTC(y, m, 0))); };
const nextYm = ym => { const [y, m] = ym.split('-').map(Number); return m === 12 ? (y + 1) + '-01' : y + '-' + pad(m + 1); };
const daysBetween = (a, b) => Math.round((Date.parse(b + 'T00:00:00Z') - Date.parse(a + 'T00:00:00Z')) / 86400000);
const md = s => String(s || '').slice(5).replace('-', '/');
const mon = ym => Number(String(ym).slice(5, 7)) + ' 月';
function tw(iso) {
  if (!iso) return '—';
  const d = new Date(iso);
  if (isNaN(d)) return String(iso);
  const p = new Intl.DateTimeFormat('en-CA', { month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).formatToParts(d);
  const g = t => (p.find(x => x.type === t) || {}).value;
  return `${g('month')}/${g('day')} ${g('hour')}:${g('minute')}`;
}

// ---- 判讀
function webhookState(h) {
  const w = h.webhook || {};
  const t = w.test;
  if (!h.line || !h.line.configured) return 'line_missing';
  if (w.auto === false) return 'auto_off';
  if (w.status === 'missing') return 'no_cloudflared';
  if (w.status === 'starting') return 'starting';
  if (w.status !== 'up' || !w.url) return 'tunnel_down';
  if (w.endpoint !== w.url + '/line/webhook' || !w.setAt) return 'not_set';
  if (!t || !t.at || t.at < w.setAt) return 'not_tested';
  if (!t.success) return 'test_fail';
  if (t.active === false) return 'toggle_off';
  if (t.active !== true) return 'active_unknown';
  return 'ok';
}
const FINAL = new Set(['ok', 'toggle_off', 'test_fail', 'active_unknown', 'line_missing', 'auto_off', 'no_cloudflared']);
const WEBHOOK_TXT = {
  ok: '✅ 已連通：LINE 連得到這台 Mac，後台 Webhooks 開關也已打開',
  toggle_off: '⚠️ 通道是通的，但 LINE 後台的「Webhooks」開關還沒打開（LINE 不會把群組訊息送過來）',
  test_fail: '❌ LINE 連不到這台 Mac 的通道',
  active_unknown: '⚠️ 測試成功，但讀不到 LINE 後台 Webhooks 開關的狀態',
  not_tested: '⏳ 新網址已填進 LINE，還在等測試結果',
  not_set: '⏳ 通道已建立，正在把新網址填進 LINE',
  starting: '⏳ 通道（cloudflared）啟動中',
  tunnel_down: '❌ 通道（cloudflared）目前中斷，平台會自動重建',
  no_cloudflared: '❌ 找不到 cloudflared，無法建立通道（再執行一次這行指令會自動下載）',
  auto_off: '⚠️「自動建立通道並更新 LINE Webhook」被關掉了（⚙️ 系統設定 → 📨 Webhook 自動通道）',
  line_missing: '❌ LINE 還沒設定，所以不會建立通道'
};
const STATUS_TXT = { up: '通道已建立', starting: '啟動中', down: '中斷，等待自動重建', stopped: '沒有啟動', missing: '找不到 cloudflared' };

function rotationPlan(h) {
  const today = (h.now && h.now.date) || ymd(new Date());
  const ym = today.slice(0, 7);
  const nym = nextYm(ym);
  const live = (h.rotations || []).filter(r => !r.archived && r.start && r.end);
  const cur = live.filter(r => r.start <= today && today <= r.end);
  const soon = live.filter(r => r.start > today && r.start <= addDays(today, 31));
  const daysLeft = daysBetween(today, monthEnd(ym));
  const coversNext = live.some(r => r.end >= nym + '-01' && r.start <= monthEnd(nym));
  let need = '';
  if (!cur.length && !soon.length) need = daysLeft <= 7 ? nym : ym;
  else if (daysLeft <= 7 && !coversNext) need = nym;
  const targets = live.filter(r => r.end >= today && r.start <= addDays(today, 31)).sort((a, b) => (a.start < b.start ? -1 : 1));
  return { today, need, targets, live };
}
const activeGroups = h => (h.lineGroups || []).filter(g => !g.left);

function printLine(h) {
  const L = h.line || {};
  const how = L.tokenType === 'stateless' ? 'Channel ID＋secret，自動換發短效 token' : L.tokenType === 'long-lived' ? '長期 token' : '';
  console.log(`① LINE 設定（line.configured＝${!!L.configured}）：${L.configured ? '✅ 已完成' + (how ? `（${how}）` : '') : '❌ 還沒設定：管理介面「⚙️ 系統設定」填 Channel ID 與 Channel secret'}`);
  if (L.configured && L.secretSet === false) console.log('   ⚠️ 沒有 Channel secret：平台無法驗證 LINE 簽章、會拒收 Webhook，請在「⚙️ 系統設定」補上');
  if (L.sendMode && L.sendMode !== 'line') console.log('   ⚠️ 推播方式目前是「手動複製貼上」，不是 LINE 自動推播（⚙️ 系統設定可改）');
}
function printWebhook(h) {
  const w = h.webhook || {};
  const t = w.test;
  const st = webhookState(h);
  console.log(`② Webhook 通道：${WEBHOOK_TXT[st] || st}`);
  console.log(`   webhook.status＝${w.status || '—'}（${STATUS_TXT[w.status] || '?'}）`);
  if (w.endpoint) {
    const stale = w.url && w.endpoint !== w.url + '/line/webhook';
    console.log(`   webhook.endpoint＝${w.endpoint}${stale ? '（舊網址，平台正在換新）' : w.setAt ? `（${tw(w.setAt)} 已自動填進 LINE）` : '（還沒填進 LINE）'}`);
  } else console.log('   webhook.endpoint＝（還沒有）');
  if (t) {
    const old = t.at && w.setAt && t.at < w.setAt;
    console.log(`   webhook.test：success＝${t.success}（${t.success ? 'LINE 連得到這台 Mac' : 'LINE 連不到' + (t.reason ? '：' + t.reason : '')}）、active＝${t.active}（${t.active === true ? '後台 Webhooks 已開' : t.active === false ? '後台 Webhooks 還沒開' : '讀不到'}），${tw(t.at)} 測試${old ? '（換網址前的舊結果）' : ''}`);
  } else console.log('   webhook.test＝null（還沒有測試結果）');
}
function printDecoder(h) {
  const d = h.decoder || {};
  const txt = d.live === true ? '✅ 正常' : d.live === false ? '⚠️ 目前連不到' + (d.viaTunnel ? '，暫時改用 Mac 通道網址（學員仍可解碼）' : '') : '⏳ 還在檢查';
  console.log(`③ 學員解碼頁（decoder.live＝${d.live}）：${txt}${d.url ? '　' + d.url : ''}`);
}
function printRotations(h) {
  const plan = rotationPlan(h);
  const show = plan.live.filter(r => r.end >= plan.today).sort((a, b) => (a.start < b.start ? -1 : 1));
  const past = plan.live.length - show.length;
  console.log(`④ 梯次（rotations）：${show.length ? show.length + ' 個進行中／即將開始' : '沒有進行中或即將開始的梯次'}${past ? `（另有 ${past} 個已結束）` : ''}`);
  for (const r of show) console.log(`   • ${r.name}　${md(r.start)}–${md(r.end)}${r.start <= plan.today ? '（進行中）' : '（即將開始）'}　${r.groupBound ? `✅ 已綁定 LINE 群組「${r.groupName || '名稱未知'}」` : '⚠️ 還沒綁定 LINE 群組（groupBound＝false）'}`);
  if (plan.need) console.log(`   → 需要建立 ${mon(plan.need)}梯次（今天 ${md(plan.today)}${plan.need > plan.today.slice(0, 7) ? '，本月快結束了' : ''}）`);
  return plan;
}
function printGroups(h) {
  const all = h.lineGroups || [];
  const gs = activeGroups(h);
  const left = all.length - gs.length;
  if (!gs.length) {
    console.log(`⑤ LINE 群組（lineGroups）：還沒有${left ? `（另有 ${left} 個已退出）` : ''}——機器人還沒被邀進群組；若它早就在群組裡，是因為當時 Webhooks 還沒開，請群組裡任何人傳一句話`);
    return;
  }
  console.log(`⑤ LINE 群組（lineGroups）：${gs.length} 個${left ? `（另有 ${left} 個已退出）` : ''}`);
  for (const g of gs) console.log(`   • 「${g.name || '名稱未知'}」${g.bound ? '✅ 已綁定梯次' : '⚠️ 還沒綁定梯次'}　最後活動 ${tw(g.lastSeen)}`);
}
function printErrors(h) {
  const es = h.recentErrors || [];
  if (!es.length) { console.log('⑥ 最近錯誤（recentErrors）：無'); return; }
  const since = (h.webhook || {}).setAt || '';
  console.log(`⑥ 最近錯誤（recentErrors，最近 ${es.length} 筆）：`);
  for (const e of es) console.log(`   • ${tw(e.at)}　${String(e.msg || '').replace(/\s+/g, ' ').slice(0, 140)}${since && e.at && e.at < since ? '（這次更新前的舊紀錄）' : ''}`);
}

function todo(h) {
  const items = [];
  const st = webhookState(h);
  const t = (h.webhook || {}).test || {};
  const W = {
    toggle_off: `LINE 後台（manager.line.biz）選${BOT ? ' ' + BOT : '官方帳號'} → Settings → Response settings 把「Webhooks」打開，再貼一次這行指令確認`,
    test_fail: `Webhook 測試沒通過（${t.reason || '原因不明'}）：平台每 10 分鐘自動重測、連續失敗會自動重建通道，過幾分鐘再貼一次這行指令確認${t.active === false ? '；另外 LINE 後台「Webhooks」也還沒打開（Settings → Response settings）' : ''}`,
    active_unknown: '讀不到 LINE 後台 Webhooks 開關狀態：過幾分鐘再貼一次這行指令確認',
    not_tested: 'Webhook 還在等測試結果：1–2 分鐘後再貼一次這行指令確認',
    not_set: 'Webhook 新網址還沒填進 LINE：看上面「最近錯誤」，1–2 分鐘後再貼一次這行指令',
    starting: 'Webhook 通道還在啟動：1–2 分鐘後再貼一次這行指令確認',
    tunnel_down: 'Webhook 通道中斷中（平台會自動重建）：幾分鐘後再貼一次這行指令確認',
    no_cloudflared: 'cloudflared 沒裝好：再貼一次這行指令（會自動下載），或在終端機執行 brew install cloudflared',
    auto_off: '管理介面「⚙️ 系統設定」→「📨 Webhook 自動通道」勾選「自動建立通道並更新 LINE Webhook」',
    line_missing: '管理介面「⚙️ 系統設定」填入 LINE Channel ID 與 Channel secret'
  };
  if (st !== 'ok') items.push(W[st] || st);
  const plan = rotationPlan(h);
  const free = activeGroups(h).filter(g => !g.bound);
  if (plan.need) {
    let s = `管理介面「👥 梯次與群組」→「＋ 新增梯次」：${rotFormHint(plan.need, plan.today)} → 按「建立並產生排程」`;
    if (free.length === 1) s += `（會自動綁定已加入的群組「${free[0].name || '名稱未知'}」）`;
    else if (free.length > 1) s += '（「LINE 群組」選對應的群組）';
    items.push(s);
  }
  const unbound = plan.targets.filter(r => !r.groupBound);
  const needGroup = plan.need ? !free.length : unbound.length > 0;
  if (needGroup) {
    if (!plan.need && free.length) items.push(`「👥 梯次與群組」群組表的「綁定梯次」欄：把「${free[0].name || '名稱未知'}」綁到「${unbound[0].name}」`);
    else items.push(`在手機 LINE 把${BOT_TXT}邀請進 ${mon(plan.need || unbound[0].start.slice(0, 7))}群組，平台會自動綁定（若它早就在群組裡，請群組裡任何人傳一句話）`);
  }
  const onlyGroup = items.length === 1 && needGroup && st === 'ok' && !plan.need;
  return { items: items.slice(0, 3), st, plan, onlyGroup };
}
function rotFormHint(need, today) {
  const nym = nextYm(today.slice(0, 7));
  return need === nym
    ? `表單已預填 ${need}（${md(need + '-01')}–${md(monthEnd(need))}）`
    : `「月份」改選 ${need}（會自動帶入 ${md(need + '-01')}–${md(monthEnd(need))}）`;
}
function writeNeeds(file, obj) {
  if (!file) return;
  const lines = Object.keys(obj).map(k => `${k}=${String(obj[k]).replace(/[^A-Za-z0-9_.-]/g, '')}`);
  fs.writeFileSync(file, lines.join('\n') + '\n');
}
function needsOf(h) {
  const plan = rotationPlan(h);
  const t = (h.webhook || {}).test;
  return { WEBHOOK: webhookState(h), WOFF: t && t.active === false ? 1 : 0, NGROUPS: activeGroups(h).length, ROTNEED: plan.need };
}

const cmds = {
  // 更新後等平台重啟、通道換新網址、自動測試完成（每 3 秒查一次 /api/health）
  async wait(maxSec) {
    const max = Number(maxSec) || 120;
    const t0 = Date.now();
    let last = '';
    for (;;) {
      const h = await health();
      const st = h ? webhookState(h) : 'unreachable';
      if (h && FINAL.has(st)) break;
      if ((Date.now() - t0) / 1000 >= max) { if (last) process.stdout.write('\n'); console.log(`（等了 ${max} 秒，先用目前的狀態判讀）`); return 0; }
      const label = h ? WEBHOOK_TXT[st] : '⏳ 等平台重新啟動';
      if (label !== last) { process.stdout.write((last ? '\n' : '') + label + ' '); last = label; } else process.stdout.write('.');
      await sleep(3000);
    }
    if (last) process.stdout.write('\n');
    return 0;
  },
  async report(file) {
    const h = await health();
    if (!h) return 1;
    console.log(`平台版本 v${h.version}（平台時間 ${h.now ? h.now.date + ' ' + h.now.hm : '—'}）`);
    printLine(h); printWebhook(h); printDecoder(h); printRotations(h); printGroups(h); printErrors(h);
    writeNeeds(file, needsOf(h));
    return 0;
  },
  // POST /api/tunnel/test：0＝成功且後台已開；2＝後台開關沒開；3＝測試失敗；4＝平台回錯誤；5＝平台沒回應；6＝讀不到開關
  async test(flag) {
    const quiet = flag === '--quiet';
    const r = await api('POST', '/api/tunnel/test', 60000);
    const say = (code, msg) => { console.log(msg); return code; };
    if (r.status === 0) return say(5, '平台沒有回應');
    if (r.status !== 200 || !r.json) return say(4, '平台回覆錯誤：' + ((r.json && r.json.error) || 'HTTP ' + r.status));
    const t = r.json;
    if (!quiet) console.log(`success＝${t.success}、active＝${t.active}${t.reason ? '（' + t.reason + '）' : ''}`);
    if (t.success && t.active === true) return quiet ? 0 : say(0, '✅ 成功');
    if (t.success && t.active === false) return say(2, 'LINE 後台 Webhooks 開關還是關的（active＝false）');
    if (t.success) return say(6, '測試成功，但讀不到後台開關狀態');
    return say(3, '測試沒通過（success＝false' + (t.reason ? '：' + t.reason : '') + '）');
  },
  // 再查一次 /api/health，確認 webhook.test.success 與 active
  async check() {
    const h = await health();
    if (!h) { console.log('❌ /api/health 沒有回應'); return 1; }
    const w = h.webhook || {};
    const t = w.test;
    const st = webhookState(h);
    if (!t) { console.log(`/api/health：webhook.test＝null → ${WEBHOOK_TXT[st] || st}`); return 1; }
    console.log(`/api/health：webhook.test.success＝${t.success}、active＝${t.active}（${tw(t.at)} 測試）→ ${st === 'ok' ? '✅ 兩個都是 true，Webhook 設定完成' : WEBHOOK_TXT[st] || st}`);
    return st === 'ok' ? 0 : 1;
  },
  async rot(file) {
    const h = await health();
    if (!h) { console.log('❌ /api/health 沒有回應'); return 1; }
    printRotations(h); printGroups(h);
    writeNeeds(file, needsOf(h));
    return 0;
  },
  async rotform(need) {
    const h = await health();
    const today = (h && h.now && h.now.date) || ymd(new Date());
    console.log(rotFormHint(need, today));
    return 0;
  },
  async rotok() {
    const h = await health();
    if (!h) return 1;
    const plan = rotationPlan(h);
    if (plan.need) return 1;
    const t = plan.targets[plan.targets.length - 1];
    if (t) console.log(`✅ 偵測到梯次「${t.name}」${md(t.start)}–${md(t.end)}${t.groupBound ? `，已自動綁定 LINE 群組「${t.groupName || '名稱未知'}」` : ''}`);
    return 0;
  },
  async bound() {
    const h = await health();
    if (!h) return 1;
    const plan = rotationPlan(h);
    if (!plan.targets.length || plan.targets.some(r => !r.groupBound)) return 1;
    console.log(`✅ ${plan.targets.map(r => `「${r.name}」已綁定 LINE 群組「${r.groupName || '名稱未知'}」`).join('、')}——全部設定完成，平台會依排程自動推播。`);
    return 0;
  },
  async summary(file) {
    const h = await health();
    if (!h) { console.log('❌ 平台沒有回應，請再貼一次同一行指令。'); writeNeeds(file, { DONE: 0 }); return 1; }
    const r = todo(h);
    if (!r.items.length) console.log('✅ 全部完成：Webhook 已連通、梯次已綁定 LINE 群組，平台會依排程自動推播。');
    else r.items.forEach((s, i) => console.log(`${i + 1}. ${s}`));
    writeNeeds(file, { DONE: r.items.length ? 0 : 1, ONLYGROUP: r.onlyGroup ? 1 : 0 });
    return 0;
  }
};

if (require.main === module) {
  const [cmd, ...args] = process.argv.slice(2);
  if (!cmds[cmd]) { console.error('未知的指令：' + cmd); process.exit(64); }
  cmds[cmd](...args).then(code => process.exit(code || 0), e => { console.error('❌ ' + e.message); process.exit(70); });
} else {
  module.exports = { webhookState, rotationPlan, todo, rotFormHint, needsOf, nextYm, monthEnd };
}
RTJS
}

main "$@" < /dev/null
