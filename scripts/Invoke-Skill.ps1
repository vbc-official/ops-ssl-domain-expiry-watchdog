<#
.SYNOPSIS
PowerShell runner for standalone skill repository ops-ssl-domain-expiry-watchdog.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/ops-ssl-domain-expiry-watchdog'
)

$ErrorActionPreference = 'Stop'
$SkillId = '444'
$SkillSlug = 'ops-ssl-domain-expiry-watchdog'
$RepoUrl = 'https://github.com/vbc-official/ops-ssl-domain-expiry-watchdog.git'

$RequiredInputs = @(
    @{ Field = 'Danh sách Tên miền & Endpoint HTTPS'; Detail = 'Tất cả domain/subdomain đang phục vụ khách hàng (web, API, webhook, mail, CDN).' },
    @{ Field = 'Ngưỡng cảnh báo đa cấp'; Detail = 'Mốc cảnh báo SSL (ví dụ 20 ngày, 7 ngày, 3 ngày) và mốc cảnh báo tên miền (60 ngày, 30 ngày, 7 ngày).' },
    @{ Field = 'Kênh nhận cảnh báo'; Detail = 'Telegram, Zalo, Slack hoặc Email của bộ phận IT và Kế toán (đối với gia hạn tên miền).' },
    @{ Field = 'Thông tin nhà đăng ký tên miền'; Detail = 'Nơi quản lý từng tên miền để kịp thời xử lý thanh toán khi có cảnh báo.' }
)
$Checklist = @(
    'Danh mục kiểm kê 100% tên miền và endpoint HTTPS của doanh nghiệp.',
    'Hệ thống giám sát hạn SSL (Uptime Kuma / Blackbox Exporter) đặt ngưỡng cảnh báo < 20 ngày.',
    'Watchdog kiểm tra hạn tên miền (RDAP/WHOIS) chạy định kỳ hàng tuần và cảnh báo đa mốc.',
    'Đã xác minh certbot.timer / Caddy auto-renew và hook reload dịch vụ web hoạt động.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Thiết lập giám sát tự động ngày hết hạn chứng chỉ SSL và tên miền'
            Category = 'Hạ tầng Cloud, VPS, DevOps & SecOps'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
