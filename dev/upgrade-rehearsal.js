// 升級演練（發布新版前必跑）：安裝舊版安裝包 → 匯入假個案、建梯次 → 用安裝程式同樣的方式（unzip -oq 到同一個位置）蓋上新版 → 逐筆比對個案
// 用法：node dev/upgrade-rehearsal.js download/radteach-v舊版.zip download/radteach-v新版.zip
// 全部在系統暫存資料夾裡進行，用的是假個案；不會碰 ~/radteach，也不需要 LINE 或 Claude。結束時自動刪除暫存資料夾。
const http = require('http'), fs = require('fs'), os = require('os'), path = require('path'), crypto = require('crypto');
const { spawn, execFileSync } = require('child_process');
const [OLDZIP, NEWZIP] = process.argv.slice(2).map(p => path.resolve(p));
if (!OLDZIP || !NEWZIP) { console.error('用法：node dev/upgrade-rehearsal.js <舊版.zip> <新版.zip>'); process.exit(64); }
const HOME = fs.mkdtempSync(path.join(os.tmpdir(), 'radteach-rehearsal-'));
const sleep = ms => new Promise(r => setTimeout(r, ms));
const sha = f => crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex').slice(0, 16);
const req = (port, method, p, body) => new Promise((resolve, reject) => { const data = body === undefined ? null : Buffer.from(JSON.stringify(body)); const r = http.request({ host: '127.0.0.1', port, method, path: p, headers: Object.assign({ Host: 'localhost:' + port, 'x-radteach': '1', 'Content-Type': 'application/json' }, data ? { 'Content-Length': data.length } : {}) }, res => { const c = []; res.on('data', d => c.push(d)); res.on('end', () => { const t = Buffer.concat(c).toString(); let j = null; try { j = JSON.parse(t); } catch (_) {} resolve({ status: res.statusCode, text: t, json: j }); }); }); r.on('error', reject); if (data) r.write(data); r.end(); });
async function run(dir, fn) {
  const PORT = 47000 + Math.floor(Math.random() * 2000);
  const srv = spawn(process.execPath, [path.join(dir, 'server.js')], { cwd: dir, env: Object.assign({}, process.env, { RADTEACH_PORT: String(PORT), RADTEACH_WEBHOOK_PORT: String(PORT + 1), RADTEACH_DECODER_CHECK: 'off', RADTEACH_DATA: '' }), stdio: 'ignore' });
  const api = async (m, p, b) => { const r = await req(PORT, m, p, b); if (r.status >= 400) throw new Error(m + ' ' + p + ' ' + r.status + ' ' + r.text.slice(0, 200)); return r.json; };
  try { for (let i = 0; i < 60; i++) { try { if ((await req(PORT, 'GET', '/api/rev')).status === 200) break; } catch (_) {} await sleep(200); } return await fn(api); }
  finally { srv.kill('SIGTERM'); await sleep(600); }
}
(async () => {
  const R = path.join(HOME, 'radteach'), DB = path.join(R, 'data', 'db.json');
  execFileSync('unzip', ['-oq', OLDZIP, '-d', HOME]);
  console.log('1) 安裝舊版：', /const VERSION = '([\d.]+)'/.exec(fs.readFileSync(path.join(R, 'server.js'), 'utf8'))[1]);
  const pick = c => [c.id, c.chartNo, c.category, c.unit, c.diagnosis].join('|');
  const before = await run(R, async api => {
    const rows = []; let n = 0;
    const add = (k, category, dx) => { for (let i = 0; i < k; i++) rows.push({ chartNo: String(94000000 + (++n)), category, diagnosis: dx + ' (' + (i + 1) + ')' }); };
    add(60, 'chest', 'Lobar pneumonia with air bronchogram'); add(40, 'chest', 'Lung cancer with bone metastasis, stage IV'); add(30, 'breast', 'Invasive ductal carcinoma, BI-RADS 5'); add(50, 'abdomen', 'HCC in liver segment 8');
    const r = await api('POST', '/api/import/commit', { rows });
    const h = await api('GET', '/api/health');
    const d = new Date(Date.now() + 8 * 3600000), ym = d.toISOString().slice(0, 7), last = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 2, 0)).toISOString().slice(0, 10);
    await api('POST', '/api/rotations', { name: '演練梯次', start: ym + '-01', end: last, hasSenior: true }); // 本月＋下個月，一定有還沒到的日子
    const st = await api('GET', '/api/state');
    const sizes = st.rotations[0].schedule.map(e => e.setA.length);
    console.log(`   舊版匯入 ${r.added} 個假個案；/api/health counts.cases=${h.counts.cases}；梯次每個時段個案數：最少 ${Math.min(...sizes)}、最多 ${Math.max(...sizes)}，共排了 ${st.rotations[0].schedule.flatMap(e => [...e.setA, ...e.setB]).length} 例`);
    return st.cases.map(pick);
  });
  const filesBefore = fs.readdirSync(path.join(R, 'data')).sort();
  const shaBefore = sha(DB);
  console.log('   data/ 內容：', filesBefore.join(', '), '｜db.json sha256:', shaBefore, '｜大小', fs.statSync(DB).size);
  execFileSync('unzip', ['-oq', NEWZIP, '-d', HOME]);   // 與 install.sh 相同：解壓縮到同一個位置
  console.log('2) 蓋上新版安裝包後：程式版本', /const VERSION = '([\d.]+)'/.exec(fs.readFileSync(path.join(R, 'server.js'), 'utf8'))[1], '｜db.json sha256:', sha(DB), sha(DB) === shaBefore ? '（與更新前完全相同）' : '（不同！）', '｜data/ 內容：', fs.readdirSync(path.join(R, 'data')).sort().join(', '));
  if (sha(DB) !== shaBefore) process.exitCode = 1;
  await run(R, async api => {
    const h = await api('GET', '/api/health');
    const st = await api('GET', '/api/state');
    const after = st.cases.map(pick);
    const same = JSON.stringify(after) === JSON.stringify(before);
    console.log(`3) 啟動 v${h.version}：counts.cases=${h.counts.cases}；個案清單與更新前逐筆比對：${same ? '完全相同（' + after.length + ' 筆）' : '不同！'}`);
    const r = st.rotations[0];
    const sA = r.schedule.map(e => e.setA.length).filter(Boolean), sB = r.schedule.map(e => e.setB.length).filter(Boolean);
    const all = r.schedule.flatMap(e => [...e.setA, ...e.setB]);
    console.log(`   梯次（尚未推播的時段）：第一個月組 ${sA.length} 節（每節 ${Math.min(...sA)}–${Math.max(...sA)} 例，共 ${sA.reduce((a, b) => a + b, 0)} 例）、第二個月組 ${sB.length} 節（每節 ${Math.min(...sB)}–${Math.max(...sB)} 例，共 ${sB.reduce((a, b) => a + b, 0)} 例）；排入 ${all.length} / ${after.length} 例，重複 ${all.length - new Set(all).size}`);
    if (!same || all.length !== new Set(all).size) process.exitCode = 1;
  });
  const bk = fs.readdirSync(path.join(R, 'data', 'backups')).sort();
  console.log('4) data/backups/：', bk.join(', '));
  if (sha(DB) && process.exitCode) console.log('❌ 演練失敗：新版不可以發布'); else console.log('✅ 演練通過：更新後個案完全相同');
  fs.rmSync(HOME, { recursive: true, force: true });
})().catch(e => { console.error('FAILED', e); process.exit(1); });
