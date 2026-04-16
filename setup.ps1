$ErrorActionPreference = "Stop"

Write-Host "1. Creating local tools directory..."
New-Item -ItemType Directory -Force -Path "tools" | Out-Null
cd tools

# 1. Download and extract Maven
if (-not (Test-Path "apache-maven-3.9.6")) {
    Write-Host "Downloading Maven (this might take a minute)..."
    Invoke-WebRequest -Uri "https://archive.apache.org/dist/maven/maven-3/3.9.6/binaries/apache-maven-3.9.6-bin.zip" -OutFile "maven.zip"
    Write-Host "Extracting Maven..."
    Expand-Archive -Path "maven.zip" -DestinationPath "." -Force
}
$mavenPath = (Resolve-Path "apache-maven-3.9.6\bin\mvn.cmd").Path

# 2. Build the Project
Write-Host "2. Building Java project with Maven..."
cd ..
& $mavenPath clean package
if ($LASTEXITCODE -ne 0) {
    Write-Host "Maven build failed."
    exit $LASTEXITCODE
}
cd tools

# 3. Download and extract WildFly 26.1.3.Final
if (-not (Test-Path "wildfly-26.1.3.Final")) {
    Write-Host "3. Downloading WildFly App Server (~200MB)..."
    Invoke-WebRequest -Uri "https://github.com/wildfly/wildfly/releases/download/26.1.3.Final/wildfly-26.1.3.Final.zip" -OutFile "wildfly.zip"
    Write-Host "Extracting WildFly (this will take a while)..."
    Expand-Archive -Path "wildfly.zip" -DestinationPath "." -Force
}

# 4. Download MySQL Connector and configure Wildfly module
Write-Host "4. Configuring MySQL Driver inside WildFly..."
$mysqlModulePath = "wildfly-26.1.3.Final\modules\system\layers\base\com\mysql\main"
New-Item -ItemType Directory -Force -Path $mysqlModulePath | Out-Null
if (-not (Test-Path "$mysqlModulePath\mysql-connector-j-8.0.33.jar")) {
    Invoke-WebRequest -Uri "https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/8.0.33/mysql-connector-j-8.0.33.jar" -OutFile "$mysqlModulePath\mysql-connector-j-8.0.33.jar"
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

# 5. Configure standalone.xml for JNDI Database Connection
Write-Host "5. Auto-configuring standalone.xml database parameters..."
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
Write-Host "6. Deploying Application..."
cd ..
Copy-Item "target\ems.war" -Destination "tools\wildfly-26.1.3.Final\standalone\deployments\" -Force

Write-Host "7. Setup Completed! The project can now be started."
