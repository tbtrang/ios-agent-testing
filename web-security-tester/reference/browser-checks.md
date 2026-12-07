# Kiểm tra bằng trình duyệt (TC-SEC11–15)

Mục lục: Chuẩn bị · TC-SEC11 Mixed content · TC-SEC12 Form và mật khẩu · TC-SEC13 Script bên thứ ba và SRI · TC-SEC14 Thư viện JS có lỗ hổng · TC-SEC15 Tracker và đồng ý cookie · Bổ sung cho TC-SEC07

## Chuẩn bị

1. `browser_tabs` với `action: "new"`, `isolatedContext: "sec-<app>"`, `url: BASE_URL`. Context riêng giống một khách lần đầu ghé: chưa có cookie, chưa chọn gì ở banner cookie. Điều này quan trọng cho TC-SEC15.
2. `browser_wait_for` khoảng 5 giây để script bên thứ ba kịp chạy.
3. **Không bấm gì** cho tới bước của TC-SEC15. Cửa sổ Chrome đang hiện trên màn hình: nhắc người dùng đừng thao tác trong cửa sổ đó, vì một cú bấm của họ có thể làm sai kết quả.
4. Chụp `TC-SEC15_first_load.png` (thấy banner cookie nếu có). Lưu screenshot: tool trả về đường dẫn file, `mv` file đó vào `REPORT_DIR`.

`browser_evaluate` chỉ dùng để **đọc**. Không sửa trang, không đọc giá trị cookie, localStorage hay token.

## TC-SEC11: Mixed content

Trang HTTPS tải tài nguyên qua `http://` thì kẻ ở cùng mạng (Wi-Fi công cộng) có thể sửa tài nguyên đó.

```js
() => ({
  resources: performance.getEntriesByType('resource').map(e => e.name).filter(u => u.startsWith('http:')),
  elements: [...document.querySelectorAll('script[src^="http:"],link[rel="stylesheet"][href^="http:"],iframe[src^="http:"],img[src^="http:"],video[src^="http:"],audio[src^="http:"],source[src^="http:"]')].map(e => e.outerHTML.slice(0, 150))
})
```

Thêm `browser_console_messages` mức `error` và tìm "Mixed Content", "Content Security Policy", "Refused to".
- Script/CSS/iframe qua http → **Major**. Ảnh/video qua http → **Minor**.
- Lỗi CSP trong console: ghi chú (CSP đang chặn thứ gì đó; có thể làm hỏng tính năng). Không tính FAIL.

## TC-SEC12: Form và mật khẩu

```js
() => [...document.forms].map(f => ({
  action: f.action, method: (f.method || 'get').toLowerCase(),
  password: !!f.querySelector('input[type=password]'),
  pwAutocomplete: f.querySelector('input[type=password]')?.getAttribute('autocomplete') ?? null,
  hiddenNames: [...f.querySelectorAll('input[type=hidden]')].map(i => i.name)
}))
```

Kiểm tra trang chủ, và trang đăng nhập nếu có link "Login / Đăng nhập / Sign in" cùng tên miền. Chỉ **mở** trang đó, không điền, không bấm gửi.
- Form có mật khẩu trên trang `http://`, hoặc `action` trỏ tới `http://` → **Critical**.
- Form có mật khẩu dùng `method=get` (mật khẩu sẽ nằm trên URL, lọt vào log) → **Major**.
- Form đăng nhập không có trường ẩn kiểu `csrf`/`_token`: chỉ ghi chú. Nhiều framework chống CSRF bằng cách khác (SameSite cookie, header), nên không đủ bằng chứng để kết luận.
- Không có form nào → PASS, ghi "trang không có form".

## TC-SEC13: Script bên thứ ba và SRI

```js
() => [...document.scripts].filter(s => s.src).map(s => ({
  src: s.src, thirdParty: new URL(s.src).hostname !== location.hostname &&
    !new URL(s.src).hostname.endsWith('.' + location.hostname.replace(/^www\./, '')),
  integrity: !!s.integrity
}))
```

- Liệt kê tên miền bên thứ ba có script chạy trên trang (đưa vào report để đội phát triển biết trang đang tin ai).
- Script từ CDN công cộng (cdnjs, jsdelivr, unpkg, code.jquery.com...) không có `integrity` → **Minor**: nếu CDN bị xâm nhập, script trên trang bị thay theo.
- Script của dịch vụ có thể đổi nội dung bất cứ lúc nào (Google Tag Manager, analytics, chat widget) không dùng được SRI, nên không tính lỗi. Chỉ liệt kê.

## TC-SEC14: Thư viện JS có lỗ hổng đã biết

```js
() => {
  const w = window, jq = w.jQuery || w.$;
  return {
    jquery: jq?.fn?.jquery, jqueryUI: jq?.ui?.version,
    bootstrap: w.bootstrap?.Tooltip?.VERSION || jq?.fn?.tooltip?.Constructor?.VERSION,
    angularjs: w.angular?.version?.full, lodash: w._?.VERSION, moment: w.moment?.version,
    handlebars: w.Handlebars?.VERSION, vue: w.Vue?.version, react: w.React?.version,
    scriptUrls: [...document.scripts].map(s => s.src).filter(s => /\d+\.\d+/.test(s))
  };
}
```

Đọc thêm phiên bản trong tên file script (ví dụ `jquery-1.12.4.min.js`). So với bảng dưới. Bảng này là mốc tối thiểu, không đầy đủ: nếu nghi ngờ, ghi rõ "cần kiểm tra thêm trên https://security.snyk.io hoặc https://github.com/advisories".

