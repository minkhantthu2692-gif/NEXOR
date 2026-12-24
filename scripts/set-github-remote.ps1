param(
  [Parameter(Mandatory = $true)]
  [string]$RepositoryUrl
)
$existing = git remote get-url origin 2>$null
if ($LASTEXITCODE -eq 0 -and $existing) {
  git remote set-url origin $RepositoryUrl
} else {
  git remote add origin $RepositoryUrl
}
if ($LASTEXITCODE -ne 0) { throw "Failed to configure origin remote." }
git remote -v
