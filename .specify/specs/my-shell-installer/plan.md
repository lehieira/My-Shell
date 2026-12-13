# Architectural Plan: My-Shell (Cross-Platform Terminal & Shell Installer)

## 1. Cấu trúc Repository
```text
My-Shell/
├── terminal/
│   ├── oh-my-posh/custom.omp.json
│   ├── powershell/Microsoft.PowerShell_profile.ps1
│   ├── windows-powershell/Microsoft.PowerShell_profile.ps1
│   └── windows-terminal/settings.template.json
├── tests/
│   ├── MyShell.Tests.ps1
│   └── test_linux.sh
├── .antigravity/
│   ├── activeContext.md
│   └── progress.md
├── .specify/specs/my-shell-installer/
├── install.ps1          # Universal Windows installer (Win Terminal, Pwsh 7, OMP, FiraCode Font, IDE)
├── install.sh           # Universal Linux & macOS installer (OMP, FiraCode Font, Bash/Zsh/Pwsh, IDE)
├── README.md            # Aesthetic documentation
├── .gitignore
└── .gitattributes
```

## 2. Thiết kế Chi Tiết
- **`install.ps1`**:
  - Tham số: `-TargetHome`, `-AppDataDir`, `-LocalAppDataDir`, `-WtSettingsPath`, `-RepoZipUrl` (`lehieira/My-Shell`), `-SkipPackageInstall`, `-SkipFont`, `-SkipIdeSettings`, `-SkipCommandProbe`, `-DryRun`, `-LoadFunctionsOnly`.
  - Hỗ trợ `MY_SHELL_SOURCE_DIR` cho local/piped testing.
  - `Merge-ProfileFile`: tự động thay thế cả marker `# >>> My-Shell Oh My Posh >>>` lẫn marker cũ `# >>> Better-Skill Oh My Posh >>>` để nâng cấp sạch sẽ, idempotent 100%.
  - Giữ toàn bộ bộ cài FiraCode Nerd Font bền vững sau restart (TTF Name ID 4 parser, HKLM/HKCU, SID ACLs `S-1-15-2-1`/`S-1-15-2-2`/`S-1-5-19`, Win32 `AddFontResourceW` + `BroadcastFontChange`).
- **`install.sh`**:
  - Tham số: `--target-home`, `--skip-package-install`, `--skip-font`, `--skip-ide-settings`, `--dry-run`, `-h|--help`.
  - Hỗ trợ `MY_SHELL_SOURCE_DIR` cho local/piped testing.
  - `merge_marked_block`: tự động loại bỏ cả marker mới `My-Shell Oh My Posh` lẫn legacy `Better-Skill Oh My Posh` trước khi chèn block chuẩn duy nhất.
  - Tự phát hiện VS Code & Antigravity settings paths theo OS (`macOS` vs `Linux`) mà không cần phụ thuộc script ngoài.

## 3. Chiến Lược Kiểm Thử (TDD)
- Viết `tests/MyShell.Tests.ps1` (Pester) và `tests/test_linux.sh` (Bash) bám sát AC-01..AC-06 trước khi tạo `install.ps1` & `install.sh`.
- Chạy xác nhận RED -> triển khai -> xác nhận GREEN 100%.
