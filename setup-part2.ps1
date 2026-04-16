$ErrorActionPreference = "Stop"

cd tools

# 3. Download and extract WildFly 26.1.3.Final
if (-not (Test-Path "wildfly-26.1.3.Final")) {
    Write-Host "3. Resuming WildFly Download..."
    # using curl to allow resuming interrupted downloads
    curl.exe -L -C - -o wildfly.zip "https://github.com/wildfly/wildfly/releases/download/26.1.3.Final/wildfly-26.1.3.Final.zip"
    Write-Host "Extracting WildFly (this will take a minute or two)..."
    Expand-Archive -Path "wildfly.zip" -DestinationPath "." -Force
}

# 4. Download MySQL Connector and configure Wildfly module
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

# 5. Configure standalone.xml for JNDI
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

# 6. Deploy the war
Write-Host "6. Deploying your Application bundle (.war)..."
cd ..
Copy-Item "target\ems.war" -Destination "tools\wildfly-26.1.3.Final\standalone\deployments\" -Force

Write-Host "7. Starting WildFly Server! Look out for a new command prompt popping up."
cd tools\wildfly-26.1.3.Final\bin
Start-Process "standalone.bat"
