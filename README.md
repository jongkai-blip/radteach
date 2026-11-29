# 影像自學個案（學員解碼／學習報告頁）

這個網站放的是學員用的網頁 `index.html`，**不含任何病人資料**：

- LINE 群組裡的連結帶著一段加密內容（在網址 `#` 後面，不會傳到任何伺服器）。
- 學員輸入老師當面告知的「梯次密語」後，在自己的手機上解密，看到病歷號碼與個案資訊。
- 學員也可以在這裡寫學習報告（影像截圖＋診斷＋心得），產生報告圖片與文字傳回 LINE。

## 老師的 Mac：一行指令安裝／更新平台

打開「終端機」，貼上：

```
curl -fsSL https://jongkai-blip.github.io/radteach/install.sh | bash
```

平台會安裝在 `~/radteach`，登入 Mac 後自動在背景執行；管理介面 http://localhost:8787 。
個案資料只存在老師的 Mac（`~/radteach/data/`），不會上傳到這裡。

## 最後設定小幫手（更新＋檢查 LINE Webhook、梯次、群組）

打開「終端機」，貼上（`@` 後面換成你的 LINE 官方帳號 ID，可省略）：

```
curl -fsSL https://jongkai-blip.github.io/radteach/finish-setup.sh | bash -s -- @你的官方帳號ID
```

會依序：更新平台（保留 `data/`）→ 用白話說明目前狀態 → 需要時自動打開 LINE 官方帳號後台並說明要點哪裡 →
自動測試 Webhook（點完不用回終端機，按 Enter 可立即測）→ 提醒建立梯次、邀請機器人進群組，最後列出還剩什麼。
只呼叫不含個資的 `/api/health` 與 `/api/tunnel/test`，不讀取 `data/`。可重複執行。
