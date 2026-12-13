# Active Context — My-Shell (Cross-Platform Terminal & Shell Setup)

## Current Focus
- Khởi tạo độc lập repository `lehieira/My-Shell` tách riêng phần cài đặt Terminal/Shell đa nền tảng (Windows + Linux/macOS) từ dự án gốc.
- Hỗ trợ cài đặt 1 dòng cho Windows (`install.ps1`: Git, Windows Terminal, PowerShell 7, Oh My Posh, persistent FiraCode Nerd Font với TTF Name ID 4 parser + SID ACL + Win32 broadcast, safe `$PROFILE`/WT/IDE merge) và Linux/macOS (`install.sh`: distro packages, Oh My Posh, FiraCode Nerd Font, safe `.bashrc`/`.zshrc`/`pwsh`/IDE merge).
- Tự động nâng cấp mượt marker cũ `# >>> Better-Skill Oh My Posh >>>` sang `# >>> My-Shell Oh My Posh >>>` để tránh trùng lặp.

## Hot Files
- `install.ps1`, `install.sh`
- `terminal/oh-my-posh/custom.omp.json`, `terminal/windows-terminal/settings.template.json`
- `terminal/powershell/Microsoft.PowerShell_profile.ps1`, `terminal/windows-powershell/Microsoft.PowerShell_profile.ps1`
- `tests/MyShell.Tests.ps1`, `tests/test_linux.sh`
- `README.md`

## Next Steps
- Giữ ổn định khả năng tương thích giữa Windows PowerShell 5.1 (`Restricted`), PowerShell 7 và Bash/Zsh trên Linux/macOS.
