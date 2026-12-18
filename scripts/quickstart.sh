#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="444"
SKILL_SLUG="ops-ssl-domain-expiry-watchdog"
REPO_URL="https://github.com/vbc-official/ops-ssl-domain-expiry-watchdog.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Danh sách Tên miền & Endpoint HTTPS" "Tất cả domain/subdomain đang phục vụ khách hàng (web, API, webhook, mail, CDN)."
  printf '  - %s: %s\n' "Ngưỡng cảnh báo đa cấp" "Mốc cảnh báo SSL (ví dụ 20 ngày, 7 ngày, 3 ngày) và mốc cảnh báo tên miền (60 ngày, 30 ngày, 7 ngày)."
  printf '  - %s: %s\n' "Kênh nhận cảnh báo" "Telegram, Zalo, Slack hoặc Email của bộ phận IT và Kế toán (đối với gia hạn tên miền)."
  printf '  - %s: %s\n' "Thông tin nhà đăng ký tên miền" "Nơi quản lý từng tên miền để kịp thời xử lý thanh toán khi có cảnh báo."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Danh mục kiểm kê 100% tên miền và endpoint HTTPS của doanh nghiệp."
  printf '%s\n' "2. [ ] Hệ thống giám sát hạn SSL (Uptime Kuma / Blackbox Exporter) đặt ngưỡng cảnh báo < 20 ngày."
  printf '%s\n' "3. [ ] Watchdog kiểm tra hạn tên miền (RDAP/WHOIS) chạy định kỳ hàng tuần và cảnh báo đa mốc."
  printf '%s\n' "4. [ ] Đã xác minh certbot.timer / Caddy auto-renew và hook reload dịch vụ web hoạt động."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Kiểm kê toàn bộ tên miền và chứng chỉ SSL đang vận hành"
  printf '   - %s\n' "Lập danh sách tập trung (CSV/YAML) toàn bộ tên miền công ty đang sở hữu và các subdomain đang mở HTTPS."
  printf '   - %s\n' "Ghi rõ cơ chế cấp SSL từng nơi (Certbot, Caddy, Cloudflare Universal/Origin SSL, Load Balancer) và nhà đăng ký tên miền."
  printf '%s\n' "2. Thiết lập giám sát hạn chứng chỉ SSL tự động"
  printf '   - %s\n' "Bật tùy chọn Certificate Expiry Notification trên Uptime Kuma (hoặc dùng Prometheus Blackbox Exporter với metric probe_ssl_earliest_cert_expiry)."
  printf '   - %s\n' "Đặt ngưỡng cảnh báo sớm ở mức 20 ngày (vì Let's Encrypt tự gia hạn ở mốc 30 ngày; nếu còn dưới 20 ngày chứng tỏ cron/timer gia hạn đã bị lỗi)."
  printf '%s\n' "3. Thiết lập Watchdog kiểm tra hạn tên miền (RDAP/WHOIS)"
  printf '   - %s\n' "Triển khai script kiểm tra định kỳ hàng tuần (hoặc exporter) truy vấn RDAP/WHOIS cho từng tên miền gốc để lấy ngày Registry Expiry Date."
  printf '   - %s\n' "Gửi cảnh báo tự động trước 60, 30, 14 và 7 ngày tới cả nhóm Kỹ thuật và bộ phận Hành chính/Kế toán phụ trách thanh toán."
  printf '%s\n' "4. Kiểm tra quy trình tự động gia hạn SSL tại nguồn"
  printf '   - %s\n' "Xác nhận systemd timer certbot.timer đang active và chạy thử certbot renew --dry-run thành công."
  printf '   - %s\n' "Đảm bảo các quy tắc Cloudflare WAF hoặc Redirect không chặn đường dẫn /.well-known/acme-challenge/ nếu dùng HTTP-01 challenge."
  printf '%s\n' "5. Kiểm thử cảnh báo và quy trình xử lý khi có báo động"
  printf '   - %s\n' "Kiểm thử script Watchdog bằng cách đặt ngưỡng thử nghiệm cao hơn hạn thực tế để xác nhận tin nhắn cảnh báo gửi về đúng kênh."
  printf '   - %s\n' "Gắn kèm hướng dẫn xử lý nhanh (Runbook) ngay trong thông báo cảnh báo để người trực biết cần kiểm tra gì."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Quy tắc Mốc 20 ngày cho Let's Encrypt: Chứng chỉ Let's Encrypt có hạn 90 ngày và tự gia hạn khi còn 30 ngày. Nếu hệ thống giám sát thấy còn < 20 ngày, chắc chắn cơ chế tự gia hạn đang hỏng."
  printf '  * %s\n' "Luôn kiểm tra chứng chỉ thực tế qua kết nối TLS tới cổng 443 (kể cả chuỗi chứng chỉ trung gian - Intermediate CA), không chỉ xem file trên đĩa."
  printf '  * %s\n' "Theo dõi tên miền phải gửi tới cả người giữ thẻ/kế toán, không chỉ gửi cho lập trình viên."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
