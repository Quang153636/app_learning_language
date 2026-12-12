Add-Type -AssemblyName System.IO.Compression.FileSystem

$apkPath = 'build/app/outputs/flutter-apk/app-release.apk'
$apk = [IO.Compression.ZipFile]::OpenRead($apkPath)
try {
    "APK_ENTRIES=$($apk.Entries.Count)"
    $apk.Entries |
        Where-Object { $_.FullName -match 'flutter_assets|libapp.so' } |
        Select-Object -ExpandProperty FullName

    $entry = $apk.Entries |
        Where-Object { $_.FullName -match '^lib/[^/]+/libapp\.so$' } |
        Select-Object -First 1
    if ($null -eq $entry) {
        'AOT_ENTRY_MISSING'
        exit 1
    }

    $stream = $entry.Open()
    $memory = [IO.MemoryStream]::new()
    try {
        $stream.CopyTo($memory)
        $body = [Text.Encoding]::UTF8.GetString($memory.ToArray())
        "AOT_ENTRY_BYTES=$($entry.Length)"
        foreach ($marker in @(
            'LINGO-EN-4829',
            '/__preview/choose-language',
            'HomePreviewFixtures',
            'VocabularyPreviewFixtures'
        )) {
            "MARKER[$marker]=$($body.Contains($marker))"
        }
    }
    finally {
        $stream.Dispose()
        $memory.Dispose()
    }
}
finally {
    $apk.Dispose()
}
