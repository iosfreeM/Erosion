//
//  SettingsView.swift
//  Erosion
//
//  Created by lunginspector on 8/20/26.
//

import SwiftUI

struct InodeOption: Identifiable, Hashable {
    var id: String { String(value) }
    var label: String
    var value: Int
}

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var mgr: ErosionManager
    @ObservedObject var updateChecker = UpdateChecker.shared
    @AppStorage("autoUpdateChecker") var autoUpdateChecker = false
    @AppStorage("autoRespring") var autoRespring = false
    
    @State private var selection: Double = 0
    @State private var leakedPaths = [String]()
    
    private let inodeOptions: [InodeOption] = [
        InodeOption(label: "Низкий", value: 100000),
        InodeOption(label: "Средний", value: 2500000),
        InodeOption(label: "Высокий", value: 5000000),
        InodeOption(label: "По умолчанию", value: 7500000),
        InodeOption(label: "Экстремальный", value: 10000000)
    ]
    
    @State private var inode: Int = 100000
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("PosterBoard", text: $mgr.pbContainerHash)
                        .disabled(mgr.isFetching)
                    TextField("Телефон", text: $mgr.mpContainerHash)
                        .disabled(mgr.isFetching)
                    HStack {
                        Button {
                            DispatchQueue.global(qos: .userInitiated).async {
                                mgr.isFetching = true
                                let _ = mgr.fetchContainerHashes(withInode: inode)
                                mgr.isFetching = false
                            }
                        } label: {
                            HStack {
                                if mgr.isFetching {
                                    ProgressView().offset(y: -0.5)
                                }
                                Text(mgr.isFetching ? "Загрузка..." : "Получить")
                            }
                        }
                        .disabled(mgr.isFetching)
                        .buttonStyle(.plain)
                        .foregroundStyle(mgr.isFetching ? .secondary : Color.accentColor)
                        Spacer()
                        Picker("Макс. inode", selection: $inode) {
                            ForEach(inodeOptions) { option in
                                Text(option.label).tag(option.value)
                            }
                        }
                        .disabled(mgr.isFetching)
                        .labelsHidden()
                        .padding(.vertical, -6)
                    }
                } header: {
                    HeaderLabel("Хэши контейнеров", symbol: "shippingbox")
                } footer: {
                    Text("Если хэши не появляются, попробуйте изменить интенсивность поиска. Чем она выше, тем дольше идёт поиск.")
                }
                
                Section {
                    Toggle("Автопроверка обновлений", isOn: $autoUpdateChecker)
                    Toggle("Авто-респринг", isOn: $autoRespring)
                } header: {
                    HeaderLabel("Настройки приложения", symbol: "gearshape")
                } footer: {
                    Text("Автоматически делает респринг после применения твика.")
                }
                
                Section {
                    NavigationLink("Журнал") {
                        List {
                            Section {
                                LogView()
                                    .modifier(TerminalPlatter())
                            }
                        }
                        .navigationTitle("Журнал")
                        .navigationBarTitleDisplayMode(.inline)
                    }
                } header: {
                    HeaderLabel("Диагностика", symbol: "apple.terminal")
                }
                
                if let update = updateChecker.availableUpdate {
                    UpdateAvailableSection(update: update)
                }
                
                Section {
                    AppInfoCell(build: build)
                    NavigationLink("Благодарности", destination: AcknowledgementsView())
                    Button(UpdateChecker.shared.status.buttonText) {
                        Task(priority: .userInitiated) {
                            await UpdateChecker.shared.getLatestUpdate(force: true)
                        }
                    }
                    .disabled(UpdateChecker.shared.status == .failed || UpdateChecker.shared.status == .upToDate)
                } header: {
                    HeaderLabel("О приложении", symbol: "info.circle")
                } footer: {
                    Text("Сделано с любовью командой [jailbreak.party](https://jailbreak.party).\nЗаходи в наш [Discord!](https://jailbreak.party/discord)")
                }
                
                Section {
                    LinkCreditCell(image: Image("lunginspector"), name: "lunginspector", description: "Главный разработчик, твики и интерфейс.", url: "https://github.com/lunginspector")
                    LinkCreditCell(image: Image("skadz108"), name: "Skadz", description: "Мейнтейнер и разработчик проекта, исправления и работа над бэкендом.", url: "https://github.com/skadz108")
                    LinkCreditCell(image: Image("forcequit"), name: "forcequit", description: "Побег из песочницы worse_query и метод перебора контейнеров.", url: "https://github.com/forcequitOS")
                    LinkCreditCell(image: Image("0xjohnny"), name: "0xjohnny", description: "Побег из песочницы worse_query.", url: "https://github.com/0xjohnnydev")
                    LinkCreditCell(image: Image("rooootdev"), name: "rooootdev", description: "Различные компоненты бэкенда.", url: "https://github.com/rooootdev")
                    LinkCreditCell(image: Image("neonmodder123"), name: "neonmodder123", description: "Разработал метод респринга через WebView.", url: "https://github.com/neonmodder123")
                } header: {
                    HeaderLabel("Авторы", symbol: "star")
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        ToolbarLabel("Закрыть", symbol: "xmark")
                    }
                }
            }
        }
    }
}

struct AcknowledgementsView: View {
    var body: some View {
        List {
            NavigationLink("worse_query") {
                AckDetailView(label: "worse_query", fileName: "worse_query_LICENSE")
            }
            NavigationLink("PrivateKits") {
                AckDetailView(label: "PrivateKits", fileName: "PrivateKits_LICENSE")
            }
        }
        .navigationTitle("Благодарности")
        .navigationBarTitleDisplayMode(.inline)
        .adaptiveListMargin()
    }
    
    private struct AckDetailView: View {
        var label: String
        var fileName: String
        
        var body: some View {
            ScrollView {
                VStack {
                    Text(loadLicense(fileName) ?? "")
                        .multilineTextAlignment(.leading)
                        .font(.system(size: 14))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle(label)
        }
        
        func loadLicense(_ fileName: String) -> String? {
            if let licenseTxt = try? String(contentsOf: Bundle.main.url(forResource: fileName, withExtension: "txt") ?? URL(fileURLWithPath: "/"), encoding: .utf8) {
                return licenseTxt
            }
            return nil
        }
    }
}

#Preview {
    SettingsView()
}
