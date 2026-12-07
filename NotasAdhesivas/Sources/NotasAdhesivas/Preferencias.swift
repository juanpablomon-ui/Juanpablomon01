import AppKit
import ServiceManagement
import SwiftUI

/// Preferencias guardadas en UserDefaults.
@MainActor
final class Preferencias: ObservableObject {
    static let shared = Preferencias()

    private let d = UserDefaults.standard

    @Published var colorPredeterminado: NoteColor {
        didSet { d.set(colorPredeterminado.rawValue, forKey: "colorPredeterminado") }
    }
    @Published var letra: FontChoice {
        didSet { d.set(letra.rawValue, forKey: "letra"); cambio() }
    }
    @Published var tamanoLetra: Double {
        didSet { d.set(tamanoLetra, forKey: "tamanoLetra"); cambio() }
    }
    @Published var opacidadSinFoco: Double {
        didSet { d.set(opacidadSinFoco, forKey: "opacidadSinFoco"); cambio() }
    }
    @Published var siempreEncima: Bool {
        didSet { d.set(siempreEncima, forKey: "siempreEncima"); cambio() }
    }
    @Published var todosLosEscritorios: Bool {
        didSet { d.set(todosLosEscritorios, forKey: "todosLosEscritorios"); cambio() }
    }
    @Published var abrirAlIniciar: Bool {
        didSet { actualizarInicioDeSesion() }
    }
    @Published var errorInicio: String?

    private init() {
        d.register(defaults: [
            "colorPredeterminado": NoteColor.amarillo.rawValue,
            "letra": FontChoice.sistema.rawValue,
            "tamanoLetra": 15.0,
            "opacidadSinFoco": 0.9,
            "siempreEncima": true,
            "todosLosEscritorios": false,
        ])
        colorPredeterminado = NoteColor(rawValue: d.string(forKey: "colorPredeterminado") ?? "") ?? .amarillo
        letra = FontChoice(rawValue: d.string(forKey: "letra") ?? "") ?? .sistema
        tamanoLetra = d.double(forKey: "tamanoLetra")
        opacidadSinFoco = d.double(forKey: "opacidadSinFoco")
        siempreEncima = d.bool(forKey: "siempreEncima")
        todosLosEscritorios = d.bool(forKey: "todosLosEscritorios")
        abrirAlIniciar = SMAppService.mainApp.status == .enabled
    }

    var fuenteBase: NSFont { letra.fuente(tamano: CGFloat(tamanoLetra)) }

    private func cambio() {
        NotesManager.shared.aplicarPreferencias()
    }

    private func actualizarInicioDeSesion() {
        do {
            if abrirAlIniciar {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            errorInicio = nil
        } catch {
            errorInicio = "No se pudo cambiar: \(error.localizedDescription)"
        }
    }
}

struct VistaPreferencias: View {
    @ObservedObject var prefs = Preferencias.shared

    var body: some View {
        Form {
            Section("Apariencia") {
                LabeledContent("Color predeterminado") {
                    HStack(spacing: 10) {
                        ForEach(NoteColor.allCases) { c in
                            Button {
                                prefs.colorPredeterminado = c
                            } label: {
                                Circle()
                                    .fill(Color(nsColor: c.fondo))
                                    .frame(width: 20, height: 20)
                                    .overlay(Circle().stroke(Color.black.opacity(0.25), lineWidth: 1))
                                    .padding(3)
                                    .overlay(
                                        Circle().stroke(Color.accentColor,
                                                        lineWidth: prefs.colorPredeterminado == c ? 2.5 : 0)
                                    )
                            }
                            .buttonStyle(.plain)
                            .help(c.nombre)
                            .accessibilityLabel(c.nombre)
                        }
                    }
                }
                Picker("Letra de las notas", selection: $prefs.letra) {
                    ForEach(FontChoice.allCases) { f in
                        Text(f.nombre).tag(f)
                    }
                }
                LabeledContent("Tamaño de letra") {
                    HStack {
                        Slider(value: $prefs.tamanoLetra, in: 11...28, step: 1)
                            .frame(width: 160)
                        Text("\(Int(prefs.tamanoLetra)) pt")
                            .monospacedDigit()
                            .frame(width: 48, alignment: .trailing)
                    }
                }
                LabeledContent("Opacidad sin foco") {
                    HStack {
                        Slider(value: $prefs.opacidadSinFoco, in: 0.3...1)
                            .frame(width: 160)
                        Text("\(Int((prefs.opacidadSinFoco * 100).rounded())) %")
                            .monospacedDigit()
                            .frame(width: 48, alignment: .trailing)
                    }
                }
            }
            Section("Comportamiento") {
                Toggle("Notas siempre encima de otras ventanas", isOn: $prefs.siempreEncima)
                Toggle("Mostrar en todos los escritorios", isOn: $prefs.todosLosEscritorios)
                Toggle("Abrir al iniciar sesión", isOn: $prefs.abrirAlIniciar)
                if let e = prefs.errorInicio {
                    Text(e).font(.caption).foregroundStyle(.red)
                }
            }
            Section("Atajos de teclado (funcionan desde cualquier app)") {
                LabeledContent("Nueva nota", value: "⌃⌥N")
                LabeledContent("Nueva nota desde el portapapeles", value: "⌃⌥V")
                LabeledContent("Mostrar todas las notas", value: "⌃⌥A")
                LabeledContent("Ocultar todas las notas", value: "⌃⌥H")
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 560)
    }
}

@MainActor
final class VentanaPreferencias {
    static let shared = VentanaPreferencias()
    private var ventana: NSWindow?

    func mostrar() {
        if ventana == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: VistaPreferencias()))
            w.title = "Preferencias"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.level = .floating
            w.center()
            ventana = w
        }
        NSApp.activate(ignoringOtherApps: true)
        ventana?.makeKeyAndOrderFront(nil)
    }
}
