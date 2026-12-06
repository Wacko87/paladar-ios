# Paladar

Aplicación nativa iOS (Swift 6 + SwiftUI + SwiftData + MapKit) para guardar los restaurantes que visitas, recordar qué pedir, dónde están y si merece la pena repetir.

## Características principales
- **Valoración rápida:** Clasifica cada restaurante en *Repetiría*, *Por probar*, *Me gustó* o *No me gustó*, con historial de visitas (`VisitLog`).
- **Búsqueda y mapa con MapKit:** Autocompletado de restaurantes en Apple Maps, coordenadas exactas, mapa interactivo por valoración y botón directo *Cómo llegar*.
- **Filtros y búsqueda:** Filtra por valoración, tipo de cocina, rango de precio (`€` – `€€€€`) o busca por nombre, barrio o plato favorito.
- **Fotos y notas:** Guarda platos recomendados, notas de cada visita y fotos desde la galería (`PhotosPicker`).
- **Almacenamiento privado (SwiftData):** Base de datos local en el dispositivo (y soporte opcional de CloudKit activando `Paladar.entitlements`).

## Estructura del proyecto y XcodeGen
`project.yml` es la **fuente única de verdad** declarativa del proyecto. Para regenerar `Paladar.xcodeproj`:

```bash
xcodegen generate
```

## Requisitos
- Xcode 16+ / iOS 17.0+
- Swift 6.0
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Pruebas
```bash
xcodebuild test -project Paladar.xcodeproj -scheme Paladar -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```
