#requires -Version 7.7
param(
    [ValidateSet('build','check','import','replay','readback','view','proof','verify','bake','picking','story','stream','encounter','cache','water','walk','materials','actions','poses','overlay','overlay-readback','index','bounds','face','display','display-readback')]
    [string]$Mode='view',
    [string]$Art=(Join-Path $HOME 'Downloads/少女前线 AK-74M'),
    [string]$Language=[Globalization.CultureInfo]::CurrentUICulture.Name,
    [ValidateRange(1,3)][int]$Quality,
    [ValidateRange(1,86400)][int]$Seconds=600
)
$ErrorActionPreference='Stop'
$engine=Join-Path $PSScriptRoot '../BlackEngine'
. (Join-Path $engine 'scripts/guard.ps1')
$wang=Get-Wang
if (!$Language) { $Language='en' }
$needsArt=$Mode -notin 'build','replay','readback','water','overlay-readback','display-readback'
if ($needsArt) { $source=(Resolve-Path -LiteralPath $Art).Path }
Push-Location $PSScriptRoot
try {
    # Wang content reads stay relative to the project sandbox. Stage only
    # FBX and PNG data, and reuse files whose content hash still matches.
    $folders=if ($needsArt) { 'FBX','skirt' }
    foreach ($folder in $folders) {
        $base=Join-Path $source $folder
        $files=Get-ChildItem -LiteralPath $base -Recurse -File |
            Where-Object { $_.Extension -in '.fbx','.png' }
        foreach ($file in $files) {
            $relative=[IO.Path]::GetRelativePath($source,$file.FullName)
            $target=Join-Path 'build/art' $relative
            if (!(Test-Path -LiteralPath $target) -or
                (Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash) {
                [void][IO.Directory]::CreateDirectory((Split-Path -Parent (Join-Path $PSScriptRoot $target)))
                Copy-Item -LiteralPath $file.FullName -Destination $target
            }
        }
        foreach ($prior in Get-ChildItem -LiteralPath "build/art/$folder" -Recurse -File) {
            $relative=[IO.Path]::GetRelativePath((Join-Path $PSScriptRoot 'build/art'),$prior.FullName)
            if ($prior.Extension -in '.fbx','.png' -and !(Test-Path -LiteralPath (Join-Path $source $relative))) {
                throw "Stage contains a file missing from the selected source: $relative"
            }
        }
    }
    $entry='src/main.wang'
    if ($Mode -eq 'check') {
        foreach ($test in 'Camera','Cloth','Studio','Trace','Picking','Dialogue','Surface','Walk','Actions','Direction','Hud','Stack','Lighting') {
            $a=@('test',"tests/$test.test.wang",'--strict')
            Invoke-BeProcess $wang $a 90 -SlotWaitSeconds 25
            Invoke-BeProcess $wang ($a+'--native') 90 -SlotWaitSeconds 25
        }
        $entry='tests/ModelProbe.wang'
    }
    if ($Mode -eq 'import') { $entry='tests/ImportBench.wang' }
    if ($Mode -in 'readback','overlay-readback','display-readback') { $entry='tests/Readback.wang' }
    if ($Mode -eq 'replay') { $entry='tests/ClothReplay.wang' }
    if ($Mode -eq 'picking') { $entry='tests/PickingProbe.wang' }
    if ($Mode -eq 'stream') { $entry='tests/StreamModel.wang' }
    if ($Mode -eq 'encounter') { $entry='tests/EncounterProbe.wang' }
    if ($Mode -eq 'cache') { $entry='tests/CacheProbe.wang' }
    if ($Mode -eq 'walk') { $entry='tests/WalkProbe.wang' }
    if ($Mode -eq 'water') { $entry='tests/WaterReplay.wang' }
    if ($Mode -eq 'poses') { $entry='tests/ActionProbe.wang' }
    if ($Mode -eq 'materials') { $entry='tests/MaterialProbe.wang' }
    if ($Mode -eq 'bounds') { $entry='tests/VisibilityProbe.wang' }
    if ($Mode -eq 'face') { $entry='tests/FaceProbe.wang' }
    if ($Mode -eq 'index') { $entry='tests/IndexProbe.wang' }
    $options=@{
        Wang=$wang
        Entry=$entry
        Root=(Resolve-Path ..).Path
        OutDir="build/$( [IO.Path]::GetFileNameWithoutExtension($entry) )"
        CacheRoot=(Join-Path $PSScriptRoot 'build/.be-build-cache')
        ExtraArgs=@('--backend','native','--no-plugins')
        LockedGui=$true
        RequireOwnership=$true
        TimeoutSeconds=240
        SlotWaitSeconds=25
    }
    if ($Mode -in 'bake','view','story','proof','verify','actions','overlay','index','display') {
        $bake=$options.Clone()
        $bake.Entry='tests/TraceBake.wang'
        $bake.OutDir='build/trace-bake'
        $tool=Invoke-BeBuildBin @bake
        $key=(Get-FileHash 'build/art/FBX/ofFISHul.fbx').Hash+(Get-FileHash $tool.Exe.FullName).Hash
        $cache='build/visibility.bin'
        $stamp='build/visibility.sha256'
        if (!(Test-Path $cache) -or !(Test-Path $stamp) -or
            (Get-Content -Raw $stamp).Trim() -cne ($key+(Get-FileHash $cache).Hash)) {
            Invoke-BeProcess $tool.Exe.FullName @() 240 -SlotWaitSeconds 25
            Set-Content $stamp ($key+(Get-FileHash $cache).Hash)
        } else { 'trace cache verified' }
        if ($Mode -eq 'bake') { return }
    }
    $bin=Invoke-BeBuildBin @options
    "native=$entry cached=$($bin.Cached) build_ms=$($bin.ElapsedMs)"
    if ($Mode -eq 'build') { return }
    if ($Mode -in 'replay','water') {
        $vm=@(Invoke-BeProcess $wang @('run',$entry) 120 -SlotWaitSeconds 25)
        $native=@(Invoke-BeProcess $bin.Exe.FullName @() 60 -SlotWaitSeconds 25)
        $hashes=@($native -split "\r?\n" | Where-Object { $_ -like 'tick=*' })
        $expected=@($vm -split "\r?\n" | Where-Object { $_ -like 'tick=*' })
        $count=if ($Mode -eq 'water') { 7 } else { 5 }
        if ($hashes.Count -ne $count -or ($hashes -join '|') -cne ($expected -join '|')) { throw 'Replay mismatch' }
        $native
    } elseif ($Mode -eq 'display-readback') {
        Invoke-BeProcess $bin.Exe.FullName @('display') 120 -SlotWaitSeconds 25
    } elseif ($Mode -eq 'overlay-readback') {
        Invoke-BeProcess $bin.Exe.FullName @('overlay') 120 -SlotWaitSeconds 25
    } elseif ($Mode -in 'check','import','readback','picking','stream','encounter','cache','walk','materials','poses','index','face','bounds') {
        Invoke-BeProcess $bin.Exe.FullName @() 120 -SlotWaitSeconds 25
    } else {
        $launch=@($Mode,$Language)
        if ($PSBoundParameters.ContainsKey('Quality')) { $launch+="$Quality" }
        Invoke-BeProcess $bin.Exe.FullName $launch $Seconds -SlotWaitSeconds 25
    }
} finally { Pop-Location }
