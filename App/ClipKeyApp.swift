import SwiftUI

@main
struct ClipKeyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var testText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Настройка (веднъж)") {
                    Text("1. Настройки → Общи → Клавиатура → Клавиатури → Добави нова клавиатура → ClipKey")
                    Text("2. Тапни ClipKey в списъка и включи „Разрешаване на пълен достъп“")
                    Button("Отвори Настройки") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
                Section("Как се ползва") {
                    Text("Копирай нещо. В което и да е приложение задръж 🌐 и избери ClipKey.")
                    Text("Големият бутон горе поставя последното копирано. Отдолу е историята – тапни ред, за да го поставиш. Плъзни ред наляво, за да го изтриеш.")
                }
                Section("Пробвай тук") {
                    TextField("Тапни тук и превключи на ClipKey с 🌐", text: $testText, axis: .vertical)
                        .lineLimit(3...8)
                }
                Section {
                    Text("Съвет: при пароли и банкови данни превключвай на стандартната клавиатура.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("ClipKey")
        }
    }
}
