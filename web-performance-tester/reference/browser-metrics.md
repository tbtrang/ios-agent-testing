# Đo bằng trình duyệt (TC-PERF03, TC-PERF06–13)

Mục lục: Chuẩn bị · Đo Core Web Vitals và dung lượng (1 lần chạy) · TC-PERF06 Dung lượng · TC-PERF07 Ảnh · TC-PERF08–11 Web Vitals · TC-PERF12 Render-blocking · TC-PERF03 Cache · TC-PERF13 Mobile

## Chuẩn bị

Đo hiệu năng cần một lần tải trang **sạch** (không cache, không cookie cũ), vì cache làm số liệu đẹp giả.

1. `browser_resize` 1440x900 (desktop).
2. `browser_tabs` `action: "new"`, `isolatedContext: "perf-<app>"`, `url: BASE_URL`. Context riêng = lần ghé đầu, cache trống.
3. `browser_wait_for` 3 giây cho trang tải và lắng xong.
4. **Không bấm gì** trong cửa sổ Chrome: thao tác của người dùng tạo ra long task và layout shift làm sai TBT/CLS. Nhắc người dùng đừng động vào.

`browser_evaluate` chỉ để **đọc** số liệu, không sửa trang.

## Đo Core Web Vitals và dung lượng trang (một lần chạy cho TC-PERF06, 08–11)

Chạy đúng đoạn này bằng `browser_evaluate` (nó trả Promise, chờ 1,2 giây để gom long task và LCP cuối):

```js
() => new Promise(resolve => {
  const out = {};
  const nav = performance.getEntriesByType('navigation')[0];
  if (nav) { out.ttfb_ms = Math.round(nav.responseStart); out.dcl_ms = Math.round(nav.domContentLoadedEventEnd); out.load_ms = Math.round(nav.loadEventEnd); out.docTransfer = nav.transferSize; }
  const fcp = performance.getEntriesByName('first-contentful-paint')[0];
  out.fcp_ms = fcp ? Math.round(fcp.startTime) : null;
  let lcp = 0, cls = 0, tbt = 0;
  try { new PerformanceObserver(l => { for (const e of l.getEntries()) lcp = e.startTime; }).observe({type:'largest-contentful-paint', buffered:true}); } catch(e){}
  try { new PerformanceObserver(l => { for (const e of l.getEntries()) if (!e.hadRecentInput) cls += e.value; }).observe({type:'layout-shift', buffered:true}); } catch(e){}
  try { new PerformanceObserver(l => { for (const e of l.getEntries()) tbt += Math.max(0, e.duration - 50); }).observe({type:'longtask', buffered:true}); } catch(e){}
  setTimeout(() => {
    out.lcp_ms = Math.round(lcp); out.cls = Math.round(cls*1000)/1000; out.tbt_ms = Math.round(tbt);
    const res = performance.getEntriesByType('resource');
    let total = out.docTransfer||0; const byType = {};
    for (const r of res) { const t = r.initiatorType||'other'; byType[t]=(byType[t]||0)+(r.transferSize||0); total += r.transferSize||0; }
    out.weight = {total_kb: Math.round(total/1024), requests: res.length+1, byType_kb: Object.fromEntries(Object.entries(byType).map(([k,v])=>[k,Math.round(v/1024)]))};
    out.uncompressed = res.filter(r => /script|css|link|fetch|xmlhttprequest/.test(r.initiatorType) && r.decodedBodySize>2048 && r.encodedBodySize>0 && r.encodedBodySize===r.decodedBodySize && !/\.(woff2?|ttf|otf|eot|png|jpe?g|gif|webp|avif|mp4|webm|ico)(\?|$)/i.test(r.name)).map(r=>({url:r.name.split('?')[0].replace(/^https?:\/\/[^/]+/,''), kb:Math.round(r.decodedBodySize/1024)})).slice(0,15);
    out.protocols = [...new Set(res.map(r=>r.nextHopProtocol).filter(Boolean))];
    resolve(out);
  }, 1200);
})
```

Các mốc thời gian là mili-giây tính từ lúc bắt đầu điều hướng. Số liệu đo một lần nên có nhiễu: nếu LCP/TBT sát ranh giới mức, tải lại trang (context mới) đo thêm một lần và lấy giá trị đại diện.

## TC-PERF06: Dung lượng trang và số request

Từ `out.weight`. So với `reference/rules.md`. Cột byType cho biết phần nào nặng (script, img, video...). `out.uncompressed` liệt kê tài nguyên văn bản (JS/CSS/JSON) **không được nén** (encoded = decoded): mỗi cái là một điểm cần bật gzip/brotli ở máy chủ. `out.protocols` nên chỉ có `h2` hoặc `h3`; thấy `http/1.1` thì ghi vào TC-PERF04.

Lưu ý: tài nguyên bên thứ ba (CDN khác) không gửi `Timing-Allow-Origin` thì `transferSize` = 0, nên tổng dung lượng có thể thấp hơn thực tế. Ghi chú điều này nếu trang có nhiều tài nguyên bên thứ ba.

