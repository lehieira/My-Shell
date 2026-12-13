# >>> My-Shell Oh My Posh >>>
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
} catch {
}

$ompConfig = [System.IO.Path]::Combine($HOME, '.config', 'oh-my-posh', 'custom.omp.json')
if ((Get-Command oh-my-posh -ErrorAction SilentlyContinue) -and (Test-Path $ompConfig)) {
    oh-my-posh init powershell --config $ompConfig | Invoke-Expression
}
# <<< My-Shell Oh My Posh <<<
