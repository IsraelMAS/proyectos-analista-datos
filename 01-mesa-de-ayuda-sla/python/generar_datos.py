"""
Genera datos SIMULADOS de una mesa de ayuda de aplicaciones (jun-nov 2026).
Los datos son ficticios pero siguen patrones reales: picos los lunes, mas incidencias
tras cada despliegue, tickets reabiertos y analistas con distinta carga.

Uso:  python generar_datos.py      -> crea ../data/*.csv
"""
from pathlib import Path
import numpy as np
import pandas as pd

rng = np.random.default_rng(2026)
DATA = Path(__file__).resolve().parent.parent / "data"
DATA.mkdir(exist_ok=True)

# --- Catalogos -------------------------------------------------------------
sla = pd.DataFrame({
    "prioridad": ["P1-Critica", "P2-Alta", "P3-Media", "P4-Baja"],
    "horas_objetivo": [4, 8, 24, 72],
})
analistas = pd.DataFrame({
    "analista_id": range(1, 9),
    "analista": ["Ana Rojas", "Luis Paredes", "Carla Vega", "Jorge Quispe",
                 "Rosa Huaman", "Diego Salas", "Maria Torres", "Kevin Ramos"],
    "nivel": ["N1", "N1", "N1", "N1", "N2", "N2", "N2", "N3"],
})
aplicaciones = ["Facturacion", "Portal Clientes", "App Movil", "CRM", "Inventario", "Planillas"]
categorias = ["Error de aplicacion", "Acceso y contrasenas", "Lentitud", "Datos incorrectos",
              "Integracion/API", "Reporte", "Solicitud de cambio"]
canales = ["Correo", "Portal", "Telefono", "Chat"]

# --- Tickets ---------------------------------------------------------------
fechas = pd.date_range("2026-06-01", "2026-11-30 23:00", freq="h")
peso = np.ones(len(fechas))
peso[(fechas.hour < 8) | (fechas.hour > 19)] = 0.15          # fuera de horario
peso[fechas.dayofweek >= 5] *= 0.3                             # fines de semana
peso[fechas.dayofweek == 0] *= 1.6                             # lunes
despliegues = pd.to_datetime(["2026-07-06", "2026-09-07", "2026-10-19"])
for d in despliegues:                                          # pico tras despliegue
    peso[(fechas >= d) & (fechas < d + pd.Timedelta(days=4))] *= 2.5
peso /= peso.sum()

n = 1850
apertura = pd.to_datetime(rng.choice(fechas, size=n, p=peso)) + pd.to_timedelta(rng.integers(0, 60, n), unit="m")
prioridad = rng.choice(sla.prioridad, size=n, p=[0.06, 0.19, 0.50, 0.25])
categoria = rng.choice(categorias, size=n, p=[0.27, 0.20, 0.12, 0.14, 0.10, 0.09, 0.08])
aplicacion = rng.choice(aplicaciones, size=n, p=[0.28, 0.22, 0.18, 0.13, 0.11, 0.08])
canal = rng.choice(canales, size=n, p=[0.35, 0.35, 0.18, 0.12])

objetivo = sla.set_index("prioridad").horas_objetivo.reindex(prioridad).to_numpy()
factor = rng.lognormal(mean=-0.35, sigma=0.65, size=n)
factor[categoria == "Integracion/API"] *= 1.7                  # las integraciones tardan mas
factor[aplicacion == "Facturacion"] *= 1.25
horas = np.round(objetivo * factor, 2)

nivel = np.where(np.isin(prioridad, ["P1-Critica"]) | (categoria == "Integracion/API"),
                 rng.choice(["N2", "N3"], size=n, p=[0.7, 0.3]),
                 rng.choice(["N1", "N2"], size=n, p=[0.8, 0.2]))
analista = [rng.choice(analistas.analista_id[analistas.nivel == nv]) for nv in nivel]

cierre = apertura + pd.to_timedelta(horas, unit="h")
corte = pd.Timestamp("2026-11-30 23:59")
abierto = cierre > corte
abierto |= (apertura > pd.Timestamp("2026-11-24")) & (rng.random(n) < 0.35)
estado = np.where(abierto, rng.choice(["Abierto", "En progreso", "En espera de usuario"], size=n), "Cerrado")
reabierto = np.where(~abierto & (rng.random(n) < np.where(categoria == "Error de aplicacion", 0.11, 0.05)), 1, 0)
satisfaccion = np.where(~abierto, np.clip(np.round(5 - (factor > 1.2) * 1.4 - reabierto * 1.2 + rng.normal(0, 0.6, n)), 1, 5), np.nan)

tickets = pd.DataFrame({
    "ticket_id": [f"INC{100000 + i}" for i in range(n)],
    "fecha_apertura": apertura.strftime("%Y-%m-%d %H:%M"),
    "fecha_cierre": pd.Series(cierre.strftime("%Y-%m-%d %H:%M")).where(~abierto, ""),
    "aplicacion": aplicacion,
    "categoria": categoria,
    "prioridad": prioridad,
    "canal": canal,
    "nivel_atencion": nivel,
    "analista_id": analista,
    "estado": estado,
    "reabierto": reabierto,
    "satisfaccion": satisfaccion,
}).sort_values("fecha_apertura").reset_index(drop=True)

sla.to_csv(DATA / "sla.csv", index=False)
analistas.to_csv(DATA / "analistas.csv", index=False)
tickets.to_csv(DATA / "tickets.csv", index=False)
print(f"Generados {len(tickets)} tickets en {DATA}")
