// 瀏覽器端到端（v1.4.5）：學員頁（另一個網域，模擬 GitHub Pages）→ 寫報告、加截圖 → 「直接送出給老師」→ 老師電腦收到
// 用法：node dev/web-report-smoke.js "$PWD/.work/radteach"   （需要 Playwright；全部在暫存資料夾、假個案，不碰 ~/radteach）
const http = require('http'), fs = require('fs'), os = require('os'), path = require('path'), crypto = require('crypto'), assert = require('assert');
const { spawn } = require('child_process');
const { chromium } = require('playwright');
const SRC = path.resolve(process.argv[2] || path.join(__dirname, '..', '.work', 'radteach'));
const C = require(SRC + '/lib/cipher'), U = require(SRC + '/lib/util');
const sleep = ms => new Promise(r => setTimeout(r, ms));
const req = (port, method, p, body) => new Promise((resolve, reject) => { const data = body === undefined ? null : Buffer.from(JSON.stringify(body)); const r = http.request({ host: '127.0.0.1', port, method, path: p, headers: Object.assign({ Host: 'localhost:' + port, 'x-radteach': '1', 'Content-Type': 'application/json' }, data ? { 'Content-Length': data.length } : {}) }, res => { const c = []; res.on('data', d => c.push(d)); res.on('end', () => { const t = Buffer.concat(c).toString(); let j = null; try { j = JSON.parse(t); } catch (_) {} resolve({ status: res.statusCode, json: j, text: t }); }); }); r.on('error', reject); if (data) r.write(data); r.end(); });
(async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'rt-bw-'));
  const PORT = 46000 + Math.floor(Math.random() * 3000), WPORT = PORT + 1;
  const srv = spawn(process.execPath, [SRC + '/server.js'], { env: Object.assign({}, process.env, { RADTEACH_DATA: dir, RADTEACH_PORT: String(PORT), RADTEACH_WEBHOOK_PORT: String(WPORT), RADTEACH_DECODER_CHECK: 'off', RADTEACH_INTRO_DELAY: '600000' }), stdio: 'ignore' });
  const pageSrv = http.createServer((q, s) => { s.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' }); s.end(fs.readFileSync(SRC + '/public/student/index.html')); });
  await new Promise(r => pageSrv.listen(0, '127.0.0.1', r));
  const pageBase = `http://127.0.0.1:${pageSrv.address().port}/`;
  const browser = await chromium.launch();
  try {
    for (let i = 0; i < 60; i++) { try { if ((await req(PORT, 'GET', '/api/health')).status === 200) break; } catch (_) {} await sleep(200); }
    const today = U.nowInTz('Asia/Taipei').date;
    await req(PORT, 'POST', '/api/import/commit', { rows: [{ chartNo: '98001234', category: 'chest', diagnosis: 'Insulinoma, pancreatic tail' }] });
    await req(PORT, 'POST', '/api/rotations', { name: '瀏覽器測試梯次', start: today, end: U.addDays(today, 30) });
    const st = (await req(PORT, 'GET', '/api/state')).json;
    const rot = st.rotations[0], c = st.cases[0];
    const mk = w => C.encryptPayloadV2({ t: '12/2（三） 上午', r: rot.name, d: today, s: 'AM', exp: U.addDays(today, 60), w, wt: Math.floor(Date.now() / 60000), g: [{ n: '第一個月組', c: [{ id: c.id, no: c.chartNo, k: '胸腔肺部', dx: c.diagnosis }] }] }, rot.passphrase, rot.salt);
    const page = await (await browser.newContext({ viewport: { width: 420, height: 900 } })).newPage();
    const errs = []; page.on('pageerror', e => errs.push(e.message));
    // A) 收件網址指向「老師電腦」（這裡是本機的 Webhook 連接埠，等同 cloudflared 通道）
    await page.goto(pageBase + '?openExternalBrowser=1#' + mk(`http://127.0.0.1:${WPORT}/s/api/report`));
    await page.waitForSelector('#unlockBox:not([hidden])'); await page.fill('#pass', rot.passphrase); await page.click('#unlockBtn');
    await page.waitForSelector('#caseList .case');
    await page.click('[data-report]');
    await page.fill('#rName', '瀏覽器學員'); await page.selectOption('#rRole', 'R1');
    await page.fill('#rFind', '胰臟尾部 1.7 cm 動脈期均勻強化結節'); await page.fill('#rDx', 'Insulinoma'); await page.fill('#rBasis', '手術病理證實 insulinoma'); await page.fill('#rRefl', '動脈期才明顯');
    // 加一張截圖 → 遮蓋編輯器按「完成」
    const png = path.join(dir, 'shot.png');
    fs.writeFileSync(png, Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAIAAAAlC+aJAAAAQ0lEQVR42u3PMQ0AAAgDIJfc6BrDzwEbqkvGgxkzZsyYMWPGjBkzZsyYMWPGjBkzZsyYMWPGjBkzZsyYMWPGjBnfB/0A5mAb3PwAAAAASUVORK5CYII=', 'base64'));
    await page.setInputFiles('#fileIn', png);
    await page.waitForSelector('#editor:not([hidden])'); await page.click('#edDone');
    await page.waitForFunction(() => document.querySelectorAll('#imgList img').length === 1);
    await page.click('#makeBtn');
    await page.waitForSelector('#outBox:not([hidden])');
    const vis = await page.isVisible('#webSubmitBtn');
    assert.ok(vis, '應該出現「直接送出給老師」');
    console.log('  ✅ 產生報告後出現「✅ 直接送出給老師」，LINE 的傳送方式也還在：', await page.isVisible('#copyBtn'));
    // v1.5.2：報告預覽的上方也有一個大按鈕；產生報告後不用捲動就看得到
    await page.waitForFunction(() => { const r = document.querySelector('#webSubmitTop').getBoundingClientRect(); return r.top >= 0 && r.bottom <= innerHeight; }, null, { timeout: 5000 });
    const box = sel => page.evaluate(q => { const r = document.querySelector(q).getBoundingClientRect(); return { h: Math.round(r.height), w: Math.round(r.width), top: Math.round(r.top + scrollY) }; }, sel);
    const [bTop, bBot, img] = [await box('#webSubmitTop'), await box('#webSubmitBtn'), await box('#outImg')];
    assert.ok(bTop.h >= 50 && bBot.h >= 50 && bTop.w >= 300 && bBot.w >= 300, JSON.stringify([bTop, bBot]));
    assert.ok(bTop.top < img.top && bBot.top > img.top + img.h, '一個在報告圖片上方、一個在下方');
    console.log(`  ✅ 產生報告後畫面上就看得到大的「直接送出給老師」（上方 ${bTop.w}×${bTop.h}，圖片下方再一個）`);
    await page.click('#webSubmitTop');
    await page.waitForFunction(() => /已送到老師的電腦|err/.test(document.querySelector('#webMsg').innerHTML), null, { timeout: 30000 });
    const okMsg = await page.textContent('#webMsg');
    assert.ok(okMsg.includes('已送到老師的電腦'), okMsg);
    assert.strictEqual(await page.textContent('#webMsgTop'), okMsg, '上方也顯示同樣的結果');
    assert.ok(await page.isDisabled('#webSubmitTop') && (await page.textContent('#webSubmitTop')).includes('已送出'), '上方按鈕也鎖住');
    console.log('  ✅ 按上方的按鈕送出，學員看到：' + okMsg.trim());
    const reps = (await req(PORT, 'GET', '/api/reports')).json.filter(r => r.source === 'web');
    assert.strictEqual(reps.length, 1);
    assert.deepStrictEqual([reps[0].caseId, reps[0].studentName, reps[0].role, reps[0].diagnosis, reps[0].basis, reps[0].images.length], [c.id, '瀏覽器學員', 'R1', 'Insulinoma', '手術病理證實 insulinoma', 1]);
    console.log('  ✅ 診斷依據（v1.5.1）也送到了：' + reps[0].basis);
    console.log(`  ✅ 老師電腦收到：${reps[0].caseId}｜${reps[0].studentName}（${reps[0].role}）｜診斷 ${reps[0].diagnosis}｜截圖 ${reps[0].images.length} 張｜自動評分 ${reps[0].score ?? (reps[0].auto && reps[0].auto.score)}`);
    // 再按一次（按鈕已鎖住）
    assert.ok(await page.isDisabled('#webSubmitBtn'), '送出後按鈕鎖住，避免重複送');
    // B) 收件網址失效（例如 Mac 重開、通道換了網址）→ 說明清楚，改用 LINE 或輸入「今日」
    const page2 = await (await browser.newContext({ viewport: { width: 420, height: 900 } })).newPage();
    page2.on('pageerror', e => errs.push(e.message));
    await page2.goto(pageBase + '#' + mk('http://127.0.0.1:9/s/api/report'));
    await page2.waitForSelector('#unlockBox:not([hidden])'); await page2.fill('#pass', rot.passphrase); await page2.click('#unlockBtn');
    await page2.waitForSelector('#caseList .case'); await page2.click('[data-report]');
    await page2.fill('#rName', '另一位學員'); await page2.fill('#rDx', 'Insulinoma');
    const seen2 = []; page2.on('dialog', d => { seen2.push(d.message()); d.accept(); }); // 沒填診斷依據、沒有截圖的確認
    await page2.click('#makeBtn'); await page2.waitForSelector('#outBox:not([hidden])');
    assert.ok(seen2.length === 2 && seen2[0].includes('診斷依據') && seen2[1].includes('截圖'), JSON.stringify(seen2));
    console.log('  ✅ 沒填診斷依據時先提醒一次（可以照樣產生報告）：' + seen2[0]);
    await page2.click('#webSubmitBtn');
    await page2.waitForFunction(() => document.querySelector('#webMsg').textContent.length > 0, null, { timeout: 30000 });
    const fail = await page2.textContent('#webMsg');
    assert.ok(fail.includes('連不到老師的電腦') && fail.includes('今日'), fail);
    assert.strictEqual(await page2.textContent('#webMsgTop'), fail, '上方也顯示同樣的說明');
    assert.ok(!(await page2.isDisabled('#webSubmitTop')), '上方按鈕也可以再按');
    assert.ok(!(await page2.isDisabled('#webSubmitBtn')), '失敗後可以再按');
    console.log('  ✅ 收件網址失效時，學員看到：' + fail.trim());
    // C) 沒有收件網址的舊連結（v1.4.4 以前）→ 只顯示 LINE 傳送方式
    const page3 = await (await browser.newContext({ viewport: { width: 420, height: 900 } })).newPage();
    await page3.goto(pageBase + '#' + mk(undefined));
    await page3.waitForSelector('#unlockBox:not([hidden])'); await page3.fill('#pass', rot.passphrase); await page3.click('#unlockBtn');
    await page3.waitForSelector('#caseList .case'); await page3.click('[data-report]');
    await page3.fill('#rName', '舊連結學員'); await page3.fill('#rDx', 'Insulinoma');
    page3.on('dialog', d => d.accept());
    await page3.click('#makeBtn'); await page3.waitForSelector('#outBox:not([hidden])');
    assert.ok(!(await page3.isVisible('#webSubmitBtn')) && !(await page3.isVisible('#webSubmitTop')) && await page3.isVisible('#copyBtn'));
    console.log('  ✅ 舊連結（沒有收件網址）只顯示 LINE 傳送，不會出現壞掉的送出按鈕');
    assert.deepStrictEqual(errs, []);
    console.log('  ✅ 頁面沒有任何 JavaScript 錯誤');
  } finally { await browser.close(); srv.kill(); pageSrv.close(); setTimeout(() => fs.rmSync(dir, { recursive: true, force: true }), 300); }
})().catch(e => { console.error('  ❌', e.message); process.exitCode = 1; });
