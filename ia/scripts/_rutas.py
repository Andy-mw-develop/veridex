# Rutas compartidas por los scripts de ia/
import sys
from pathlib import Path

RAIZ_IA = Path(__file__).resolve().parents[1]
RAIZ_REPO = RAIZ_IA.parent
DATOS_CRUDOS = RAIZ_IA / 'datos' / 'crudos'
DATASET = RAIZ_IA / 'datos' / 'dataset'
MODELOS = RAIZ_IA / 'modelos'
RUNS = RAIZ_IA / 'runs'

# Reutilizamos los módulos del backend (backend/app/ia) sin importar Flask:
# se agrega backend/app al path y se importa el paquete 'ia' directamente.
_BACKEND_APP = RAIZ_REPO / 'backend' / 'app'
if str(_BACKEND_APP) not in sys.path:
    sys.path.insert(0, str(_BACKEND_APP))
