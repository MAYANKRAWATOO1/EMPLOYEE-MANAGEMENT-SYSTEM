$ErrorActionPreference = "Stop"
cd tools

Write-Host "3. Resuming WildFly Download..."
$downloaded = $false
while (-not $downloaded) {
    curl.exe -L -C - -o wildfly.zip "https://github.com/wildfly/wildfly/releases/download/26.1.3.Final/wildfly-26.1.3.Final.zip"
    if ($LASTEXITCODE -eq 0) {
        $downloaded = $true
    } else {
        Write-Host "Network interrupted. Auto-reconnecting in 2 seconds..."
        Start-Sleep -Seconds 2
    }
}

if (-not (Test-Path "wildfly-26.1.3.Final")) {
    Write-Host "Extracting WildFly (this will take a minute or two)..."
    Expand-Archive -Path "wildfly.zip" -DestinationPath "." -Force
}

Write-Host "4. Downloading MySQL Driver & configuring inside WildFly..."
$mysqlModulePath = "wildfly-26.1.3.Final\modules\system\layers\base\com\mysql\main"
New-Item -ItemType Directory -Force -Path $mysqlModulePath -ErrorAction SilentlyContinue | Out-Null
if (-not (Test-Path "$mysqlModulePath\mysql-connector-j-8.0.33.jar")) {
    curl.exe -L -o "$mysqlModulePath\mysql-connector-j-8.0.33.jar" "https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/8.0.33/mysql-connector-j-8.0.33.jar"
}

$moduleXmlContent = @"
<?xml version="1.0" encoding="UTF-8"?>
<module xmlns="urn:jboss:module:1.3" name="com.mysql">
    <resources>
        <resource-root path="mysql-connector-j-8.0.33.jar"/>
    </resources>
    <dependencies>
        <module name="javax.api"/>
        <module name="javax.transaction.api"/>
    </dependencies>
</module>
"@
Set-Content -Path "$mysqlModulePath\module.xml" -Value $moduleXmlContent

Write-Host "5. Applying Database Credentials into standalone.xml config..."
$path = "wildfly-26.1.3.Final\standalone\configuration\standalone.xml"
$content = Get-Content -Raw -Path $path
if ($content -notmatch "java:/EmployeeDS") {
    $ds = @"
                <datasource jndi-name="java:/EmployeeDS" pool-name="EmployeeDS" enabled="true" use-java-context="true">
                    <connection-url>jdbc:mysql://localhost:3306/employee_db?useSSL=false&amp;allowPublicKeyRetrieval=true&amp;serverTimezone=UTC</connection-url>
                    <driver>mysql</driver>
                    <security>
                        <user-name>root</user-name>
                        <password>9557652519</password>
                    </security>
                </datasource>
"@
    $content = $content -replace "(<datasources>)", "`$1`n$ds"
}
if ($content -notmatch "driver name=`"mysql`"") {
    $driver = @"
                    <driver name="mysql" module="com.mysql">
                        <xa-datasource-class>com.mysql.cj.jdbc.MysqlXADataSource</xa-datasource-class>
                    </driver>
"@
    $content = $content -replace "(<drivers>)", "`$1`n$driver"
    Set-Content -Path $path -Value $content
}

Write-Host "6. Deploying your Application bundle (.war)..."
cd ..
Copy-Item "target\ems.war" -Destination "tools\wildfly-26.1.3.Final\standalone\deployments\" -Force

Write-Host "7. Starting WildFly Server! Look out for a new command prompt popping up."
cd tools\wildfly-26.1.3.Final\bin
Start-Process "standalone.bat"
