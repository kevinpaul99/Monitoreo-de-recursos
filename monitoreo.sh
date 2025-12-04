#!/bin/bash

# Script de Monitoreo de Recursos del Sistema
# Autor: Kevin Gomez
# Modificado para no depender de 'bc' (usa awk para mayor compatibilidad)

# Archivo de salida
OUTPUT_FILE="monitoreo_recursos.txt"

# Crear encabezado del archivo
echo "Tiempo(s) %CPU_Libre %Memoria_Libre %Disco_Libre" > "$OUTPUT_FILE"
echo "==========================================" >> "$OUTPUT_FILE"

# Funcion para obtener porcentaje de CPU libre
get_cpu_libre() {
    # Usamos LC_ALL=C para evitar problemas con comas/puntos decimales
    # Obtenemos el valor idle directamente
    local cpu_idle=$(LC_ALL=C top -bn1 | grep "Cpu(s)" | awk '{print $8}' | sed 's/[^0-9.]//g')

    # Validacion simple: si esta vacio o no es numero, intentar otra columna o poner 0
    if [[ -z "$cpu_idle" ]]; then
         # Intento alternativo para otras versiones de top
         cpu_idle=$(LC_ALL=C top -bn1 | grep "Cpu(s)" | sed 's/.*, *\([0-9.]*\)%* id.*/\1/' | awk '{print $1}')
    fi
    
    # Si sigue fallando, asumimos 0.0 para no romper el script
    if [[ ! "$cpu_idle" =~ ^[0-9.]+$ ]]; then
        echo "0.0"
    else
        echo "$cpu_idle"
    fi
}

# Funcion para obtener porcentaje de memoria libre (SIN USAR BC)
get_memoria_libre() {
    # Usar free para obtener memoria
    local mem_total=$(free | grep "Mem:" | awk '{print $2}')
    local mem_available=$(free | grep "Mem:" | awk '{print $7}')

    # Calculo usando awk en lugar de bc para decimales
    if [ "$mem_total" -gt 0 ]; then
        awk -v av="$mem_available" -v tot="$mem_total" 'BEGIN { printf "%.2f", (av * 100) / tot }'
    else
        echo "0.00"
    fi
}

# Funcion para obtener porcentaje de disco libre
get_disco_libre() {
    # Usar df para obtener el porcentaje de uso
    local disco_usado=$(df -h / | tail -1 | awk '{print $5}' | sed 's/%//')
    # Resta simple (bash maneja enteros nativamente)
    echo $((100 - disco_usado))
}

# Mostrar informacion inicial
echo "=== SCRIPT DE MONITOREO DE RECURSOS ==="
echo "Duracion: 5 minutos"
echo "Intervalo: 60 segundos"
echo "Archivo de salida: $OUTPUT_FILE"
echo "Iniciando monitoreo..."
echo ""

# Variables de control
contador=0
tiempo_total=300  # 5 minutos en segundos
intervalo=60      # 60 segundos

# Nota: Ya no verificamos 'bc' porque usamos 'awk' que viene en todos los Linux por defecto.

# Loop principal de monitoreo
while [ $contador -lt $tiempo_total ]; do
    # Incrementar contador
    contador=$((contador + intervalo))

    # Obtener metricas
    cpu_libre=$(get_cpu_libre)
    memoria_libre=$(get_memoria_libre)
    disco_libre=$(get_disco_libre)

    # Mostrar en pantalla
    echo "Tiempo: ${contador}s - CPU Libre: ${cpu_libre}% - RAM Libre: ${memoria_libre}% - Disco Libre: ${disco_libre}%"

    # Guardar en archivo
    echo "${contador} ${cpu_libre} ${memoria_libre} ${disco_libre}" >> "$OUTPUT_FILE"

    # Esperar el intervalo (solo si no es la ultima vuelta)
    if [ $contador -lt $tiempo_total ]; then
        sleep $intervalo
    fi
done

echo ""
echo "=== MONITOREO COMPLETADO ==="
echo "Los resultados se han guardado en: $OUTPUT_FILE"
echo ""
echo "Resumen del archivo generado:"
echo "============================================"
cat "$OUTPUT_FILE"
