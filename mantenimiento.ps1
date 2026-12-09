# ============================================================
# Script de Respaldo, Limpieza y Diagnostico para Windows
# Autor: Luis Perez
# ============================================================

# 1. Parametros configurables (compatibles con cualquier PC Windows)
param (
    [string]$CarpetaOrigen  = "$env:USERPROFILE\Documents",
    [string]$CarpetaBackups = "$PSScriptRoot\backups",
    [string]$ArchivoLog     = "$PSScriptRoot\mantenimiento.log",
    [int]$MaxBackups        = 5
)

$Fecha = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"

# Funcion auxiliar para escribir en consola y en el archivo .log
function Escribir-Log {
    param ([string]$Mensaje)
    $Linea = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $Mensaje"
    Write-Host $Linea
    Add-Content -Path $ArchivoLog -Value $Linea
}

Escribir-Log "=== INICIO DE MANTENIMIENTO ($env:COMPUTERNAME) ==="

# 2. Respaldo comprimido (.zip) y politica de retencion
if (!(Test-Path $CarpetaBackups)) {
    New-Item -ItemType Directory -Path $CarpetaBackups | Out-Null
}

if (Test-Path $CarpetaOrigen) {
    $Elementos = Get-ChildItem -Path $CarpetaOrigen -ErrorAction SilentlyContinue
    if ($Elementos) {
        $DestinoZip = "$CarpetaBackups\backup_$Fecha.zip"
        Compress-Archive -Path "$CarpetaOrigen\*" -DestinationPath $DestinoZip -Force
        Escribir-Log "[OK] Respaldo creado: $DestinoZip"

        # Conservar solo los ultimos $MaxBackups respaldos
        $BackupsExistentes = Get-ChildItem -Path $CarpetaBackups -Filter "backup_*.zip" | Sort-Object LastWriteTime -Descending
        if ($BackupsExistentes.Count -gt $MaxBackups) {
            $Antiguos = $BackupsExistentes | Select-Object -Skip $MaxBackups
            $Antiguos | Remove-Item -Force
            Escribir-Log "[OK] Rotacion aplicada: se eliminaron $($Antiguos.Count) backup(s) antiguo(s) (maximo: $MaxBackups)"
        }
    } else {
        Escribir-Log "[ALERTA] La carpeta de origen esta vacia, se omitio el respaldo: $CarpetaOrigen"
    }
} else {
    Escribir-Log "[ERROR] No se encontro la carpeta de origen: $CarpetaOrigen"
}

# 3. Limpieza de archivos temporales (Usuario y Windows\Temp)
$RutasTemp = @($env:TEMP, "C:\Windows\Temp")
foreach ($Ruta in $RutasTemp) {
    if (Test-Path $Ruta) {
        $Cantidad = (Get-ChildItem -Path $Ruta -Recurse -ErrorAction SilentlyContinue | Measure-Object).Count
        Remove-Item -Path "$Ruta\*" -Recurse -Force -ErrorAction SilentlyContinue
        Escribir-Log "[OK] Limpieza ejecutada en $Ruta (elementos revisados: $Cantidad)"
    }
}

# 4. Diagnostico de Disco C:
$DiscoC = Get-PSDrive C
$LibreGB = [math]::Round($DiscoC.Free / 1GB, 2)
$TotalGB = [math]::Round(($DiscoC.Used + $DiscoC.Free) / 1GB, 2)
$PorcentajeLibre = [math]::Round(($DiscoC.Free / ($DiscoC.Used + $DiscoC.Free)) * 100, 1)

if ($PorcentajeLibre -lt 15) {
    Escribir-Log "[ALERTA] Espacio bajo en disco C: $LibreGB GB libres de $TotalGB GB ($PorcentajeLibre%)"
} else {
    Escribir-Log "[OK] Disco C: saludable - $LibreGB GB libres de $TotalGB GB ($PorcentajeLibre%)"
}

# 5. Diagnostico de Memoria RAM
$OS = Get-CimInstance Win32_OperatingSystem
$RamTotalGB = [math]::Round($OS.TotalVisibleMemorySize / 1MB, 2)
$RamLibreGB = [math]::Round($OS.FreePhysicalMemory / 1MB, 2)
$RamLibrePct = [math]::Round(($OS.FreePhysicalMemory / $OS.TotalVisibleMemorySize) * 100, 1)

if ($RamLibrePct -lt 15) {
    Escribir-Log "[ALERTA] Memoria RAM baja: $RamLibreGB GB libres de $RamTotalGB GB ($RamLibrePct%)"
} else {
    Escribir-Log "[OK] Memoria RAM saludable: $RamLibreGB GB libres de $RamTotalGB GB ($RamLibrePct%)"
}

# 6. Prueba de conectividad y latencia a Internet (Ping a DNS de Google)
$Ping = Test-Connection -ComputerName "8.8.8.8" -Count 2 -ErrorAction SilentlyContinue
if ($Ping) {
    $Tiempos = $Ping | ForEach-Object { if ($null -ne $_.ResponseTime) { $_.ResponseTime } else { $_.Latency } }
    $LatenciaMs = [math]::Round(($Tiempos | Measure-Object -Average).Average, 0)
    if ($LatenciaMs -gt 150) {
        Escribir-Log "[ALERTA] Internet activo con latencia alta (Ping 8.8.8.8: $LatenciaMs ms)"
    } else {
        Escribir-Log "[OK] Conectividad a Internet activa (Ping 8.8.8.8: $LatenciaMs ms)"
    }
} else {
    Escribir-Log "[ALERTA] Sin salida a Internet (Fallo ping a 8.8.8.8)"
}

Escribir-Log "=== FIN DE MANTENIMIENTO ==="
Add-Content -Path $ArchivoLog -Value ""