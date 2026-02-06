#!/bin/bash
# monitor.sh - Monitor básico de servidor Linux

# Configuración
BACKUP_DIR="backups"
REPORT_DIR="reports"
LOG_FILE="/tmp/monitor.log"

# Función para loguear mensajes
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

log "Iniciando monitoreo..."

# 1. Información del servidor
HOSTNAME=$(hostname)
USER=$(whoami)
FECHA=$(date)
UPTIME=$(uptime -p)
CPU_USAGE=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}')
MEMORY_USAGE=$(free -m | awk 'NR==2{printf "%.2f%%", $3*100/$2}')
DISK_USAGE=$(df -h / | awk 'NR==2{print $5}')

# 2. Top 10 archivos más grandes en /var (ejemplo)
TOP_FILES=$(find /var -type f -exec du -sh {} + 2>/dev/null | sort -rh | head -10)

# 3. Top 10 procesos por CPU
TOP_PROCESSES=$(ps aux --sort=-%cpu | head -11 | tail -10)

# Mostrar en pantalla (por ahora)
echo "=== MONITOR DE SERVIDOR ==="
echo "Hostname: $HOSTNAME"
echo "Usuario: $USER"
echo "Fecha: $FECHA"
echo "Uptime: $UPTIME"
echo "Uso de CPU: $CPU_USAGE%"
echo "Uso de Memoria: $MEMORY_USAGE"
echo "Uso de Disco (root): $DISK_USAGE"
echo ""
echo "=== Top 10 archivos más grandes en /var ==="
echo "$TOP_FILES"
echo ""
echo "=== Top 10 procesos por CPU ==="
echo "$TOP_PROCESSES"

log "Monitoreo completado."


# ... (parte anterior del script hasta la recolección de datos)

# 4. Generar nombre del reporte HTML
HTML_FILE="$REPORT_DIR/${HOSTNAME}_${USER}.html"

# 5. Crear el HTML
cat > "$HTML_FILE" <<EOF
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Reporte de Servidor - $HOSTNAME</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        h1 { color: #333; }
        .section { margin-bottom: 30px; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        th { background-color: #f2f2f2; }
        .alert { color: red; font-weight: bold; }
    </style>
</head>
<body>
    <h1>📊 Reporte de Servidor - $HOSTNAME</h1>
    <p><strong>Fecha:</strong> $FECHA</p>
    <p><strong>Usuario:</strong> $USER</p>

    <div class="section">
        <h2>🖥️ Estado del Sistema</h2>
        <table>
            <tr><th>Métrica</th><th>Valor</th></tr>
            <tr><td>Hostname</td><td>$HOSTNAME</td></tr>
            <tr><td>Uptime</td><td>$UPTIME</td></tr>
            <tr><td>Uso de CPU</td><td>$CPU_USAGE%</td></tr>
            <tr><td>Uso de Memoria</td><td>$MEMORY_USAGE</td></tr>
            <tr><td>Uso de Disco (/)</td><td>$DISK_USAGE</td></tr>
        </table>
    </div>

    <div class="section">
        <h2>📁 Top 10 Archivos Más Grandes en /var</h2>
        <table>
            <tr><th>Ruta</th><th>Tamaño</th></tr>
EOF

# Agregar filas para archivos
echo "$TOP_FILES" | while read -r line; do
    SIZE=$(echo "$line" | awk '{print $1}')
    FILE=$(echo "$line" | awk '{print $2}')
    echo "            <tr><td>$FILE</td><td>$SIZE</td></tr>" >> "$HTML_FILE"
done

cat >> "$HTML_FILE" <<EOF
        </table>
    </div>

    <div class="section">
        <h2>⚙️ Top 10 Procesos por CPU</h2>
        <table>
            <tr><th>Usuario</th><th>PID</th><th>%CPU</th><th>Comando</th></tr>
EOF

# Agregar filas para procesos
echo "$TOP_PROCESSES" | while read -r line; do
    USER_PROC=$(echo "$line" | awk '{print $1}')
    PID=$(echo "$line" | awk '{print $2}')
    CPU=$(echo "$line" | awk '{print $3}')
    CMD=$(echo "$line" | awk '{print $11}')
    echo "            <tr><td>$USER_PROC</td><td>$PID</td><td>$CPU%</td><td>$CMD</td></tr>" >> "$HTML_FILE"
done

cat >> "$HTML_FILE" <<EOF
        </table>
    </div>

    <hr>
    <p><em>Reporte generado automáticamente por monitor.sh</em></p>
</body>
</html>
EOF

echo "✅ Reporte generado: $HTML_FILE"
log "Reporte HTML generado: $HTML_FILE"


# 6. Manejo de backups
BACKUP_FILE="$BACKUP_DIR/report_$(date '+%Y%m%d_%H%M%S').html"
cp "$HTML_FILE" "$BACKUP_FILE"
log "Backup creado: $BACKUP_FILE"

# Mantener solo los últimos 10 backups
cd "$BACKUP_DIR"
ls -t report_*.html 2>/dev/null | tail -n +11 | xargs -r rm
cd - > /dev/null

# GitHub
cd /home/nico/monitor_server
git add .
git commit -m "Reporte"
git push
echo "Listo"


# 8. CRON
echo ""
echo "=== CRON ==="

# Verificar si ya está en crontab
SCRIPT_PATH="$(pwd)/monitor.sh"
if crontab -l 2>/dev/null | grep -q "$SCRIPT_PATH"; then
    echo "✅ Ya está configurado en cron"
else
    echo "⚠️  No está en cron"
    echo "Para agregar: crontab -e"
    echo "Agregar línea: 0 */2 * * * $SCRIPT_PATH"
fi