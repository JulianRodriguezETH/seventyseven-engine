# SeventySeven Engine

Motor para correr juegos de Windows en Mac (Apple Silicon), compilado desde el
código fuente de CrossOver que CodeWeavers publica bajo LGPL.

- Base: CrossOver 26.3.0 (Wine 11.0 + parches de CodeWeavers)
- Arquitectura: x86_64 (corre con Rosetta 2), modo wow64 (juegos de 32 y 64 bits)
- Gráficos: Vulkan → Metal con MoltenVK

## Compilar

```bash
./build.sh all      # configure + build + install → dist/
```

Necesita Xcode, y con Homebrew: mingw-w64, bison, pkgconf, gettext, gnutls,
vulkan-headers, molten-vk (estos últimos solo por sus encabezados).

## Licencia

Wine es LGPL 2.1+. Cualquier cambio que hagamos al código de Wine se publica
en este repositorio junto con el motor que se distribuya.

## Parches SeventySeven

| Parche | Qué arregla |
|---|---|
| `0001-win32u-vulkan-wow64-host-memory-no-exec` | Juegos de 32 bits sin DEP (p. ej. FF8 2013): Wine fuerza PROT_EXEC en toda la memoria y macOS dispara EXC_GUARD cada vez que la GPU usa la memoria importada a Vulkan → caídas a 1-2 FPS. Se quita el permiso de ejecución solo a esa memoria. Opcional: `WINE_VK_NO_PLACED_MAP=1`. Para desactivar: `WINE_VK_KEEP_EXEC=1`. |
| Variable `CX_REPORT_REAL_USERNAME=1` (no es parche) | CrossOver reporta siempre el usuario "crossover"; con esto Steam reconoce la sesión guardada. |

## Estado (2026-12-19)

- ✅ Compila y corre (`wine-11.0`), fuentes (FreeType) y gnutls OK.
- ✅ Steam arranca y conecta. Con DXMT dentro del motor, la ventana de Steam se dibuja (sin DXMT queda negra, como en Wine 11 upstream).
- ✅ Steam inicia sesión con el token guardado (con `CX_REPORT_REAL_USERNAME=1`).
- ⚠️ La ventana de login de Steam no termina de dibujarse (ANGLE: `Could not create additional swap chain`); no hace falta si ya hay sesión guardada.
- ✅ FF8 (2013) + FFNx 1.26 con Vulkan: 30 FPS estables en mapa del mundo y batallas, 0 EXC_GUARD (antes 25-85 s de caídas a 1-2 FPS).
