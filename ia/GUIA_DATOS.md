# Guía para tomar y etiquetar las fotos

La calidad del modelo depende casi por completo de las fotos. Esta guía es para quien las tome y etiquete.

## Cuántas fotos

| Qué | Mínimo | Recomendado |
|-----|--------|-------------|
| Ejemplos de cada defecto (por los 4 productos en total) | 150 | 300 o más |
| Fotos de productos **sin defectos** | 200 | 500 |

- Un "ejemplo" es una caja dibujada: una foto con 2 abolladuras cuenta como 2.
- Reparte los ejemplos entre los **4 productos**: si un defecto solo aparece en un producto, el modelo no lo reconocerá en los demás.
- Las fotos sin defectos son igual de importantes: le enseñan al modelo qué **no** es un defecto.

## Cómo tomar las fotos

- **Con el celular que usarán los operarios** y en la **línea de producción real**, no en un estudio. El modelo debe ver lo mismo que verá en producción.
- **Varía las condiciones:** luz (mañana, tarde, con y sin linterna), ángulos (frente, lados, 30-45°), distancias y fondos.
- **El producto debe ocupar buena parte de la foto** (como en el marco de la pantalla de escaneo de la app).
- **Fotos nítidas.** Descarta las movidas o desenfocadas.
- **No repitas casi la misma foto** muchas veces; 10 fotos parecidas valen como 1.
- **Defectos reales o provocados:** si hay pocos defectos reales, se pueden provocar de forma controlada (abollar empaques de descarte, rasgar etiquetas) para cubrir distintas variantes.

## Cómo etiquetar cada defecto

Dibuja una caja **ajustada** alrededor de cada defecto, no de todo el producto.

| Clase | Qué marcar | Qué NO marcar |
|-------|------------|----------------|
| `etiqueta_rota` | La zona rasgada, despegada, arrugada o faltante de la etiqueta | Arrugas propias del diseño del empaque |
| `abolladura` | El área hundida o deformada | Pliegues normales de bolsas o cajas |
| `color_incorrecto` | La zona con color distinto al estándar (desteñida, manchada, tono equivocado). Si es todo el empaque, la caja cubre todo el empaque | Cambios de color por reflejos o sombras de la luz |
| `fuga` | El líquido derramado, la gota o el sello abierto | Condensación o gotas de agua externas |

Reglas generales:

- **Marca todos los defectos visibles** de la foto. Un defecto sin caja le enseña al modelo que eso es normal.
- Si un defecto pertenece a dos clases (por ejemplo, una abolladura que rompió la etiqueta), dibuja una caja para cada clase.
- Las fotos **sin defectos** se exportan con un `.txt` vacío.
- Si una foto es dudosa y no sabes si tiene defecto, **descártala**.
- Que una segunda persona revise una muestra de las etiquetas: los errores de etiquetado son la causa más común de un modelo malo.

## Formato de exportación

Exporta en formato **YOLO** (CVAT: "YOLO 1.1"; Label Studio y Roboflow: "YOLO"). Por cada foto debe haber un `.txt` con el mismo nombre:

```
foto_001.jpg
foto_001.txt   ->  3 0.512 0.430 0.120 0.085     (clase fuga, centro x, centro y, ancho, alto)
```

Copia todo a `ia/datos/crudos/` (se pueden usar subcarpetas, por ejemplo una por producto) y corre `preparar_dataset.py`. El script te avisa de cualquier etiqueta mal formada.
