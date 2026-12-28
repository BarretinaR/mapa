# Monitor RAM

App nativa para la barra de menús de macOS que muestra el estado de la memoria.
Para Apple Silicon (M1 o posterior), macOS 14 o posterior.

- Porcentaje de RAM en uso, siempre visible en la barra de menús.
- Presión de memoria, desglose (apps, sistema, comprimida, caché, libre) y swap.
- Gráfico de los últimos 3 minutos.
- Las 6 apps que más memoria ocupan, con sus procesos auxiliares sumados.

Todo se lee en el propio Mac; la app no usa la red.

## Compilar e instalar

Hace falta Xcode 16 o posterior.

```bash
./build.sh && cp -R "dist/Monitor RAM.app" /Applications/ && open "/Applications/Monitor RAM.app"
```

No aparece en el Dock: búscala en la barra de menús, arriba a la derecha.

## Límites

- La lista de consumo solo incluye procesos de tu usuario; macOS no deja medir los
  demás sin permisos de administrador.
- La firma es local. Para distribuirla a otros Macs sin avisos de seguridad hace
  falta una cuenta de Apple Developer y notarizarla.

## Pruebas

```bash
swift test
```
