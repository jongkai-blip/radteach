// 畫面檢查（改過 public/ 底下的畫面時跑）：用真的瀏覽器打開管理介面與學員解碼頁，確認能正常顯示、沒有 JavaScript 錯誤
// 用法：node dev/ui-smoke.js <平台原始碼資料夾的絕對路徑> <放截圖的資料夾>      例：node dev/ui-smoke.js "$PWD/.work/radteach" /tmp/shots
// 用暫存資料夾與假個案啟動一個測試用的平台（不同連接埠），不會碰 ~/radteach。需要 playwright（沒有的話：npm i -g playwright && npx playwright install chromium）
const http = require('http'), fs = require('fs'), os = require('os'), path = require('path');
const { spawn } = require('child_process');
const W = process.argv[2], OUT = process.argv[3];
const U = require(W + '/lib/util'), cipher = require(W + '/lib/cipher');
let chromium;
try { ({ chromium } = require('playwright')); } catch (_) { console.error('找不到 playwright，略過畫面檢查。安裝方式見檔案開頭的說明。'); process.exit(2); }
if (!W || !OUT) { console.error('用法：node dev/ui-smoke.js <平台原始碼資料夾> <放截圖的資料夾>'); process.exit(64); }
fs.mkdirSync(OUT, { recursive: true });
const sleep = ms => new Promise(r => setTimeout(r, ms));
const req = (port, method, p, body) => new Promise((resolve, reject) => {
  const data = body === undefined ? null : Buffer.from(JSON.stringify(body));
  const r = http.request({ host: '127.0.0.1', port, method, path: p, headers: Object.assign({ Host: 'localhost:' + port, 'x-radteach': '1', 'Content-Type': 'application/json' }, data ? { 'Content-Length': data.length } : {}) }, res => { const c = []; res.on('data', d => c.push(d)); res.on('end', () => { const t = Buffer.concat(c).toString(); let j = null; try { j = JSON.parse(t); } catch (_) {} resolve({ status: res.statusCode, text: t, json: j }); }); });
  r.on('error', reject); if (data) r.write(data); r.end();
});
(async () => {
  const mock = http.createServer((q, res) => { q.resume(); q.on('end', () => { res.writeHead(200, { 'Content-Type': 'application/json' }); res.end(q.url.includes('/test') ? '{"success":true}' : q.url.includes('endpoint') ? '{"endpoint":"x","active":true}' : q.url.includes('quota') ? '{"type":"none"}' : '{}'); }); });
  await new Promise(r => mock.listen(0, '127.0.0.1', r));
  const mockA = await require(W + '/tests/mock-anthropic').start();
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'radteach-ui-'));
  const fake = path.join(dir, 'fake-cf'); fs.writeFileSync(fake, '#!/bin/sh\necho "INF |  https://ui-test.trycloudflare.com |" >&2\nexec sleep 3600\n', { mode: 0o755 });
  const PORT = 45000 + Math.floor(Math.random() * 4000);
  const base = 'http://127.0.0.1:' + mock.address().port;
  const srv = spawn(process.execPath, [W + '/server.js'], { env: Object.assign({}, process.env, { RADTEACH_DATA: dir, RADTEACH_PORT: String(PORT), RADTEACH_WEBHOOK_PORT: String(PORT + 1), LINE_API_BASE: base, LINE_DATA_BASE: base, ANTHROPIC_BASE_URL: mockA.url, RADTEACH_CLOUDFLARED: fake, RADTEACH_DECODER_CHECK: 'off', RADTEACH_INTRO_DELAY: '300' }), stdio: 'ignore' });
  const api = async (m, p, b) => { const r = await req(PORT, m, p, b); if (r.status >= 400) throw new Error(m + ' ' + p + ' ' + r.status + ' ' + r.text.slice(0, 200)); return r.json; };
  let browser;
  try {
    for (let i = 0; i < 60; i++) { try { if ((await req(PORT, 'GET', '/api/health')).status === 200) break; } catch (_) {} await sleep(200); }
    const today = U.nowInTz('Asia/Taipei').date;
    const s0 = await api('GET', '/api/state');
    await api('POST', '/api/settings', { sendMode: 'line', line: { channelAccessToken: 'test-token', channelSecret: 'x' }, holidays: s0.settings.holidays.filter(h => h.date !== today), makeupWorkdays: [today], ai: { enabled: true, apiKey: 'sk-ant-test', autoClassify: false, autoDedupe: false } });
    const rows = []; let n = 0;
    const add = (k, category, dx) => { for (let i = 0; i < k; i++) rows.push({ chartNo: String(91000000 + (++n)), category, diagnosis: dx + ' (' + (i + 1) + ')' }); };
    add(30, 'chest', 'Lobar pneumonia with air bronchogram'); add(12, 'chest', 'Pulmonary tuberculosis with cavity'); add(9, 'chest', 'Tension pneumothorax'); add(25, 'chest', 'Lung cancer with bone metastasis, stage IV');
    add(14, 'breast', 'Invasive ductal carcinoma, BI-RADS 5'); add(10, 'cardiac', 'Acute pulmonary embolism with RV strain'); add(20, 'abdomen', 'HCC in liver segment 8'); add(15, 'abdomen', 'Acute appendicitis with perforation');
    await api('POST', '/api/import/commit', { rows });
    await api('POST', '/api/rotations', { name: '2026-12 梯次', start: today, end: U.addDays(today, 29), hasSenior: true, members: [{ name: '王小明', level: 1 }] });
    for (let i = 0; i < 80; i++) { const h = (await req(PORT, 'GET', '/api/health')).json; const x = h.rotations[0].intros; if (x.sessions && x.claude === x.sessions) break; await sleep(200); }
    const st = await api('GET', '/api/state');
    const rot = st.rotations[0];
    const first = rot.schedule.find(e => e.setA.length);
    const msg = await api('GET', `/api/message?rot=${rot.id}&date=${first.date}&slot=${first.slot}`);

    browser = await chromium.launch();
    const errors = [];
    const page = await browser.newPage({ viewport: { width: 1280, height: 900 }, deviceScaleFactor: 1 });
    page.on('pageerror', e => errors.push('pageerror: ' + e.message));
    page.on('console', m => { if (m.type() === 'error') errors.push('console: ' + m.text()); });
    const posts = [];
    page.on('request', r => { if (r.method() === 'POST') posts.push(r.url().replace(/^.*\/api/, '/api') + ' ' + (r.postData() || '').slice(0, 160)); });
    await page.goto(`http://localhost:${PORT}/`);
    await page.waitForSelector('#view .card', { timeout: 10000 });
    const home = await page.locator('#view').innerText();
    console.log('[主選單] 含今日一節的主題與 Case 編號：', /【第一個月組】肺炎與感染/.test(home) && /Case 1/.test(home), '｜含導言：', /💬\s*(早安|午安|晚安)，今天看肺炎與感染/.test(home));
    await page.screenshot({ path: OUT + '/ui-home.png', fullPage: false });
    await page.click('button[data-page="schedule"]');
    await page.waitForSelector('table.sched');
    const sched = await page.locator('#view').innerText();
    console.log('[推播排程] 摘要：', (sched.match(/第一個月組：.*?例）/) || ['(無)'])[0], '｜', (sched.match(/每節導言：[^\n]*?已寫好/) || ['(無)'])[0]);
    console.log('[推播排程] 心臟未排入的提示：', /只在大六在科日期推播/.test(sched));
    await page.screenshot({ path: OUT + '/ui-schedule.png', fullPage: true });
    await page.locator('table.sched .ent', { hasText: '肺炎與感染' }).first().click();
    await page.waitForSelector('#se_intro_a');
    const nSel = await page.locator('select.se_a').count();
    const introVal = await page.inputValue('#se_intro_a');
    console.log('[編輯時段] 第一個月組下拉數：', nSel, '｜導言欄內容：', introVal.slice(0, 30) + '…', '｜有「請 Claude 重寫」按鈕：', await page.locator('button[data-act="introOne"]').count() > 0);
    await page.screenshot({ path: OUT + '/ui-editor.png' });
    await page.fill('#se_intro_a', '各位醫師早安，這是老師手寫的導言。');
    posts.length = 0;
    await page.click('button[data-act="saveSlot"]');
    await page.waitForSelector('#se_intro_a', { state: 'detached' });
    await sleep(300);
    console.log('[編輯時段] 儲存時送出的請求：', JSON.stringify(posts), '｜提示：', await page.locator('#toast').innerText());
    const edited = JSON.parse(posts[0].slice(posts[0].indexOf('{')));
    const after = (await api('GET', '/api/state')).rotations[0].schedule.find(e => e.date === edited.date && e.slot === edited.slot);
    console.log('[編輯時段] 儲存後：', JSON.stringify({ src: after.introA.src, text: after.introA.text, locked: !!after.locked, setA: after.setA.length }));
    await page.click('button[data-page="settings"]');
    await page.waitForSelector('#st_smin');
    console.log('[系統設定] 每節最少/最多：', await page.inputValue('#st_smin'), '/', await page.inputValue('#st_smax'), '｜自動寫導言勾選：', await page.isChecked('#in_auto'));
    await page.fill('#st_smax', '9');
    await page.click('button[data-act="saveSettings"]');
    await sleep(800);
    console.log('[系統設定] 儲存後 sessionMax =', (await api('GET', '/api/state')).settings.sessionMax);
    // 學員解碼頁（本機 /s/）：貼上連結 → 輸入密語 → 顯示 Case 編號、主題、導言
    const p2 = await browser.newPage({ viewport: { width: 420, height: 900 }, deviceScaleFactor: 1 });
    p2.on('pageerror', e => errors.push('decoder pageerror: ' + e.message));
    await p2.goto(`http://localhost:${PORT}/student/index.html#` + msg.token);
    await p2.waitForSelector('#pass', { timeout: 5000 });
    await p2.fill('#pass', rot.passphrase);
    await p2.click('#unlockBtn');
    await p2.waitForSelector('.case', { timeout: 8000 }).catch(() => {});
    const dec = await p2.locator('body').innerText();
    console.log('[學員解碼頁] Case 編號：', /Case 1\b/.test(dec), '｜主題：', /第一個月組｜肺炎與感染/.test(dec), '｜導言只在 LINE 訊息（v1.4.3 起連結裡不放）：', !/💬/.test(dec), '｜病歷號：', /9100\d{4}/.test(dec));
    const links = (msg.texts || [msg.text]).join('\n').match(/https?:\/\/\S+#v2\.\S+/g) || [];
    console.log('[推播訊息] 解碼連結：', links.length, '個 ｜最長', Math.max(0, ...links.map(l => l.length)), '字元（LINE 上限 1000）');
    await p2.screenshot({ path: OUT + '/ui-decoder.png', fullPage: false });
    console.log('JavaScript 錯誤：', errors.length ? errors.join(' | ') : '無');
  } finally { if (browser) await browser.close(); srv.kill(); mock.close(); mockA.server.close(); setTimeout(() => fs.rmSync(dir, { recursive: true, force: true }), 300); }
})().catch(e => { console.error('FAILED', e); process.exit(1); });
