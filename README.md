<div align="center">

<img src="Paladar/App/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Paladar App Icon" width="112" style="border-radius: 24px;" />

# Paladar

**Diario gastronómico privado para iPhone: recuerda cada restaurante que visitas, qué pedir y si merece la pena repetir.**

[![iOS CI](https://github.com/Wacko87/paladar-ios/actions/workflows/ci.yml/badge.svg)](https://github.com/Wacko87/paladar-ios/actions/workflows/ci.yml)
![Swift 6.0](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white)
![iOS 17.0+](https://img.shields.io/badge/iOS-17.0%2B-000000?logo=apple&logoColor=white)
![SwiftData](https://img.shields.io/badge/Persistence-SwiftData-2563EB)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](LICENSE)

[Características](#-características-principales) · [Capturas](#-capturas) · [Arquitectura](#-arquitectura-del-proyecto) · [Compilar](#-compilación-y-tests) · [Privacidad](#-privacidad-y-seguridad)

</div>

---

## ✨ Características Principales

- **Valoración en 4 niveles e historial (`VisitLog`):** Clasifica cada restaurante en *Repetiría*, *Por probar*, *Me gustó* o *No me gustó*, registrando platos pedidos y notas por visita.
- **Diseño Apple Wallet + Liquid Glass:** Tarjetas apiladas por valoración, cabecera bento con estadísticas interactivas, soporte completo de Modo Oscuro y selector aleatorio **¿Dónde vamos hoy?**.
- **Búsqueda y mapa con MapKit:** Autocompletado de restaurantes en Apple Maps sesgado por proximidad (`25 km`), pines por valoración con `UserAnnotation`, llamada directa (`tel:`), web (`HTTPS`) y ruta en Apple Maps.
- **Filtros avanzados y CoreSpotlight:** Filtra por valoración, tipo de cocina, rango de precio (`€` – `€€€€`), barrio o plato favorito, y abre fichas directamente desde Spotlight (con interruptor de privacidad para desactivarlo).
- **Fotos y copia de seguridad:** Compresión JPEG optimizada con `ImageIO` y exportación completa a JSON (`paladar-backup.json`) protegida en disco.

---

## 📱 Capturas

<div align="center">

| Diario estilo Apple Wallet + Bento | Mapa interactivo con MapKit |
| :---: | :---: |
| <img src="docs/screenshots/01-wallet-list.webp" alt="Lista de restaurantes estilo Wallet" width="290" /> | <img src="docs/screenshots/02-interactive-map.webp" alt="Mapa interactivo de restaurantes" width="290" /> |

</div>

---

## 🧱 Arquitectura del Proyecto

```text
Paladar/
├── Paladar/
│   ├── App/
│   │   ├── PaladarApp.swift          # Inicialización SwiftData + FileProtectionComplete
│   │   ├── Info.plist                # Metadatos y permisos When-In-Use
│   │   ├── PrivacyInfo.xcprivacy     # Privacy Manifest (UserDefaults CA92.1)
│   │   └── Paladar.entitlements      # Plantilla opcional para CloudKit
│   ├── Models/
│   │   ├── PaladarSchema.swift       # VersionedSchema (v1.0.0)
│   │   ├── Restaurant.swift          # Modelo principal + validación HTTPS / E.164
│   │   └── VisitLog.swift            # Historial de visitas por restaurante
│   ├── Services/
│   │   ├── ImageProcessor.swift      # Downsampling ImageIO + caché asíncrona
│   │   ├── LocationSearchService.swift # MapKit autocomplete + CLLocationManager
│   │   ├── RestaurantExporter.swift  # Backup JSON cifrado + limpieza en tmp/
│   │   ├── RestaurantFilter.swift    # Filtrado y ordenación pura testada
│   │   └── SpotlightIndexer.swift    # Indexación CoreSpotlight opcional
│   └── Views/                        # Vistas SwiftUI + tema Liquid Glass
├── PaladarTests/                     # Suite Swift Testing (9 tests unitarios)
├── docs/                             # Sitio estático GitHub Pages (CSP estricta)
└── project.yml                       # Fuente única de verdad (XcodeGen)
```

| Capa | Tecnología | Detalle |
| :--- | :--- | :--- |
| **Interfaz** | SwiftUI + Liquid Glass | Adaptado a iOS 17–26 (`#available(iOS 26, *)` con fallback `.ultraThinMaterial`) |
| **Concurrencia** | Swift 6.0 (`complete`) | `@Observable` en `@MainActor` y procesamiento de imágenes fuera del hilo principal |
| **Persistencia** | SwiftData (`VersionedSchema`) | Almacenamiento local privado con esquema preparado para CloudKit opcional |
| **Mapas y Búsqueda** | MapKit + CoreLocation + CoreSpotlight | Autocompletado de restaurantes, `UserAnnotation()` y deep links desde Spotlight |
| **Testing** | Swift Testing (`@Test`) | Validación de modelos, filtros, exportación JSON, imágenes y URLs seguras |

---

## 🛠 Compilación y Tests

`project.yml` es la fuente única de verdad declarativa del proyecto mediante [XcodeGen](https://github.com/yonaskolb/XcodeGen).

### Requisitos
- Xcode 16+ · iOS 17.0+ · Swift 6.0
- `brew install xcodegen`

### En local
```bash
git clone https://github.com/Wacko87/paladar-ios.git
cd paladar-ios
xcodegen generate
open Paladar.xcodeproj
```

### Ejecutar la suite de tests
```bash
xcodebuild test \
  -project Paladar.xcodeproj \
  -scheme Paladar \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  CODE_SIGNING_ALLOWED=NO
```

---

## 🔒 Privacidad y Seguridad

- **100 % privada:** Tus restaurantes, notas y fotos se almacenan localmente en tu dispositivo con `NSFileProtectionComplete`.
- **Cero rastreo:** Sin analítica, sin SDKs de terceros ni publicidad ([PrivacyPolicy.md](PrivacyPolicy.md) · [PrivacyInfo.xcprivacy](Paladar/App/PrivacyInfo.xcprivacy)).
- **Validación estricta:** Conversión automática a `HTTPS` rechazando credenciales embebidas, validación E.164 en teléfonos y exportación temporal cifrada con borrado automático al cerrar la hoja de privacidad.

---

## 📄 Licencia

Distribuido bajo licencia **MIT**. Consulta [LICENSE](LICENSE) para más detalles.