| Thư viện | Có lỗ hổng đã công bố nếu | Severity |
|---|---|---|
| jQuery | < 3.5.0 (XSS, CVE-2020-11022/11023); 1.x/2.x → nặng hơn | Minor; 1.x → Major |
| jQuery UI | < 1.13.2 (XSS, CVE-2021-41182/41183/41184, CVE-2022-31160) | Minor |
| Bootstrap | 3.x < 3.4.1, 4.x < 4.3.1 (XSS, CVE-2019-8331) | Minor |
| AngularJS (1.x) | mọi bản 1.x (hết hỗ trợ từ 12/2021, nhiều CVE) | Minor; < 1.6 → Major |
| Lodash | < 4.17.21 (prototype pollution, command injection) | Minor |
| Moment.js | < 2.29.4 (ReDoS, CVE-2022-31129) | Minor |
| Handlebars | < 4.7.7 (prototype pollution, RCE khi biên dịch template từ người dùng) | Minor |
| Vue | 2.x (hết hỗ trợ từ 12/2023) | Trivial |

Không phát hiện thư viện nào, hoặc chỉ có bản mới → PASS. Ghi các phiên bản đã thấy vào cột Ghi chú.

## TC-SEC15: Tracker và đồng ý cookie

Mục này kiểm tra trang có làm đúng điều banner cookie và chính sách riêng tư đã hứa không. Gửi dữ liệu người dùng cho bên quảng cáo/analytics trước khi họ đồng ý là vi phạm phổ biến theo GDPR và luật bảo vệ dữ liệu cá nhân của nhiều nước, kể cả Việt Nam.

1. Vẫn ở context sạch từ phần Chuẩn bị, chưa bấm gì: `browser_network_requests` (`static: true`) với filter
   `google-analytics|analytics\.google|doubleclick|facebook\.com/tr|connect\.facebook|analytics\.tiktok|hotjar|clarity\.ms|px\.ads\.linkedin|snap\.licdn|ads-twitter|analytics\.twitter|bat\.bing|segment\.(io|com)|mixpanel|amplitude|criteo|taboola|mc\.yandex`.
   Ghi lại request nào **gửi dữ liệu** (ví dụ `/collect`, `/tr/?ev=`, `PageView`). Chỉ tải file thư viện như `gtm.js` thì chưa phải gửi dữ liệu.
2. `browser_snapshot`: có banner cookie không? Đọc banner nói gì (mặc định bật/tắt mục nào, có hứa "chỉ chạy khi bạn đồng ý" không).
3. Có banner → bấm nút **từ chối** (Decline / Reject / Chỉ cần thiết). Chỉ nút từ chối, không bao giờ "Accept". Đây là thao tác duy nhất được phép trong skill: nó chỉ lưu lựa chọn cookie của trình duyệt test, không ghi dữ liệu nghiệp vụ. Rồi `browser_navigate` lại `BASE_URL`, chờ 5 giây, lặp lại bước 1 (`browser_network_requests` chỉ tính từ lần tải mới).
4. Chụp `TC-SEC15_after_decline.png`.

Xác nhận lại trước khi kết luận lỗi: thấy tracker gửi dữ liệu thì làm lại phần Chuẩn bị và bước 1 trong một context mới (`isolatedContext` tên khác), chụp ngay khi trang vừa tải. Lý do: cửa sổ Chrome hiện trên màn hình, chỉ một cú bấm "Accept" của người đang xem cũng làm tracker chạy. Dấu hiệu có người thao tác: banner tự đóng, trang tự cuộn, tab tự chuyển trang. Kết quả hai lần khác nhau → ghi "không ổn định, cần kiểm tra thủ công" thay vì kết luận lỗi.

Kết luận:
- Có banner, và tracker gửi dữ liệu trước khi chọn hoặc sau khi đã từ chối (lặp lại được ở cả 2 lần) → **Major** (trang không làm đúng điều đã hứa).
- Banner/chính sách khẳng định không dùng một công cụ (ví dụ "We do not deploy a Meta Pixel") mà công cụ đó vẫn chạy → nêu rõ trong bug, trích nguyên văn câu đó.
- Không có banner nào mà vẫn có tracker gửi dữ liệu → **Minor**, ghi chú "tuỳ luật áp dụng cho trang".
- Tham số `gcd=` trong request Google có chữ `l` ở các vị trí consent, hoặc thiếu `gcs=`: Consent Mode chưa đặt mặc định "denied". Đây là bằng chứng phụ, ghi vào bug.

Đóng tab context riêng khi xong (`browser_tabs` `action: "close"`).

## Bổ sung cho TC-SEC07 (cookie do JavaScript đặt)

Script chỉ thấy cookie server gửi qua header. Cookie do JavaScript tạo thì xem bằng:

```js
() => document.cookie.split(';').map(c => c.split('=')[0].trim()).filter(Boolean)
```

Chỉ lấy **tên**, không lấy giá trị. Cookie đọc được bằng JavaScript thì chắc chắn không có HttpOnly. Nếu tên giống cookie phiên đăng nhập (`session`, `sid`, `token`, `auth`, `jwt`) → **Major**, cập nhật TC-SEC07. Cookie analytics (`_ga`, `_fbp`...) không tính lỗi bảo mật; nếu xuất hiện trước khi đồng ý thì đưa vào TC-SEC15.
