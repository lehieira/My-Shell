# Feature Spec: My-Shell — Cross-Platform Terminal & Shell Setup

## 1. Mục tiêu & Phạm vi
- **Mục tiêu nghiệp vụ**: Cung cấp bộ cài đặt 1 dòng cho môi trường Terminal hiện đại, đồng bộ trải nghiệm đẹp và nhất quán trên cả **Windows** lẫn **Linux / macOS** (Oh My Posh + `custom.omp.json`, FiraCode Nerd Font bền vững sau restart, Windows Terminal + PowerShell 7 + profile `/~` trên Windows, Bash/Zsh/Pwsh profiles trên Linux/macOS, và tích hợp font vào VS Code / Antigravity IDE).
- **In-Scope**:
  - `install.ps1` (Windows): Cài/nâng cấp Git, Windows Terminal (MSIX + winget fallback), PowerShell 7 (MSIX + winget fallback), Oh My Posh, FiraCode Nerd Font bền vững sau restart (binary TTF Name ID 4 parser + HKLM/HKCU + SID ACL `S-1-15-2-1`/`S-1-5-19` + Win32 broadcast), cấu hình `ExecutionPolicy RemoteSigned`, đồng bộ `custom.omp.json`, merge idempotent `$PROFILE` (PowerShell 7 + Windows PowerShell 5.1, tự thay thế block cũ `Better-Skill Oh My Posh` nếu có), merge an toàn Windows Terminal `settings.json` (profile `/~`, keybindings, backup `.bak`), merge an toàn IDE `settings.json`.
  - `install.sh` (Linux / macOS): Tự nhận diện package manager (`apt`, `dnf`, `pacman`, `apk`, `brew`), cài Oh My Posh, FiraCode Nerd Font (`fc-cache`), `custom.omp.json`, merge idempotent `~/.bashrc`, `~/.zshrc`, `~/.config/powershell/Microsoft.PowerShell_profile.ps1` (khi có `pwsh`), và merge an toàn IDE `settings.json`.
  - Hỗ trợ cờ tùy chọn: `-SkipPackageInstall` / `--skip-package-install`, `-SkipFont` / `--skip-font`, `-SkipIdeSettings` / `--skip-ide-settings`, `-DryRun` / `--dry-run`, `-TargetHome` / `--target-home`.
- **Out-of-Scope**:
  - Cài Antigravity Skills/Rules/Plugins (thuộc `lehieira/My-Skill-Antigravity`).
  - Cài WinGet/Store cho Windows 11 LTSC hay `ms` CLI (thuộc `lehieira/WG-LTSC`).

## 2. Actors & User Flows
- **Actor**: Lập trình viên Windows / Linux / macOS muốn cấu hình nhanh shell đẹp, đồng bộ font biểu tượng (Nerd Font) không bị mất sau khi khởi động lại máy và không ghi đè cấu hình cá nhân sẵn có.
- **Luồng chính (Happy Path)**:
  1. Windows: `irm https://raw.githubusercontent.com/lehieira/My-Shell/main/install.ps1 | iex`
  2. Linux/macOS: `curl -fsSL https://raw.githubusercontent.com/lehieira/My-Shell/main/install.sh | bash`
  3. Toàn bộ file cấu hình cũ (`$PROFILE`, `.bashrc`, `.zshrc`, Windows Terminal `settings.json`, VS Code `settings.json`) được backup `.bak.<timestamp>` trước khi merge an toàn; chạy lại nhiều lần không tạo block trùng lặp.

## 3. Ràng Buộc Kỹ Thuật & Bảo Mật
- **ExecutionPolicy Restricted Safe**: `install.ps1` chạy hoàn chỉnh qua `irm | iex` dùng `Expand-ZipArchiveNative` (chống Zip-Slip 2 pass).
- **Idempotency & Legacy Migration**: Nhận diện và nâng cấp gọn cả marker mới (`My-Shell Oh My Posh`) lẫn marker cũ (`Better-Skill Oh My Posh`) để không nhân đôi prompt init.
- **Zero PII / Hardcoded Paths**: Không hardcode đường dẫn chứa username cá nhân trong template hoặc JSON merge.

## 4. Tiêu Chí Nghiệm Thu (Acceptance Criteria)
- **AC-01**: Given repo `My-Shell`, When kiểm tra cấu trúc và URL, Then đủ `terminal/` templates, `install.ps1` & `install.sh` trỏ đúng `lehieira/My-Shell` và không chứa logic cài Antigravity skills.
- **AC-02**: Given Windows sandbox có sẵn profile Ubuntu, custom keybinding, `$PROFILE` cũ (kể cả legacy `Better-Skill` block) và VS Code `settings.json`, When chạy `install.ps1` 2 lần liên tiếp, Then bảo toàn cấu hình cũ, tạo `.bak.*`, chỉ còn đúng 1 block `My-Shell Oh My Posh`, merge đúng profile `/~` và `FiraCode Nerd Font`.
- **AC-03**: Given binary TrueType TTF thật và tổng hợp + Registry test key, When chạy `Get-TrueTypeFontFullName`, `Test-FiraCodeFontRegistered` và `Register-FontFiles`, Then đọc đúng Name ID 4, dọn key hỏng cũ, đăng ký chuẩn cả HKCU (full path) và HKLM (filename) và idempotent.
- **AC-04**: Given `-ExecutionPolicy Restricted` chạy `install.ps1` in-memory + `Expand-ZipArchiveNative`, Then hoàn tất `exit 0` và chặn được Zip-Slip `../escape.txt`.
- **AC-05**: Given Linux sandbox có sẵn `.bashrc` (chứa alias + legacy `Better-Skill` block) và VS Code `settings.json`, When chạy `install.sh` 2 lần liên tiếp (và test cờ `--skip-ide-settings`, piped `curl | bash`), Then bảo toàn alias, chỉ có 1 block `My-Shell Oh My Posh`, tạo backup `.bak.*` và merge font IDE chính xác.
- **AC-06**: Given bộ quét Secret & PII Hygiene, When kiểm tra toàn bộ repo, Then 0 file cấm và 0 chuỗi PII/secret.
