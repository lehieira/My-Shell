# Tasks: My-Shell (Cross-Platform Terminal & Shell Installer)

- [x] **T-01** `[AC-01]` Chuẩn hóa cấu trúc `terminal/` (cập nhật marker `My-Shell Oh My Posh`) và tạo `.gitignore`.
- [x] **T-02** `[AC-01..AC-06]` Viết bộ TDD test `tests/MyShell.Tests.ps1` và `tests/test_linux.sh` (xác nhận RED).
- [x] **T-03** `[AC-01..AC-04]` Triển khai `install.ps1` (Windows: Git, Windows Terminal, PowerShell 7, Oh My Posh, persistent FiraCode Nerd Font, safe `$PROFILE`/WT/IDE merge, legacy marker migration, Zip-Slip & Restricted policy safe).
- [x] **T-04** `[AC-01, AC-05]` Triển khai `install.sh` (Linux/macOS: distro packages, Oh My Posh, FiraCode Nerd Font, safe `.bashrc`/`.zshrc`/`pwsh`/IDE merge, legacy marker migration, piped stdin safe).
- [x] **T-05** `[AC-01]` Viết `README.md` thẩm mỹ và khởi tạo `.antigravity/{activeContext.md,progress.md}`.
- [x] **T-06** `[AC-01..AC-06]` Chạy toàn bộ test suite (Pester + Git Bash `test_linux.sh`) đạt 100% PASS.
