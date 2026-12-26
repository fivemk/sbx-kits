$ErrorActionPreference = "Stop"

$files = @(
  ".sbxenv.yaml",
  "sbx-setup.sh",
  "sbx-context.sh"
)

foreach ($file in $files) {
  $url = "https://raw.githubusercontent.com/fivemk/sbx-kits/main/$file"
  $destination = Join-Path $HOME $file

  Invoke-WebRequest -Uri $url -OutFile $destination
}

echo "Done. Downloaded '.sbxenv.yaml', 'sbx-setup.sh', 'sbx-context.sh in' your home directory."
