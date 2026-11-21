param(
    [Parameter(Mandatory)][string]$Script,
    [string]$Output = 'C:/AITools/meshes',
    [ValidateRange(0, 5)][int]$Variant = 0
)
$ErrorActionPreference = 'Stop'
$blender = Get-Command blender -ErrorAction SilentlyContinue
if ($blender) { $exe = $blender.Source }
else {
    $exe = Get-ChildItem 'C:/Program Files/Blender Foundation' -Filter blender.exe -Recurse |
        Select-Object -First 1 -ExpandProperty FullName
}
if (-not $exe) { throw 'Blender executable was not found.' }
$scriptPath = (Resolve-Path -LiteralPath $Script).Path
& $exe --background --factory-startup --python-exit-code 1 --python $scriptPath -- $Output $Variant
exit $LASTEXITCODE
