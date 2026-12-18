---
name: ops-ssl-domain-expiry-watchdog
description: >-
  Kích hoạt khi: Doanh nghiệp quản lý nhiều tên miền chính, tên miền phụ hoặc tên miền khách hàng và từng gặp sự cố website báo lỗi bảo mật đỏ vì SSL hết hạn. Xây dựng cơ chế theo dõi tự động thời hạn chứng chỉ SSL/TLS của mọi tên miền/API và ngày hết hạn đăng ký tên miền (WHOIS/RDAP), gửi cảnh báo sớm trước 30, 14, 7 và 3 ngày về Zalo/Telegram/Email để không bao giờ sập web vì quên gia hạn. Đầu ra: Danh mục kiểm kê 100% tên miền và endpoint HTTPS của doanh nghiệp.
---

# Thiết lập giám sát tự động ngày hết hạn chứng chỉ SSL và tên miền

> **Nhóm chuyên môn:** Hạ tầng Cloud, VPS, DevOps & SecOps | **Repository:** `vbc-official/ops-ssl-domain-expiry-watchdog`

## 1. Khi nào kích hoạt
- Doanh nghiệp quản lý nhiều tên miền chính, tên miền phụ hoặc tên miền khách hàng và từng gặp sự cố website báo lỗi bảo mật đỏ vì SSL hết hạn.
- Cần theo dõi ngày hết hạn tên miền (.vn, .com, .io) vốn không thể tự gia hạn nếu thẻ thanh toán hết hạn hoặc đổi người phụ trách.
- Muốn phát hiện sớm nếu Certbot/Caddy gặp lỗi gia hạn ngầm trước khi chứng chỉ thật sự hết hạn.

## 2. Căn cứ pháp lý & Chuẩn nghiệp vụ
- Let's Encrypt Certificate Lifecycle (thời hạn 90 ngày, tự động gia hạn trước 30 ngày) và cảnh báo gia hạn thất bại.
- RDAP (Registration Data Access Protocol - RFC 7480) chuẩn tra cứu thông tin hết hạn tên miền thay thế WHOIS truyền thống.
- Nguyên tắc Proactive Incident Prevention: phát hiện lỗi gia hạn ít nhất 14 ngày trước thời điểm hết hạn.

## 3. Dữ liệu đầu vào cần thu thập
| Thông tin cần có | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Danh sách Tên miền & Endpoint HTTPS** | Tất cả domain/subdomain đang phục vụ khách hàng (web, API, webhook, mail, CDN). |
| **Ngưỡng cảnh báo đa cấp** | Mốc cảnh báo SSL (ví dụ 20 ngày, 7 ngày, 3 ngày) và mốc cảnh báo tên miền (60 ngày, 30 ngày, 7 ngày). |
| **Kênh nhận cảnh báo** | Telegram, Zalo, Slack hoặc Email của bộ phận IT và Kế toán (đối với gia hạn tên miền). |
| **Thông tin nhà đăng ký tên miền** | Nơi quản lý từng tên miền để kịp thời xử lý thanh toán khi có cảnh báo. |

## 4. Quy trình thực hiện từng bước
### Bước 1: Kiểm kê toàn bộ tên miền và chứng chỉ SSL đang vận hành
  - Lập danh sách tập trung (CSV/YAML) toàn bộ tên miền công ty đang sở hữu và các subdomain đang mở HTTPS.
  - Ghi rõ cơ chế cấp SSL từng nơi (Certbot, Caddy, Cloudflare Universal/Origin SSL, Load Balancer) và nhà đăng ký tên miền.

### Bước 2: Thiết lập giám sát hạn chứng chỉ SSL tự động
  - Bật tùy chọn Certificate Expiry Notification trên Uptime Kuma (hoặc dùng Prometheus Blackbox Exporter với metric probe_ssl_earliest_cert_expiry).
  - Đặt ngưỡng cảnh báo sớm ở mức 20 ngày (vì Let's Encrypt tự gia hạn ở mốc 30 ngày; nếu còn dưới 20 ngày chứng tỏ cron/timer gia hạn đã bị lỗi).

### Bước 3: Thiết lập Watchdog kiểm tra hạn tên miền (RDAP/WHOIS)
  - Triển khai script kiểm tra định kỳ hàng tuần (hoặc exporter) truy vấn RDAP/WHOIS cho từng tên miền gốc để lấy ngày Registry Expiry Date.
  - Gửi cảnh báo tự động trước 60, 30, 14 và 7 ngày tới cả nhóm Kỹ thuật và bộ phận Hành chính/Kế toán phụ trách thanh toán.

### Bước 4: Kiểm tra quy trình tự động gia hạn SSL tại nguồn
  - Xác nhận systemd timer certbot.timer đang active và chạy thử certbot renew --dry-run thành công.
  - Đảm bảo các quy tắc Cloudflare WAF hoặc Redirect không chặn đường dẫn /.well-known/acme-challenge/ nếu dùng HTTP-01 challenge.

### Bước 5: Kiểm thử cảnh báo và quy trình xử lý khi có báo động
  - Kiểm thử script Watchdog bằng cách đặt ngưỡng thử nghiệm cao hơn hạn thực tế để xác nhận tin nhắn cảnh báo gửi về đúng kênh.
  - Gắn kèm hướng dẫn xử lý nhanh (Runbook) ngay trong thông báo cảnh báo để người trực biết cần kiểm tra gì.

## 5. Công thức & Quy tắc kiểm soát
- Quy tắc Mốc 20 ngày cho Let's Encrypt: Chứng chỉ Let's Encrypt có hạn 90 ngày và tự gia hạn khi còn 30 ngày. Nếu hệ thống giám sát thấy còn < 20 ngày, chắc chắn cơ chế tự gia hạn đang hỏng.
- Luôn kiểm tra chứng chỉ thực tế qua kết nối TLS tới cổng 443 (kể cả chuỗi chứng chỉ trung gian - Intermediate CA), không chỉ xem file trên đĩa.
- Theo dõi tên miền phải gửi tới cả người giữ thẻ/kế toán, không chỉ gửi cho lập trình viên.

## 6. Lỗi thường gặp & Checklist nghiệm thu
### Lỗi thực tế cần tránh
- [!] Chỉ dựa vào email thông báo hết hạn của nhà đăng ký tên miền hoặc Let's Encrypt nhưng email đó đăng ký bằng hộp thư nhân viên cũ đã nghỉ việc.
- [!] Certbot gia hạn thành công file mới trên đĩa nhưng quên hook reload Nginx/HAProxy khiến web vẫn phục vụ chứng chỉ cũ đã hết hạn.
- [!] Quên theo dõi chứng chỉ của các subdomain ít dùng như webhook, mail, staging hoặc API đối tác.

### Checklist đầu ra bắt buộc
- [ ] Danh mục kiểm kê 100% tên miền và endpoint HTTPS của doanh nghiệp.
- [ ] Hệ thống giám sát hạn SSL (Uptime Kuma / Blackbox Exporter) đặt ngưỡng cảnh báo < 20 ngày.
- [ ] Watchdog kiểm tra hạn tên miền (RDAP/WHOIS) chạy định kỳ hàng tuần và cảnh báo đa mốc.
- [ ] Đã xác minh certbot.timer / Caddy auto-renew và hook reload dịch vụ web hoạt động.
