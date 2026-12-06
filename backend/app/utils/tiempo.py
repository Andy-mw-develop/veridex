# app/utils/tiempo.py
# La base guarda las fechas en UTC (timestamptz). Los "días" y las horas que ve
# el usuario se calculan en la zona horaria de la planta (VERIDEX_ZONA_HORARIA).
import os
from datetime import date, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

ZONA = ZoneInfo(os.environ.get('VERIDEX_ZONA_HORARIA', 'America/Bogota'))

_MESES = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic']


def ahora():
    return datetime.now(ZONA)


def hoy():
    return ahora().date()


def inicio_dia(dia):
    """Medianoche local del día indicado, como datetime con zona (sirve para comparar con timestamptz)."""
    return datetime.combine(dia, time.min, tzinfo=ZONA)


def rango_dias(desde, hasta):
    """[inicio de 'desde', inicio del día siguiente a 'hasta')"""
    return inicio_dia(desde), inicio_dia(hasta + timedelta(days=1))


def a_local(fecha):
    if fecha is None:
        return None
    if fecha.tzinfo is None:
        fecha = fecha.replace(tzinfo=timezone.utc)
    return fecha.astimezone(ZONA)


def hora_local(fecha):
    local = a_local(fecha)
    return local.strftime('%H:%M') if local else '--:--'


def fecha_corta(dia):
    return f"{dia.day} {_MESES[dia.month - 1]}"


def etiqueta_dia(fecha):
    """'Hoy', 'Ayer' o '12 oct' según el día local."""
    local = a_local(fecha)
    if local is None:
        return ''
    dia = local.date()
    if dia == hoy():
        return 'Hoy'
    if dia == hoy() - timedelta(days=1):
        return 'Ayer'
    return fecha_corta(dia)


def iso(fecha):
    local = a_local(fecha)
    return local.isoformat() if local else None


def parsear_fecha(texto):
    """'2026-10-19' -> date, o None si no es válida."""
    try:
        return date.fromisoformat(texto)
    except (TypeError, ValueError):
        return None
