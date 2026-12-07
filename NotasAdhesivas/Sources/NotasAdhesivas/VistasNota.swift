import AppKit

/// Ventana sin bordes que sí puede recibir el teclado.
final class NoteWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// Vista raíz de la nota: avisa de cambios de tamaño y de cuando el cursor entra o sale.
final class NoteContentView: NSView {
    var alCambiarTamano: (@MainActor () -> Void)?
    var alEntrar: (@MainActor () -> Void)?
    var alSalir: (@MainActor () -> Void)?
    private var area: NSTrackingArea?

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        alCambiarTamano?()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let area { removeTrackingArea(area) }
        let a = NSTrackingArea(rect: .zero,
                               options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                               owner: self, userInfo: nil)
        addTrackingArea(a)
        area = a
    }

    override func mouseEntered(with event: NSEvent) { alEntrar?() }
    override func mouseExited(with event: NSEvent) { alSalir?() }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Botón sin borde con un símbolo del sistema.
final class BotonIcono: NSButton {
    init(simbolo: String, ayuda: String, tamano: CGFloat = 11) {
        super.init(frame: .zero)
        isBordered = false
        imagePosition = .imageOnly
        title = ""
        toolTip = ayuda
        refusesFirstResponder = true
        setAccessibilityLabel(ayuda)
        cambiarSimbolo(simbolo, tamano: tamano)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    func cambiarSimbolo(_ simbolo: String, tamano: CGFloat = 11) {
        let config = NSImage.SymbolConfiguration(pointSize: tamano, weight: .semibold)
        image = NSImage(systemSymbolName: simbolo, accessibilityDescription: toolTip)?
            .withSymbolConfiguration(config)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Punto de color para cambiar el color de la nota.
final class PuntoColor: NSButton {
    let color: NoteColor
    var seleccionado = false { didSet { needsDisplay = true } }
    var colorAnillo: NSColor = .black { didSet { needsDisplay = true } }

    init(color: NoteColor) {
        self.color = color
        super.init(frame: .zero)
        isBordered = false
        title = ""
        toolTip = color.nombre
        refusesFirstResponder = true
        setAccessibilityLabel("Color \(color.nombre)")
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    override func draw(_ dirtyRect: NSRect) {
        let circulo = NSBezierPath(ovalIn: bounds.insetBy(dx: 2, dy: 2))
        color.fondo.setFill()
        circulo.fill()
        circulo.lineWidth = seleccionado ? 2 : 1
        colorAnillo.withAlphaComponent(seleccionado ? 1 : 0.35).setStroke()
        circulo.stroke()
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Etiqueta que no captura clics (deja pasar el arrastre a la barra).
final class EtiquetaPasiva: NSTextField {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// Barra superior: cerrar · colores · fijar · nueva. Se arrastra para mover la nota.
final class HeaderView: NSView {
    let botonCerrar = BotonIcono(simbolo: "xmark", ayuda: "Eliminar nota")
    let botonFijar = BotonIcono(simbolo: "pin", ayuda: "Fijar encima de todo")
    let botonNueva = BotonIcono(simbolo: "plus", ayuda: "Nueva nota")
    let puntos: [PuntoColor] = NoteColor.allCases.map { PuntoColor(color: $0) }
    let etiqueta = EtiquetaPasiva(labelWithString: "")
    var alDobleClic: (@MainActor () -> Void)?

    private var colorFondo: NSColor = .clear

    init() {
        super.init(frame: .zero)
        for v in [botonCerrar, botonFijar, botonNueva] as [NSView] { addSubview(v) }
        for p in puntos { addSubview(p) }
        etiqueta.font = .systemFont(ofSize: 12, weight: .semibold)
        etiqueta.lineBreakMode = .byTruncatingTail
        addSubview(etiqueta)
        toolTip = "Arrastre para mover · doble clic para contraer o desplegar"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    func configurar(color: NoteColor, resaltada: Bool, contraida: Bool, fijada: Bool, titulo: String) {
        colorFondo = resaltada ? color.barra : color.fondo
        let controles = resaltada && !contraida
        for b in [botonCerrar, botonFijar, botonNueva] {
            b.isHidden = !controles
            b.contentTintColor = color.texto
        }
        botonFijar.cambiarSimbolo(fijada ? "pin.fill" : "pin")
        for p in puntos {
            p.isHidden = !controles
            p.seleccionado = p.color == color
            p.colorAnillo = color.texto
        }
        etiqueta.stringValue = titulo
        etiqueta.textColor = color.texto
        etiqueta.isHidden = !contraida
        needsDisplay = true
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        distribuir()
    }

    private func distribuir() {
        let h = bounds.height
        botonCerrar.frame = NSRect(x: 4, y: (h - 24) / 2, width: 24, height: 24)
        botonNueva.frame = NSRect(x: bounds.width - 28, y: (h - 24) / 2, width: 24, height: 24)
        botonFijar.frame = NSRect(x: bounds.width - 52, y: (h - 24) / 2, width: 24, height: 24)
        let lado: CGFloat = 14, hueco: CGFloat = 4
        let ancho = CGFloat(puntos.count) * lado + CGFloat(puntos.count - 1) * hueco
        var x = ((bounds.width - ancho) / 2).rounded()
        for p in puntos {
            p.frame = NSRect(x: x, y: (h - lado) / 2, width: lado, height: lado)
            x += lado + hueco
        }
        etiqueta.frame = NSRect(x: 10, y: (h - 16) / 2, width: max(0, bounds.width - 20), height: 16)
    }

    override func draw(_ dirtyRect: NSRect) {
        colorFondo.setFill()
        NSBezierPath(rect: bounds).fill()
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            alDobleClic?()
        } else {
            window?.performDrag(with: event)
        }
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Barra de formato inferior (sólo visible mientras se edita).
final class FormatBar: NSView {
    let negrita = BotonIcono(simbolo: "bold", ayuda: "Negrita (⌘B)", tamano: 12)
    let cursiva = BotonIcono(simbolo: "italic", ayuda: "Cursiva (⌘I)", tamano: 12)
    let tachado = BotonIcono(simbolo: "strikethrough", ayuda: "Tachado (⇧⌘X)", tamano: 12)
    let vinetas = BotonIcono(simbolo: "list.bullet", ayuda: "Lista con viñetas (⇧⌘L)", tamano: 12)
    let casillas = BotonIcono(simbolo: "checklist", ayuda: "Lista con casillas (⇧⌘K)", tamano: 12)

    private var colorFondo: NSColor = .clear
    var botones: [BotonIcono] { [negrita, cursiva, tachado, vinetas, casillas] }

    init() {
        super.init(frame: .zero)
        for b in botones { addSubview(b) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    func configurar(color: NoteColor) {
        colorFondo = color.barra.withAlphaComponent(0.55)
        for b in botones { b.contentTintColor = color.texto }
        needsDisplay = true
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        var x: CGFloat = 6
        for b in botones {
            b.frame = NSRect(x: x, y: (bounds.height - 26) / 2, width: 30, height: 26)
            x += 32
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        colorFondo.setFill()
        NSBezierPath(rect: bounds).fill()
    }
}

/// Esquina inferior derecha para cambiar el tamaño de la nota.
final class ResizeHandle: NSView {
    var color: NSColor = .black { didSet { needsDisplay = true } }
    var tamanoMinimo = NSSize(width: 200, height: 120)
    private var marcoInicial = NSRect.zero
    private var ratonInicial = NSPoint.zero

    override func draw(_ dirtyRect: NSRect) {
        color.withAlphaComponent(0.45).setStroke()
        let p = NSBezierPath()
        p.lineWidth = 1.2
        p.lineCapStyle = .round
        p.move(to: NSPoint(x: bounds.maxX - 12, y: 2))
        p.line(to: NSPoint(x: bounds.maxX - 2, y: 12))
        p.move(to: NSPoint(x: bounds.maxX - 7, y: 2))
        p.line(to: NSPoint(x: bounds.maxX - 2, y: 7))
        p.stroke()
    }

    override func mouseDown(with event: NSEvent) {
        marcoInicial = window?.frame ?? .zero
        ratonInicial = NSEvent.mouseLocation
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window else { return }
        let m = NSEvent.mouseLocation
        let ancho = max(tamanoMinimo.width, marcoInicial.width + (m.x - ratonInicial.x))
        let alto = max(tamanoMinimo.height, marcoInicial.height - (m.y - ratonInicial.y))
        window.setFrame(NSRect(x: marcoInicial.minX, y: marcoInicial.maxY - alto, width: ancho, height: alto),
                        display: true)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Texto de la nota: casillas que se marcan con un clic, listas que continúan con Intro
/// y pegado como texto simple.
final class CheckTextView: NSTextView {
    static let prefijos = ["• ", "☐ ", "☑ "]

    override func mouseDown(with event: NSEvent) {
        let punto = convert(event.locationInWindow, from: nil)
        if let i = indiceCasilla(en: punto) {
            alternarCasilla(en: i)
            return
        }
        super.mouseDown(with: event)
    }

    private func indiceCasilla(en punto: NSPoint) -> Int? {
        guard let lm = layoutManager, let tc = textContainer, let ts = textStorage, ts.length > 0 else { return nil }
        let q = NSPoint(x: punto.x - textContainerOrigin.x, y: punto.y - textContainerOrigin.y)
        var fraccion: CGFloat = 0
        let glifo = lm.glyphIndex(for: q, in: tc, fractionOfDistanceThroughGlyph: &fraccion)
        let rect = lm.boundingRect(forGlyphRange: NSRange(location: glifo, length: 1), in: tc)
        guard rect.insetBy(dx: -2, dy: -2).contains(q) else { return nil }
        let i = lm.characterIndexForGlyph(at: glifo)
        guard i < ts.length else { return nil }
        let c = (ts.string as NSString).character(at: i)
        return (c == 0x2610 || c == 0x2611) ? i : nil
    }

    private func alternarCasilla(en i: Int) {
        guard let ts = textStorage else { return }
        let s = ts.string as NSString
        let marcada = s.character(at: i) == 0x2611
        let parrafo = s.paragraphRange(for: NSRange(location: i, length: 0))
        let afectado = NSRange(location: i, length: NSMaxRange(parrafo) - i)
        guard shouldChangeText(in: afectado, replacementString: nil) else { return }
        ts.beginEditing()
        ts.replaceCharacters(in: NSRange(location: i, length: 1), with: marcada ? "☐" : "☑")
        var resto = NSRange(location: i + 1, length: NSMaxRange(parrafo) - (i + 1))
        let s2 = ts.string as NSString
        while resto.length > 0, s2.character(at: NSMaxRange(resto) - 1) == 10 || s2.character(at: NSMaxRange(resto) - 1) == 13 {
            resto.length -= 1
        }
        if resto.length > 0 {
            if marcada {
                ts.removeAttribute(.strikethroughStyle, range: resto)
            } else {
                ts.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: resto)
            }
        }
        ts.endEditing()
        didChangeText()
    }

    override func insertNewline(_ sender: Any?) {
        let s = string as NSString
        let sel = selectedRange()
        let parrafo = s.paragraphRange(for: NSRange(location: sel.location, length: 0))
        let linea = s.substring(with: parrafo).trimmingCharacters(in: .newlines)
        if let prefijo = Self.prefijos.first(where: { linea.hasPrefix($0) }) {
            if linea == prefijo || linea == prefijo.trimmingCharacters(in: .whitespaces) {
                // Línea vacía de la lista: termina la lista.
                let r = NSRange(location: parrafo.location, length: (linea as NSString).length)
                if shouldChangeText(in: r, replacementString: "") {
                    replaceCharacters(in: r, with: "")
                    didChangeText()
                }
                return
            }
            super.insertNewline(sender)
            var atributos = typingAttributes
            atributos.removeValue(forKey: .strikethroughStyle)
            typingAttributes = atributos
            insertText(prefijo == "☑ " ? "☐ " : prefijo, replacementRange: selectedRange())
            return
        }
        super.insertNewline(sender)
    }

    /// Pegar siempre como texto simple, con la letra y el color de la nota.
    override func paste(_ sender: Any?) {
        pasteAsPlainText(sender)
    }
}
