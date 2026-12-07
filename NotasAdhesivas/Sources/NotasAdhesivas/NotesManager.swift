import AppKit

/// Crea, guarda, muestra y oculta todas las notas.
@MainActor
final class NotesManager {
    static let shared = NotesManager()

    private(set) var notas: [NoteController] = []
    private var tareaGuardado: Task<Void, Never>?

    private lazy var archivo: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("NotasAdhesivas", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("notas.json")
    }()

    // MARK: Carga y guardado

    func cargar() {
        if let data = try? Data(contentsOf: archivo),
           let guardadas = try? JSONDecoder().decode([NoteData].self, from: data),
           !guardadas.isEmpty {
            for n in guardadas {
                let c = NoteController(nota: n)
                notas.append(c)
                if n.visible { c.mostrar(activar: false) }
            }
        } else {
            crearBienvenida()
        }
    }

    func guardarPronto() {
        tareaGuardado?.cancel()
        tareaGuardado = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }
            self?.guardarAhora()
        }
    }

    func guardarAhora() {
        tareaGuardado?.cancel()
        let datos = notas.map { $0.instantanea() }
        do {
            let enc = JSONEncoder()
            enc.outputFormatting = [.prettyPrinted]
            try enc.encode(datos).write(to: archivo, options: .atomic)
        } catch {
            NSLog("Notas Adhesivas: no se pudo guardar: \(error)")
        }
    }

    // MARK: Crear y eliminar

    func nuevaNota(contenido: NSAttributedString? = nil) {
        let tamano = NSSize(width: 260, height: 240)
        let raton = NSEvent.mouseLocation
        var marco = NSRect(x: raton.x - 30, y: raton.y - tamano.height + 14,
                           width: tamano.width, height: tamano.height)
        let pantalla = NSScreen.screens.first { NSMouseInRect(raton, $0.frame, false) } ?? NSScreen.main
        if let vf = pantalla?.visibleFrame {
            marco.origin.x = min(max(marco.minX, vf.minX + 8), vf.maxX - tamano.width - 8)
            marco.origin.y = min(max(marco.minY, vf.minY + 8), vf.maxY - tamano.height - 8)
        }
        let datos = NoteData(color: Preferencias.shared.colorPredeterminado, rtf: Data(), frame: marco)
        let c = NoteController(nota: datos)
        if let contenido { c.ponerContenido(contenido) }
        notas.append(c)
        c.mostrar(activar: true)
        guardarPronto()
    }

    func nuevaDesdePortapapeles() {
        let pb = NSPasteboard.general
        var texto: NSAttributedString?
        if let rtf = pb.data(forType: .rtf) {
            texto = NSAttributedString(rtf: rtf, documentAttributes: nil)
        }
        if texto == nil, let s = pb.string(forType: .string) {
            texto = NSAttributedString(string: s)
        }
        nuevaNota(contenido: texto)
    }

    func eliminar(_ c: NoteController) {
        c.window.orderOut(nil)
        notas.removeAll { $0 === c }
        guardarPronto()
    }

    private func crearBienvenida() {
        let tamano = NSSize(width: 320, height: 280)
        let vf = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
        let marco = NSRect(x: vf.midX - tamano.width / 2, y: vf.midY - tamano.height / 2,
                           width: tamano.width, height: tamano.height)
        let c = NoteController(nota: NoteData(color: .amarillo, rtf: Data(), frame: marco))
        let texto = """
        ¡Bienvenido a Notas Adhesivas!
        ☐ Pase el cursor sobre la nota para ver la barra
        ☐ ⌃⌥N crea una nota desde cualquier app
        ☐ Doble clic en la barra para contraer la nota
        ☐ Haga clic en una casilla para marcarla
        • Todo se guarda solo
        """
        c.ponerContenido(NSAttributedString(string: texto))
        notas.append(c)
        c.mostrar(activar: true)
        guardarPronto()
    }

    // MARK: Mostrar y ocultar

    func mostrar(_ c: NoteController) {
        c.mostrar(activar: true)
        guardarPronto()
    }

    func mostrarTodas() {
        for c in notas { c.mostrar(activar: false) }
        if let ultima = notas.last { ultima.mostrar(activar: true) }
        guardarPronto()
    }

    func ocultarTodas() {
        for c in notas { c.ocultar() }
        guardarPronto()
    }

    func aplicarPreferencias() {
        notas.forEach { $0.aplicarPreferencias() }
    }
}
