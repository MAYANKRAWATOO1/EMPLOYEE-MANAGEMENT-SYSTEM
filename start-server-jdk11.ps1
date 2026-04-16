$ErrorActionPreference = "Stop"
cd tools

if (-not (Test-Path "jdk-11")) {
    Write-Host "Downloading portable OpenJDK 11 (required for Wildfly 26 compatibility)..."
    curl.exe -L -C - -o openjdk.zip "https://github.com/AdoptOpenJDK/openjdk11-binaries/releases/download/jdk-11.0.11%2B9/OpenJDK11U-jdk_x64_windows_hotspot_11.0.11_9.zip"
    Write-Host "Extracting JDK 11..."
    Expand-Archive -Path "openjdk.zip" -DestinationPath "." -Force
    Rename-Item -Path "jdk-11.0.11+9" -NewName "jdk-11"
}

Write-Host "Configuring WildFly to use portable JDK 11..."
$confPath = "wildfly-26.1.3.Final\bin\standalone.conf.bat"
$confContent = Get-Content -Raw -Path $confPath
if ($confContent -notmatch "set JAVA_HOME=") {
    $javaOverride = "set `"JAVA_HOME=%~dp0..\..\jdk-11`"`r`n"
    $confContent = $javaOverride + $confContent
    Set-Content -Path $confPath -Value $confContent
}

Write-Host "Starting Server..."
cd wildfly-26.1.3.Final\bin
Start-Process "standalone.bat"