## TC-PERF07: Ảnh chưa tối ưu

```js
() => [...document.images].map(img => ({
  src: (img.currentSrc||img.src).split('?')[0].replace(/^https?:\/\/[^/]+/,'').slice(-70),
  natural: img.naturalWidth+'x'+img.naturalHeight,
  shown: Math.round(img.width)+'x'+Math.round(img.height),
  oversizedX: img.width>0 ? Math.round(img.naturalWidth/img.width*10)/10 : null,
  loading: img.loading,
  modern: /\.(webp|avif)(\?|$)/i.test(img.currentSrc||img.src)
})).filter(i => i.natural !== '0x0')
```

- `oversizedX` ≥ 2 (ảnh gốc rộng gấp đôi khung hiển thị trở lên) → tốn băng thông thừa. Nhiều ảnh như vậy → Minor.
- Ảnh lớn (trong `weight.byType_kb.img` cao) dùng định dạng cũ (`modern: false`, đuôi .jpg/.png) → gợi ý WebP/AVIF, Minor nếu ảnh là phần nặng của trang.
- Ảnh dưới màn hình đầu không có `loading="lazy"` → gợi ý, Trivial.

## TC-PERF08–11: Web Vitals (xếp loại theo rules.md)

- **TC-PERF08 FCP** (`fcp_ms`): nội dung đầu tiên hiện ra.
- **TC-PERF09 LCP** (`lcp_ms`): phần tử lớn nhất hiện ra — thường là ảnh hero hoặc tiêu đề. Chỉ số quan trọng nhất.
- **TC-PERF10 CLS** (`cls`): trang xê dịch bao nhiêu khi tải. Cao thường do ảnh/quảng cáo không đặt sẵn kích thước.
- **TC-PERF11 TBT** (`tbt_ms`): tổng thời gian luồng chính bị JavaScript chặn. Đây là chỉ số **phòng thí nghiệm** xấp xỉ cho INP (độ trễ khi người dùng bấm). Ghi rõ trong report: INP thật cần dữ liệu người dùng thực (CrUX / PageSpeed Insights).

## TC-PERF12: Tài nguyên chặn hiển thị

```js
() => ({
  blockingScripts: [...document.querySelectorAll('head script[src]')].filter(s=>!s.defer && !s.async && s.type!=='module').map(s=>s.src.split('?')[0].replace(/^https?:\/\/[^/]+/,'').slice(-70)),
  stylesheets: document.querySelectorAll('head link[rel=stylesheet]').length,
  totalScripts: document.scripts.length,
  preconnect: [...document.querySelectorAll('link[rel=preconnect],link[rel=dns-prefetch]')].map(l=>l.href)
})
```

- `blockingScripts` không rỗng → script đồng bộ trong `<head>` chặn hiển thị. Thêm `defer`/`async` hoặc chuyển xuống cuối `<body>`. Minor.
- Nhiều stylesheet lớn tải đồng bộ cũng chặn hiển thị: ghi chú nếu FCP/LCP cao.

## TC-PERF03: Cache tài nguyên tĩnh

Tài nguyên tĩnh (JS/CSS/ảnh có tên băm như `index-BfZr_wSI.js`) nên có cache dài. `performance` không đọc được header cache, nên lấy 2–3 URL tài nguyên tĩnh từ `out.weight`/snapshot rồi kiểm tra bằng bash (mỗi URL 1 request):

```bash
curl -sS -D - -o /dev/null --max-time 15 -A "Mozilla/5.0 (compatible; web-performance-tester/1.0)" "<url-tài-nguyên-tĩnh>" | grep -i -E "cache-control|expires|etag|age"
```

- `Cache-Control: max-age` ≥ 1 tháng (2592000) cho file có tên băm → tốt.
- `no-cache`/`max-age=0`/không có Cache-Control trên file tĩnh có tên băm → Minor (mất cơ hội cache, khách quay lại tải lại từ đầu).
- File HTML để `no-cache` là hợp lý, không tính lỗi.

## TC-PERF13: Hiển thị và đo trên mobile

1. `browser_resize` 390x844, mở trang trong context mới (`perf-<app>-mobile`), chờ 3 giây, chạy lại đoạn đo Core Web Vitals ở trên.
2. So LCP/CLS/TBT mobile với desktop. Màn hình nhỏ thường LCP cao hơn.
3. `browser_take_screenshot` lưu `TC-PERF13_mobile.png`.
4. `browser_resize` về 1440x900.

**Giới hạn quan trọng, phải ghi vào report:** công cụ trình duyệt ở đây **không giả lập mạng 4G chậm hay CPU yếu** của điện thoại thật. Số mobile đo được là của máy tính với màn hình nhỏ, nên lạc quan hơn thực tế. Để có số mobile đúng (CPU x4, mạng 4G), dùng https://pagespeed.web.dev/ (nhập URL, Google chạy Lighthouse trên mobile mô phỏng) hoặc Chrome DevTools > Lighthouse > Mobile. Nêu link này trong report để người dùng kiểm chứng.
