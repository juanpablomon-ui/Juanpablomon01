import AppKit
import Carbon.HIToolbox

@main
struct NotasAdhesivasApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegado = AppDelegate()
        app.delegate = delegado
        // Sin ícono en el Dock: la app vive en la barra de menús.
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegado) {
            app.run()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var itemEstado: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = construirMenuPrincipal()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let boton = item.button {
            boton.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "Notas Adhesivas")
            boton.image?.isTemplate = true
            boton.toolTip = "Notas Adhesivas"
        }
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        itemEstado = item

        let atajos = AtajosGlobales.shared
        atajos.registrar(tecla: kVK_ANSI_N) { NotesManager.shared.nuevaNota() }
        atajos.registrar(tecla: kVK_ANSI_V) { NotesManager.shared.nuevaDesdePortapapeles() }
        atajos.registrar(tecla: kVK_ANSI_A) { NotesManager.shared.mostrarTodas() }
        atajos.registrar(tecla: kVK_ANSI_H) { NotesManager.shared.ocultarTodas() }

        NotesManager.shared.cargar()
    }

    func applicationWillTerminate(_ notification: Notification) {
        NotesManager.shared.guardarAhora()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        NotesManager.shared.mostrarTodas()
        return true
    }

    // MARK: Menú de la barra de menús

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let nueva = NSMenuItem(title: "Nueva nota", action: #selector(nuevaNota(_:)), keyEquivalent: "n")
        nueva.keyEquivalentModifierMask = [.control, .option]
        menu.addItem(nueva)
        let portapapeles = NSMenuItem(title: "Nueva nota desde el portapapeles",
                                      action: #selector(nuevaDesdePortapapeles(_:)), keyEquivalent: "v")
        portapapeles.keyEquivalentModifierMask = [.control, .option]
        menu.addItem(portapapeles)

        let notas = NotesManager.shared.notas
        if !notas.isEmpty {
            menu.addItem(.separator())
            let encabezado = NSMenuItem(title: "Notas", action: nil, keyEquivalent: "")
            encabezado.isEnabled = false
            menu.addItem(encabezado)
            for c in notas {
                let item = NSMenuItem(title: c.titulo, action: #selector(mostrarNota(_:)), keyEquivalent: "")
                item.representedObject = c
                item.image = muestraDeColor(c.color.barra)
                if !c.nota.visible {
                    item.toolTip = "Oculta: haga clic para mostrarla"
                    item.attributedTitle = NSAttributedString(
                        string: c.titulo,
                        attributes: [.foregroundColor: NSColor.secondaryLabelColor,
                                     .font: NSFont.menuFont(ofSize: 0)])
                }
                menu.addItem(item)
            }
        }

        menu.addItem(.separator())
        let mostrar = NSMenuItem(title: "Mostrar todas", action: #selector(mostrarTodas(_:)), keyEquivalent: "a")
        mostrar.keyEquivalentModifierMask = [.control, .option]
        menu.addItem(mostrar)
        let ocultar = NSMenuItem(title: "Ocultar todas", action: #selector(ocultarTodas(_:)), keyEquivalent: "h")
        ocultar.keyEquivalentModifierMask = [.control, .option]
        menu.addItem(ocultar)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Preferencias…", action: #selector(abrirPreferencias(_:)), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: "Salir", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        for item in menu.items where item.action != nil && item.action != #selector(NSApplication.terminate(_:)) {
            item.target = self
        }
    }

    private func muestraDeColor(_ color: NSColor) -> NSImage {
        let imagen = NSImage(size: NSSize(width: 12, height: 12), flipped: false) { rect in
            color.setFill()
            NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 3, yRadius: 3).fill()
            return true
        }
        imagen.isTemplate = false
        return imagen
    }

    // MARK: Acciones

    @objc func nuevaNota(_ sender: Any?) { NotesManager.shared.nuevaNota() }
    @objc func nuevaDesdePortapapeles(_ sender: Any?) { NotesManager.shared.nuevaDesdePortapapeles() }
    @objc func mostrarTodas(_ sender: Any?) { NotesManager.shared.mostrarTodas() }
    @objc func ocultarTodas(_ sender: Any?) { NotesManager.shared.ocultarTodas() }
    @objc func abrirPreferencias(_ sender: Any?) { VentanaPreferencias.shared.mostrar() }

    @objc func mostrarNota(_ sender: NSMenuItem) {
        guard let c = sender.representedObject as? NoteController else { return }
        NotesManager.shared.mostrar(c)
    }

    // MARK: Menú principal (invisible, pero da los atajos ⌘C, ⌘V, ⌘Z, ⌘B…)

    private func construirMenuPrincipal() -> NSMenu {
        let principal = NSMenu()

        func submenu(_ titulo: String) -> NSMenu {
            let item = NSMenuItem(title: titulo, action: nil, keyEquivalent: "")
            let m = NSMenu(title: titulo)
            item.submenu = m
            principal.addItem(item)
            return m
        }

        func agregar(_ m: NSMenu, _ titulo: String, _ accion: Selector, _ tecla: String,
                     _ mods: NSEvent.ModifierFlags = [.command], objetivo: AnyObject? = nil) {
            let item = NSMenuItem(title: titulo, action: accion, keyEquivalent: tecla)
            item.keyEquivalentModifierMask = mods
            item.target = objetivo
            m.addItem(item)
        }

        let app = submenu("Notas Adhesivas")
        agregar(app, "Preferencias…", #selector(abrirPreferencias(_:)), ",", objetivo: self)
        app.addItem(.separator())
        agregar(app, "Salir de Notas Adhesivas", #selector(NSApplication.terminate(_:)), "q")

        let archivo = submenu("Archivo")
        agregar(archivo, "Nueva nota", #selector(nuevaNota(_:)), "n", objetivo: self)
        agregar(archivo, "Ocultar nota", #selector(NoteController.ocultarNota(_:)), "w")

        let edicion = submenu("Edición")
        agregar(edicion, "Deshacer", Selector(("undo:")), "z")
        agregar(edicion, "Rehacer", Selector(("redo:")), "z", [.command, .shift])
        edicion.addItem(.separator())
        agregar(edicion, "Cortar", #selector(NSText.cut(_:)), "x")
        agregar(edicion, "Copiar", #selector(NSText.copy(_:)), "c")
        agregar(edicion, "Pegar", #selector(NSText.paste(_:)), "v")
        agregar(edicion, "Seleccionar todo", #selector(NSText.selectAll(_:)), "a")

        let formato = submenu("Formato")
        agregar(formato, "Negrita", #selector(NoteController.notaNegrita(_:)), "b")
        agregar(formato, "Cursiva", #selector(NoteController.notaCursiva(_:)), "i")
        agregar(formato, "Tachado", #selector(NoteController.notaTachado(_:)), "x", [.command, .shift])
        agregar(formato, "Lista con viñetas", #selector(NoteController.notaVinetas(_:)), "l", [.command, .shift])
        agregar(formato, "Lista con casillas", #selector(NoteController.notaCasillas(_:)), "k", [.command, .shift])

        return principal
    }
}
