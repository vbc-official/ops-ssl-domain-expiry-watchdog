import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
  "id": "444",
  "slug": "ops-ssl-domain-expiry-watchdog",
  "title": "Thiết lập giám sát tự động ngày hết hạn chứng chỉ SSL và tên miền",
  "description": "Xây dựng cơ chế theo dõi tự động thời hạn chứng chỉ SSL/TLS của mọi tên miền/API và ngày hết hạn đăng ký tên miền (WHOIS/RDAP), gửi cảnh báo sớm trước 30, 14, 7 và 3 ngày về Zalo/Telegram/Email để không bao giờ sập web vì quên gia hạn.",
  "category": "Hạ tầng Cloud, VPS, DevOps & SecOps",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Danh sách Tên miền & Endpoint HTTPS",
      "detail": "Tất cả domain/subdomain đang phục vụ khách hàng (web, API, webhook, mail, CDN)."
    },
    {
      "field": "Ngưỡng cảnh báo đa cấp",
      "detail": "Mốc cảnh báo SSL (ví dụ 20 ngày, 7 ngày, 3 ngày) và mốc cảnh báo tên miền (60 ngày, 30 ngày, 7 ngày)."
    },
    {
      "field": "Kênh nhận cảnh báo",
      "detail": "Telegram, Zalo, Slack hoặc Email của bộ phận IT và Kế toán (đối với gia hạn tên miền)."
    },
    {
      "field": "Thông tin nhà đăng ký tên miền",
      "detail": "Nơi quản lý từng tên miền để kịp thời xử lý thanh toán khi có cảnh báo."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Kiểm kê toàn bộ tên miền và chứng chỉ SSL đang vận hành",
      "actions": [
        "Lập danh sách tập trung (CSV/YAML) toàn bộ tên miền công ty đang sở hữu và các subdomain đang mở HTTPS.",
        "Ghi rõ cơ chế cấp SSL từng nơi (Certbot, Caddy, Cloudflare Universal/Origin SSL, Load Balancer) và nhà đăng ký tên miền."
      ]
    },
    {
      "stepTitle": "Thiết lập giám sát hạn chứng chỉ SSL tự động",
      "actions": [
        "Bật tùy chọn Certificate Expiry Notification trên Uptime Kuma (hoặc dùng Prometheus Blackbox Exporter với metric probe_ssl_earliest_cert_expiry).",
        "Đặt ngưỡng cảnh báo sớm ở mức 20 ngày (vì Let's Encrypt tự gia hạn ở mốc 30 ngày; nếu còn dưới 20 ngày chứng tỏ cron/timer gia hạn đã bị lỗi)."
      ]
    },
    {
      "stepTitle": "Thiết lập Watchdog kiểm tra hạn tên miền (RDAP/WHOIS)",
      "actions": [
        "Triển khai script kiểm tra định kỳ hàng tuần (hoặc exporter) truy vấn RDAP/WHOIS cho từng tên miền gốc để lấy ngày Registry Expiry Date.",
        "Gửi cảnh báo tự động trước 60, 30, 14 và 7 ngày tới cả nhóm Kỹ thuật và bộ phận Hành chính/Kế toán phụ trách thanh toán."
      ]
    },
    {
      "stepTitle": "Kiểm tra quy trình tự động gia hạn SSL tại nguồn",
      "actions": [
        "Xác nhận systemd timer certbot.timer đang active và chạy thử certbot renew --dry-run thành công.",
        "Đảm bảo các quy tắc Cloudflare WAF hoặc Redirect không chặn đường dẫn /.well-known/acme-challenge/ nếu dùng HTTP-01 challenge."
      ]
    },
    {
      "stepTitle": "Kiểm thử cảnh báo và quy trình xử lý khi có báo động",
      "actions": [
        "Kiểm thử script Watchdog bằng cách đặt ngưỡng thử nghiệm cao hơn hạn thực tế để xác nhận tin nhắn cảnh báo gửi về đúng kênh.",
        "Gắn kèm hướng dẫn xử lý nhanh (Runbook) ngay trong thông báo cảnh báo để người trực biết cần kiểm tra gì."
      ]
    }
  ],
  "rules": [
    "Quy tắc Mốc 20 ngày cho Let's Encrypt: Chứng chỉ Let's Encrypt có hạn 90 ngày và tự gia hạn khi còn 30 ngày. Nếu hệ thống giám sát thấy còn < 20 ngày, chắc chắn cơ chế tự gia hạn đang hỏng.",
    "Luôn kiểm tra chứng chỉ thực tế qua kết nối TLS tới cổng 443 (kể cả chuỗi chứng chỉ trung gian - Intermediate CA), không chỉ xem file trên đĩa.",
    "Theo dõi tên miền phải gửi tới cả người giữ thẻ/kế toán, không chỉ gửi cho lập trình viên."
  ],
  "pitfalls": [
    "Chỉ dựa vào email thông báo hết hạn của nhà đăng ký tên miền hoặc Let's Encrypt nhưng email đó đăng ký bằng hộp thư nhân viên cũ đã nghỉ việc.",
    "Certbot gia hạn thành công file mới trên đĩa nhưng quên hook reload Nginx/HAProxy khiến web vẫn phục vụ chứng chỉ cũ đã hết hạn.",
    "Quên theo dõi chứng chỉ của các subdomain ít dùng như webhook, mail, staging hoặc API đối tác."
  ],
  "checklist": [
    "Danh mục kiểm kê 100% tên miền và endpoint HTTPS của doanh nghiệp.",
    "Hệ thống giám sát hạn SSL (Uptime Kuma / Blackbox Exporter) đặt ngưỡng cảnh báo < 20 ngày.",
    "Watchdog kiểm tra hạn tên miền (RDAP/WHOIS) chạy định kỳ hàng tuần và cảnh báo đa mốc.",
    "Đã xác minh certbot.timer / Caddy auto-renew và hook reload dịch vụ web hoạt động."
  ]
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
