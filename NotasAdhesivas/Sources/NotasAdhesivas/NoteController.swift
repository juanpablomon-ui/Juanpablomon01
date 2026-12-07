import AppKit

/// Una nota adhesiva: su ventana, su texto y sus controles.
@MainActor
final class NoteController: NSObject, NSWindowDelegate, NSTextViewDelegate {
    static let alturaBarra: CGFloat = 28
    static let alturaFormato: CGFloat = 34
    static let tamanoMinimo = NSSize(width: 200, height: 120)

    private(set) var nota: NoteData
    let window: NoteWindow

    private let contenido = NoteContentView()
    private let barra = HeaderView()
    private let formato = FormatBar()
    private let asa = ResizeHandle()
    private let scroll = NSScrollView()
    private let storage: NSTextStorage
    private let textView: CheckTextView
    private var alturaExpandida: CGFloat
    private var cursorEncima = false

    init(nota: NoteData) {
        self.nota = nota
        alturaExpandida = max(nota.frame.height, Self.tamanoMinimo.height)

        // Pila de texto clásica (TextKit 1), necesaria para detectar clics en las casillas.
        let ts = NSTextStorage()
        let lm = NSLayoutManager()
        ts.addLayoutManager(lm)
        let tc = NSTextContainer(size: NSSize(width: nota.frame.width, height: .greatestFiniteMagnitude))
        tc.widthTracksTextView = true
        lm.addTextContainer(tc)
        storage = ts
        textView = CheckTextView(frame: NSRect(origin: .zero, size: nota.frame.size), textContainer: tc)

        var marco = nota.frame
        if nota.contraida {
            marco.origin.y = marco.maxY - Self.alturaBarra
            marco.size.height = Self.alturaBarra
        }
        window = NoteWindow(contentRect: marco, styleMask: [.borderless, .resizable],
                            backing: .buffered, defer: false)
        super.init()

        configurarVentana()
        configurarTexto()
        configurarControles()

        if !nota.rtf.isEmpty, let a = NSAttributedString(rtf: nota.rtf, documentAttributes: nil) {
            storage.setAttributedString(a)
        }
        aplicarPreferencias()
        textView.undoManager?.removeAllActions()
    }

    // MARK: Configuración

    private func configurarVentana() {
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.delegate = self
        actualizarLimites()

        contenido.wantsLayer = true
        contenido.layer?.cornerRadius = 3
        contenido.layer?.masksToBounds = true
        window.contentView = contenido

        contenido.addSubview(scroll)
        contenido.addSubview(formato)
        contenido.addSubview(barra)
        contenido.addSubview(asa)

        contenido.alCambiarTamano = { [weak self] in self?.distribuir() }
        contenido.alEntrar = { [weak self] in
            self?.cursorEncima = true
            self?.actualizarAspecto()
        }
        contenido.alSalir = { [weak self] in
            self?.cursorEncima = false
            self?.actualizarAspecto()
        }
    }

    private func configurarTexto() {
        scroll.drawsBackground = false
        scroll.borderType = .noBorder
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.documentView = textView

        textView.minSize = .zero
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.isRichText = true
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.drawsBackground = false
        textView.usesFontPanel = false
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.delegate = self
        window.initialFirstResponder = textView
    }

    private func configurarControles() {
        barra.botonCerrar.target = self
        barra.botonCerrar.action = #selector(pedirEliminar(_:))
        barra.botonFijar.target = self
        barra.botonFijar.action = #selector(alternarFijada(_:))
        barra.botonNueva.target = self
        barra.botonNueva.action = #selector(crearNueva(_:))
        for p in barra.puntos {
            p.target = self
            p.action = #selector(elegirColor(_:))
        }
        barra.alDobleClic = { [weak self] in self?.alternarContraida() }

        formato.negrita.target = self
        formato.negrita.action = #selector(notaNegrita(_:))
        formato.cursiva.target = self
        formato.cursiva.action = #selector(notaCursiva(_:))
        formato.tachado.target = self
        formato.tachado.action = #selector(notaTachado(_:))
        formato.vinetas.target = self
        formato.vinetas.action = #selector(notaVinetas(_:))
        formato.casillas.target = self
        formato.casillas.action = #selector(notaCasillas(_:))
    }

