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

## Estado (2026-12-19)

- ✅ Compila y corre (`wine-11.0`), fuentes (FreeType) y gnutls OK.
- ✅ Steam arranca y conecta. Con DXMT dentro del motor, la ventana de Steam se dibuja (sin DXMT queda negra, como en Wine 11 upstream).
- ❌ La ventana de inicio de sesión falla al crear su segunda swapchain (ANGLE/DXMT: `SwapChain11::reset: Could not create additional swap chain`).
- ❌ El token de sesión copiado desde Wine 10 no se acepta (perfil `C:\users\crossover`, datos del equipo distintos).
- Pendiente: probar FF8 (necesita Steam con sesión iniciada) y contar EXC_GUARD.
