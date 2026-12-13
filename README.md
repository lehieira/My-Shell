<div align="center">

# ⚡ My-Shell

**Cấu hình Terminal hiện đại trong 1 dòng lệnh cho Windows, Linux & macOS**

[![Windows](https://img.shields.io/badge/Windows-Terminal%20%2B%20Pwsh%207-0078D4?style=for-the-badge&logo=windows-terminal&logoColor=white)](#-windows-powershell)
[![Linux](https://img.shields.io/badge/Linux-Bash%20%7C%20Zsh%20%7C%20Pwsh-FCC624?style=for-the-badge&logo=linux&logoColor=black)](#-linux--macos-bash)
[![Oh My Posh](https://img.shields.io/badge/Prompt-Oh%20My%20Posh%20v4-8B5CF6?style=for-the-badge)](#-giao-diện-prompt-customompjson)
[![Nerd Font](https://img.shields.io/badge/Font-FiraCode%20Nerd%20Font-10B981?style=for-the-badge)](#-cơ-chế-cài-font-bền-vững-sau-restart)
[![Safe Merge](https://img.shields.io/badge/Config-Idempotent%20%2B%20Auto--Backup-06B6D4?style=for-the-badge)](#-an-toàn--bảo-toàn-cấu-hình-cũ)

*Oh My Posh · FiraCode Nerd Font bền vững sau restart · Windows Terminal `/~` · PowerShell 7 · Bash / Zsh · VS Code & Antigravity IDE*

[Cài đặt nhanh](#-cài-đặt-nhanh-1-dòng) · [Tính năng theo HĐH](#-tính-năng-theo-hệ-điều-hành) · [Tùy chọn CLI](#-tùy-chọn-nâng-cao-cli-flags) · [Kiểm thử](#-kiểm-định--phát-triển)

</div>

---

## 🎨 Giao Diện Prompt (`custom.omp.json`)

Prompt tối giản hai dòng siêu gọn, tương phản cao và hiển thị trực quan thư mục hiện tại + nhánh Git bằng icon Nerd Font:

```text
﫷 My-Shell ⚡ main ◉
>
```

---

## 🚀 Cài Đặt Nhanh (1 Dòng)

### Windows (PowerShell 5.1 / PowerShell 7+)

```powershell
irm https://raw.githubusercontent.com/lehieira/My-Shell/main/install.ps1 | iex
```

> Hoạt động mượt ngay cả trên máy Windows mới bật mặc định **`ExecutionPolicy = Restricted`** (không cần sửa policy thủ công trước khi chạy).

### Linux & macOS (Bash)

```bash
curl -fsSL https://raw.githubusercontent.com/lehieira/My-Shell/main/install.sh | bash
```

> Hỗ trợ tự động các trình quản lý gói: `apt` (Ubuntu/Debian), `dnf` (Fedora/RHEL), `pacman` (Arch), `apk` (Alpine) và `brew` (macOS).

---

## 🧩 Tính Năng Theo Hệ Điều Hành

| Thành phần | Windows (`install.ps1`) | Linux & macOS (`install.sh`) |
| :--- | :---: | :---: |
| **Oh My Posh + Theme `custom.omp.json`** | Tự cài qua `winget` / official fallback | Tự cài vào `~/.local/bin` / `/usr/local/bin` |
| **FiraCode Nerd Font** | Đọc binary TTF Name ID 4 + Registry HKLM/HKCU + SID ACL + Win32 Broadcast | Tải giải nén vào `~/.local/share/fonts` (hoặc `~/Library/Fonts`) + `fc-cache` |
| **Windows Terminal (1.25+)** | Cài MSIX chính chủ (+ `winget` fallback), gộp profile `/~` & keybindings | — |
| **PowerShell 7 (7.7+)** | Cài MSIX chính chủ (+ `winget` fallback) + đặt `ExecutionPolicy RemoteSigned` | Tự động gộp `$PROFILE` nếu máy đã cài `pwsh` |
| **Shell Profiles** | Gộp an toàn cả PowerShell 7 & Windows PowerShell 5.1 | Gộp an toàn `~/.bashrc` & `~/.zshrc` (nếu có Zsh) |
| **IDE Terminal Font** | Gộp `terminal.integrated.fontFamily` vào VS Code & Antigravity IDE | Gộp `terminal.integrated.fontFamily` vào VS Code & Antigravity IDE |

---

## 🛡️ An Toàn & Bảo Toàn Cấu Hình Cũ

- **Tự động sao lưu trước khi chỉnh sửa**: Mọi file sẵn có (`$PROFILE`, `.bashrc`, `.zshrc`, Windows Terminal `settings.json`, VS Code `settings.json`) đều được sao lưu thành `*.bak.<YYYYMMDD-HHMMSS>` nếu có thay đổi.
- **Không phá vỡ cấu hình cá nhân**: Giữ nguyên các profile WSL/Ubuntu, custom keybindings, alias và setting cũ của bạn.
- **Idempotent 100%**: Chạy lại nhiều lần không bao giờ bị trùng lặp khối cấu hình Oh My Posh (tự động nâng cấp sạch nếu máy từng cài block cũ từ `Better-Skill`).
- **Chống Zip-Slip**: Mọi file nén giải nén đều được kiểm tra path traversal 2 lượt trước khi ghi ra ổ đĩa.

### Cơ Chế Cài Font Bền Vững Sau Restart (Windows)

Nhiều bộ cài font tự động trên Windows thường bị **mất Nerd Font trong Windows Terminal sau khi khởi động lại máy** do sai tên Registry hoặc thiếu quyền AppContainer. `My-Shell` xử lý triệt để bằng 4 lớp:
1. Đọc trực tiếp bảng `name` (Name ID 4 — Full Font Name) từ file nhị phân `.ttf`.
2. Đăng ký đúng tên `FiraCode Nerd Font ... (TrueType)` vào `HKLM` (Admin) hoặc `HKCU` (Per-User) và tự dọn key hỏng cũ.
3. Cấp quyền đọc theo SID chuẩn độc lập ngôn ngữ cho `ALL APPLICATION PACKAGES` (`S-1-15-2-1`) và `LOCAL SERVICE / FontCache` (`S-1-5-19`).
4. Nạp nóng bằng `AddFontResourceW` và phát tín hiệu `WM_FONTCHANGE`.

---

## ⚙️ Tùy Chọn Nâng Cao (CLI Flags)

| Tác vụ | Windows (`install.ps1`) | Linux / macOS (`install.sh`) |
| :--- | :--- | :--- |
| **Chỉ đồng bộ theme & config, không tải gói** | `.\install.ps1 -SkipPackageInstall` | `./install.sh --skip-package-install` |
| **Bỏ qua cài đặt FiraCode Nerd Font** | `.\install.ps1 -SkipFont` | `./install.sh --skip-font` |
| **Không sửa `settings.json` của VS Code/IDE** | `.\install.ps1 -SkipIdeSettings` | `./install.sh --skip-ide-settings` |
| **Xem trước kế hoạch không ghi file** | `.\install.ps1 -DryRun` | `./install.sh --dry-run` |
| **Chỉ định thư mục Home tùy chỉnh** | `.\install.ps1 -TargetHome "C:\Sandbox"` | `./install.sh --target-home /tmp/sandbox` |

---

## 📂 Cấu Trúc Repository

```text
My-Shell/
├── install.ps1                                           # Bộ cài Windows (Terminal, Pwsh 7, OMP, Font, IDE)
├── install.sh                                            # Bộ cài Linux & macOS (OMP, Font, Bash/Zsh/Pwsh, IDE)
├── terminal/
│   ├── oh-my-posh/custom.omp.json                        # Theme Oh My Posh v4
│   ├── powershell/Microsoft.PowerShell_profile.ps1       # Mẫu profile PowerShell 7
│   ├── windows-powershell/Microsoft.PowerShell_profile.ps1
│   └── windows-terminal/settings.template.json           # Mẫu profile '/~' & keybindings
└── tests/
    ├── MyShell.Tests.ps1                                 # Pester test suite (Windows)
    └── test_linux.sh                                     # Bash test suite (Linux / macOS / Git Bash)
```

---

## 🧪 Kiểm Định & Phát Triển

```powershell
# Chạy toàn bộ Pester Test Suite trên Windows (TTF parser, Registry self-heal, Safe Merge, Restricted Policy, Zip-Slip & PII Scan)
Invoke-Pester -Script ".\tests\MyShell.Tests.ps1"
```

```bash
# Chạy toàn bộ Bash Test Suite (Linux / macOS / Git Bash)
bash ./tests/test_linux.sh
```

---

## 🔗 Hệ Sinh Thái Liên Quan

| Repository | Mục đích |
| :--- | :--- |
| **[`lehieira/My-Shell`](https://github.com/lehieira/My-Shell)** | Cấu hình Terminal hiện đại cho Windows & Linux/macOS |
| **[`lehieira/My-Skill-Antigravity`](https://github.com/lehieira/My-Skill-Antigravity)** | Bộ cài thuần hệ sinh thái Antigravity (27 Global Skills + 7 Plugins + 10 Rules) |
| **[`lehieira/WG-LTSC`](https://github.com/lehieira/WG-LTSC)** | Bộ CLI PowerShell thuần cài WinGet + Microsoft Store (2-Tier) cho Windows 11 LTSC 2024 |
| **[`lehieira/ms-install`](https://github.com/lehieira/ms-install)** | Trình quản lý gói kiểu Linux cho `winget` & Microsoft Store (`sudo ms install`) |
