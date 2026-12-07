import Carbon.HIToolbox

/// Atajos de teclado que funcionan aunque la app no esté al frente.
/// Usa RegisterEventHotKey, que no requiere permisos de accesibilidad.
@MainActor
final class AtajosGlobales {
    static let shared = AtajosGlobales()

    private var acciones: [UInt32: @MainActor () -> Void] = [:]
    private var referencias: [EventHotKeyRef] = []
    private var instalado = false

    /// Registra ⌃⌥ + tecla.
    func registrar(tecla: Int, accion: @escaping @MainActor () -> Void) {
        instalarManejador()
        let id = UInt32(acciones.count + 1)
        acciones[id] = accion
        var ref: EventHotKeyRef?
        let idAtajo = EventHotKeyID(signature: OSType(0x4E4F5441), id: id) // 'NOTA'
        let estado = RegisterEventHotKey(UInt32(tecla), UInt32(controlKey | optionKey), idAtajo,
                                         GetApplicationEventTarget(), 0, &ref)
        if estado == noErr, let ref {
            referencias.append(ref)
        } else {
            NSLog("Notas Adhesivas: no se pudo registrar el atajo \(tecla) (¿lo usa otra app?)")
        }
    }

    func ejecutar(_ id: UInt32) {
        acciones[id]?()
    }

    private func instalarManejador() {
        guard !instalado else { return }
        instalado = true
        var tipo = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, evento, _ -> OSStatus in
            var idAtajo = EventHotKeyID()
            let estado = GetEventParameter(evento, EventParamName(kEventParamDirectObject),
                                           EventParamType(typeEventHotKeyID), nil,
                                           MemoryLayout<EventHotKeyID>.size, nil, &idAtajo)
            if estado == noErr {
                let id = idAtajo.id
                Task { @MainActor in AtajosGlobales.shared.ejecutar(id) }
            }
            return noErr
        }, 1, &tipo, nil, nil)
    }
}
