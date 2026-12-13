# Project Progress — My-Shell

## Completed
- [x] Tách toàn bộ cấu hình `terminal/` (Oh My Posh theme, PowerShell 5.1/7 profiles, Windows Terminal template) sang repo `My-Shell`
- [x] Xây dựng `install.ps1` (Windows) với cơ chế cài font bền vững sau restart, safe JSON/profile merge, legacy marker migration, Zip-Slip guard & chạy tốt dưới `ExecutionPolicy Restricted`
- [x] Xây dựng `install.sh` (Linux/macOS) với distro auto-detect, Oh My Posh, FiraCode Nerd Font, safe `.bashrc`/`.zshrc`/`pwsh`/IDE merge và piped `curl | bash`
- [x] Thiết kế `README.md` thẩm mỹ cho cả Windows và Linux/macOS
- [x] Kiểm thử TDD toàn diện: Pester `tests/MyShell.Tests.ps1` + Git Bash `tests/test_linux.sh` + Secret/PII Hygiene Scan

## Backlog
- [ ] Thêm tùy chọn theme Oh My Posh bổ sung nếu người dùng cần chuyển đổi nhanh