    private func actualizarLimites() {
        if nota.contraida {
            window.minSize = NSSize(width: Self.tamanoMinimo.width, height: Self.alturaBarra)
            window.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: Self.alturaBarra)
        } else {
            window.minSize = Self.tamanoMinimo
            window.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        }
    }

    // MARK: Aspecto

    private var fijadaEfectiva: Bool { nota.fijada || Preferencias.shared.siempreEncima }

    var titulo: String {
        for linea in storage.string.components(separatedBy: .newlines) {
            var t = linea.trimmingCharacters(in: .whitespaces)
            for p in CheckTextView.prefijos where t.hasPrefix(p) {
                t.removeFirst(p.count)
            }
            t = t.trimmingCharacters(in: .whitespaces)
            if !t.isEmpty { return String(t.prefix(40)) }
        }
        return "Nota sin título"
    }

    var color: NoteColor { nota.color }

    private func distribuir() {
        let b = contenido.bounds
        let hb = Self.alturaBarra
        let conFormato = window.isKeyWindow && !nota.contraida
        let hf = conFormato ? Self.alturaFormato : 0
        barra.frame = NSRect(x: 0, y: b.height - hb, width: b.width, height: hb)
        formato.isHidden = !conFormato
        formato.frame = NSRect(x: 0, y: 0, width: b.width, height: Self.alturaFormato)
        scroll.isHidden = nota.contraida
        scroll.frame = NSRect(x: 0, y: hf, width: b.width, height: max(0, b.height - hb - hf))
        asa.isHidden = nota.contraida
        asa.frame = NSRect(x: b.width - 16, y: hf, width: 16, height: 16)
    }

    func actualizarAspecto() {
        let c = nota.color
        let resaltada = cursorEncima || window.isKeyWindow || nota.contraida
        contenido.layer?.backgroundColor = c.fondo.cgColor
        barra.configurar(color: c, resaltada: resaltada, contraida: nota.contraida,
                         fijada: fijadaEfectiva, titulo: titulo)
        if Preferencias.shared.siempreEncima {
            barra.botonFijar.toolTip = "Todas las notas están encima (se cambia en Preferencias)"
        } else {
            barra.botonFijar.toolTip = nota.fijada ? "Quitar de encima" : "Fijar encima de todo"
        }
        formato.configurar(color: c)
        asa.color = c.texto
        textView.insertionPointColor = c.texto
        window.alphaValue = window.isKeyWindow ? 1 : CGFloat(Preferencias.shared.opacidadSinFoco)
        window.level = fijadaEfectiva ? .floating : .normal
        distribuir()
        window.invalidateShadow()
    }

    /// Aplica la letra, el tamaño y el color de la nota a todo el texto (conserva negrita y cursiva).
    private func normalizarTexto() {
        let base = Preferencias.shared.fuenteBase
        let colorTexto = nota.color.texto
        let todo = NSRange(location: 0, length: storage.length)
        storage.beginEditing()
        storage.enumerateAttribute(.font, in: todo) { valor, rango, _ in
            let r = Fuentes.rasgos(de: valor as? NSFont)
            self.storage.addAttribute(.font,
                                      value: Fuentes.construir(base: base, negrita: r.negrita, cursiva: r.cursiva),
                                      range: rango)
        }
        storage.addAttribute(.foregroundColor, value: colorTexto, range: todo)
        storage.removeAttribute(.backgroundColor, range: todo)
        storage.endEditing()

        var atributos = textView.typingAttributes
        let r = Fuentes.rasgos(de: atributos[.font] as? NSFont)
        atributos[.font] = Fuentes.construir(base: base, negrita: r.negrita, cursiva: r.cursiva)
        atributos[.foregroundColor] = colorTexto
        textView.typingAttributes = atributos
    }

    func aplicarPreferencias() {
        let prefs = Preferencias.shared
        window.collectionBehavior = prefs.todosLosEscritorios
            ? [.canJoinAllSpaces, .fullScreenAuxiliary]
            : [.managed]
        normalizarTexto()
        actualizarAspecto()
    }

    // MARK: Contenido y estado

    func ponerContenido(_ texto: NSAttributedString) {
        storage.setAttributedString(texto)
        normalizarTexto()
        textView.undoManager?.removeAllActions()
        actualizarAspecto()
    }

    func instantanea() -> NoteData {
        var n = nota
        n.rtf = storage.rtf(from: NSRange(location: 0, length: storage.length), documentAttributes: [:]) ?? Data()
        var marco = window.frame
        if nota.contraida {
            marco.origin.y = marco.maxY - alturaExpandida
            marco.size.height = alturaExpandida
        }
        n.frame = marco
        return n
    }

    func mostrar(activar: Bool) {
        nota.visible = true
        if activar {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            window.makeFirstResponder(textView)
        } else {
            window.orderFront(nil)
        }
        actualizarAspecto()
    }

    func ocultar() {
        nota.visible = false
        window.orderOut(nil)
    }

    private func guardar() {
        NotesManager.shared.guardarPronto()
    }

    func alternarContraida() {
        var marco = window.frame
        if nota.contraida {
            nota.contraida = false
            actualizarLimites()
            marco.origin.y = marco.maxY - alturaExpandida
            marco.size.height = alturaExpandida
        } else {
            alturaExpandida = marco.height
            nota.contraida = true
            actualizarLimites()
            marco.origin.y = marco.maxY - Self.alturaBarra
            marco.size.height = Self.alturaBarra
        }
        window.setFrame(marco, display: true, animate: true)
        actualizarAspecto()
        if !nota.contraida { window.makeFirstResponder(textView) }
        guardar()
    }

    // MARK: Acciones de la barra

    @objc func pedirEliminar(_ sender: Any?) {
        if storage.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            NotesManager.shared.eliminar(self)
            return
        }
        NSApp.activate(ignoringOtherApps: true)
        let alerta = NSAlert()
        alerta.messageText = "¿Eliminar esta nota?"
        alerta.informativeText = "«\(titulo)» se borrará y no se puede recuperar."
        alerta.alertStyle = .warning
        alerta.addButton(withTitle: "Eliminar")
        alerta.addButton(withTitle: "Cancelar")
        if alerta.runModal() == .alertFirstButtonReturn {
            NotesManager.shared.eliminar(self)
        }
    }

    @objc func alternarFijada(_ sender: Any?) {
        nota.fijada.toggle()
        actualizarAspecto()
        guardar()
    }

    @objc func crearNueva(_ sender: Any?) {
        NotesManager.shared.nuevaNota()
    }

    @objc func elegirColor(_ sender: Any?) {
        guard let punto = sender as? PuntoColor else { return }
        nota.color = punto.color
        normalizarTexto()
        actualizarAspecto()
        guardar()
    }

    /// ⌘W: oculta la nota (se vuelve a abrir desde el menú de la barra).
    @objc func ocultarNota(_ sender: Any?) {
        ocultar()
        guardar()
    }

    // MARK: Formato

    @objc func notaNegrita(_ sender: Any?) { alternarRasgo(negrita: true) }
    @objc func notaCursiva(_ sender: Any?) { alternarRasgo(negrita: false) }
    @objc func notaTachado(_ sender: Any?) { alternarTachado() }
    @objc func notaVinetas(_ sender: Any?) { alternarPrefijo("• ") }
    @objc func notaCasillas(_ sender: Any?) { alternarPrefijo("☐ ") }

    private func alternarRasgo(negrita: Bool) {
        let base = Preferencias.shared.fuenteBase
        let rango = textView.selectedRange()
        func tiene(_ f: NSFont?) -> Bool {
            let r = Fuentes.rasgos(de: f)
            return negrita ? r.negrita : r.cursiva
        }
        func cambiar(_ f: NSFont?, activo: Bool) -> NSFont {
            let r = Fuentes.rasgos(de: f)
            return Fuentes.construir(base: base,
                                     negrita: negrita ? activo : r.negrita,
                                     cursiva: negrita ? r.cursiva : activo)
        }

        if rango.length == 0 {
            var atributos = textView.typingAttributes
            let f = atributos[.font] as? NSFont
            atributos[.font] = cambiar(f, activo: !tiene(f))
            textView.typingAttributes = atributos
            return
        }

        var todos = true
        storage.enumerateAttribute(.font, in: rango) { valor, _, _ in
            if !tiene(valor as? NSFont) { todos = false }
        }
        guard textView.shouldChangeText(in: rango, replacementString: nil) else { return }
        storage.beginEditing()
        storage.enumerateAttribute(.font, in: rango) { valor, r, _ in
            self.storage.addAttribute(.font, value: cambiar(valor as? NSFont, activo: !todos), range: r)
        }
        storage.endEditing()
        textView.didChangeText()
    }

    private func alternarTachado() {
        let rango = textView.selectedRange()
        if rango.length == 0 {
            var atributos = textView.typingAttributes
            if ((atributos[.strikethroughStyle] as? Int) ?? 0) == 0 {
                atributos[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
            } else {
                atributos.removeValue(forKey: .strikethroughStyle)
            }
            textView.typingAttributes = atributos
            return
        }
        var todos = true
        storage.enumerateAttribute(.strikethroughStyle, in: rango) { valor, _, _ in
            if ((valor as? Int) ?? 0) == 0 { todos = false }
        }
        guard textView.shouldChangeText(in: rango, replacementString: nil) else { return }
        storage.beginEditing()
        if todos {
            storage.removeAttribute(.strikethroughStyle, range: rango)
        } else {
            storage.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: rango)
        }
        storage.endEditing()
        textView.didChangeText()
    }

    /// Pone o quita "• " o "☐ " al inicio de cada línea seleccionada.
    private func alternarPrefijo(_ prefijo: String) {
        let s = storage.string as NSString
        let seleccion = textView.selectedRange()
        let rangoParrafos = s.paragraphRange(for: seleccion)

        var inicios: [Int] = []
        var lineas: [String] = []
        s.enumerateSubstrings(in: rangoParrafos, options: .byParagraphs) { sub, r, _, _ in
            inicios.append(r.location)
            lineas.append(sub ?? "")
        }
        if inicios.isEmpty {
            inicios = [rangoParrafos.location]
            lineas = [""]
        }

        let esCasilla = prefijo == "☐ "
        let todas = lineas.allSatisfy { l in
            esCasilla ? (l.hasPrefix("☐ ") || l.hasPrefix("☑ ")) : l.hasPrefix(prefijo)
        }

        textView.undoManager?.beginUndoGrouping()
        for (i, inicio) in inicios.enumerated().reversed() {
            let existente = CheckTextView.prefijos.first { lineas[i].hasPrefix($0) }
            let r = NSRange(location: inicio, length: existente.map { ($0 as NSString).length } ?? 0)
            let reemplazo = todas ? "" : prefijo
            if textView.shouldChangeText(in: r, replacementString: reemplazo) {
                storage.replaceCharacters(in: r, with: reemplazo)
                textView.didChangeText()
            }
        }
        textView.undoManager?.endUndoGrouping()
        normalizarTexto()
    }

    // MARK: NSTextViewDelegate

    func textDidChange(_ notification: Notification) {
        if nota.contraida { actualizarAspecto() }
        guardar()
    }

    // MARK: NSWindowDelegate

    func windowDidBecomeKey(_ notification: Notification) {
        actualizarAspecto()
    }

    func windowDidResignKey(_ notification: Notification) {
        actualizarAspecto()
    }

    func windowDidMove(_ notification: Notification) {
        guardar()
    }

    func windowDidResize(_ notification: Notification) {
        if !nota.contraida { alturaExpandida = window.frame.height }
        window.invalidateShadow()
        guardar()
    }
}
