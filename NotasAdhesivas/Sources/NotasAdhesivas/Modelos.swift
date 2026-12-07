import AppKit

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// Colores disponibles para las notas (cuerpo, barra superior y texto).
enum NoteColor: String, Codable, CaseIterable, Identifiable {
    case amarillo, rosa, verde, azul, naranja

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .amarillo: return "Amarillo"
        case .rosa: return "Rosa"
        case .verde: return "Verde"
        case .azul: return "Azul"
        case .naranja: return "Naranja"
        }
    }

    var fondo: NSColor {
        switch self {
        case .amarillo: return NSColor(hex: 0xFFE873)
        case .rosa: return NSColor(hex: 0xFFB3C7)
        case .verde: return NSColor(hex: 0xB8EBA8)
        case .azul: return NSColor(hex: 0xA9D8FF)
        case .naranja: return NSColor(hex: 0xFFC98A)
        }
    }

    var barra: NSColor {
        switch self {
        case .amarillo: return NSColor(hex: 0xF5D94E)
        case .rosa: return NSColor(hex: 0xF799B3)
        case .verde: return NSColor(hex: 0x9EDC8B)
        case .azul: return NSColor(hex: 0x8CC6F5)
        case .naranja: return NSColor(hex: 0xF7B46A)
        }
    }

    var texto: NSColor {
        switch self {
        case .amarillo: return NSColor(hex: 0x3A3000)
        case .rosa: return NSColor(hex: 0x4A0F22)
        case .verde: return NSColor(hex: 0x153D0B)
        case .azul: return NSColor(hex: 0x0A2B4A)
        case .naranja: return NSColor(hex: 0x4A2A00)
        }
    }
}

/// Tipo de letra de las notas.
enum FontChoice: String, CaseIterable, Identifiable {
    case sistema, manuscrita, mono

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .sistema: return "Sistema"
        case .manuscrita: return "Manuscrita"
        case .mono: return "Monoespaciada"
        }
    }

    func fuente(tamano: CGFloat) -> NSFont {
        switch self {
        case .sistema:
            return NSFont.systemFont(ofSize: tamano)
        case .manuscrita:
            return NSFont(name: "Noteworthy-Light", size: tamano) ?? NSFont.systemFont(ofSize: tamano)
        case .mono:
            return NSFont.monospacedSystemFont(ofSize: tamano, weight: .regular)
        }
    }
}

/// Datos guardados de cada nota.
struct NoteData: Codable, Identifiable {
    var id = UUID()
    var color: NoteColor
    /// Contenido en formato RTF (conserva negrita, cursiva y tachado).
    var rtf: Data
    /// Posición y tamaño de la nota desplegada, en coordenadas de pantalla.
    var frame: CGRect
    var contraida = false
    var fijada = false
    var visible = true
    var creada = Date()
}

enum Fuentes {
    /// Construye la fuente base con negrita y/o cursiva.
    static func construir(base: NSFont, negrita: Bool, cursiva: Bool) -> NSFont {
        var rasgos = base.fontDescriptor.symbolicTraits
        rasgos.remove([.bold, .italic])
        if negrita { rasgos.insert(.bold) }
        if cursiva { rasgos.insert(.italic) }
        let descriptor = base.fontDescriptor.withSymbolicTraits(rasgos)
        return NSFont(descriptor: descriptor, size: base.pointSize) ?? base
    }

    static func rasgos(de fuente: NSFont?) -> (negrita: Bool, cursiva: Bool) {
        let r = fuente?.fontDescriptor.symbolicTraits ?? []
        return (r.contains(.bold), r.contains(.italic))
    }
}
