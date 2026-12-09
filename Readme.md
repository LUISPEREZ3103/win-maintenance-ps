# win-maintenance-ps — Respaldo, Limpieza y Diagnóstico en Windows

Script nativo en **PowerShell** diseñado para automatizar tareas rutinarias de Soporte Técnico (Nivel 1/2) y administración básica en equipos Windows, sin requerir Python ni dependencias externas.

## Funcionalidades
* **Respaldo automático (`.zip`) con retención:** Comprime directorios críticos con marca de fecha/hora (`Compress-Archive`) y elimina automáticamente respaldos antiguos para evitar saturar el disco (límite configurable, por defecto 5).
* **Limpieza de temporales:** Elimina archivos temporales en `%TEMP%` y `C:\Windows\Temp`, ignorando de forma segura los archivos en uso.
* **Diagnóstico de hardware:** Verifica espacio libre en disco `C:` (`Get-PSDrive`) y memoria RAM disponible (`Get-CimInstance`), generando alertas automáticas si caen por debajo del 15 %.
* **Diagnóstico de red y latencia:** Evalúa conectividad a Internet hacia `8.8.8.8` (`Test-Connection`) midiendo la latencia promedio en milisegundos (`ms`) y alertando si supera los `150 ms`.
* **Parámetros configurables (`param`):** Usa rutas dinámicas (`$env:USERPROFILE\Documents`, `$PSScriptRoot`) para ejecutarse en cualquier equipo Windows sin editar el código.
* **Bitácora estructurada (`.log`):** Registra fecha, hora, nombre del equipo y resultado de cada módulo (`[OK]`, `[ALERTA]`, `[ERROR]`).

## Cómo usarlo
Ejecución con valores por defecto (respalda `Documentos` del usuario actual):
```powershell
.\mantenimiento.ps1