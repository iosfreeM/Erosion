//
//  PosterBoardView.swift
//  Erosion
//
//  Created by lunginspector on 8/19/26.
//

import SwiftUI

import UniformTypeIdentifiers

let pbHandler = PBHandler()

enum PBMsg {
    static var noTendies = "Импортируйте файлы .tendies, чтобы начать ставить свои обои."
    static var tooManyTendies = "Можно ставить не более 15 обоев за раз. Снимите выбор с другого набора, чтобы применить этот!"
    static var limitWarning = "Выбрано больше пяти обоев. Из-за этого некоторые обои могут отображаться неправильно. Всё равно применить эти обои?"
    static var corruption = "Убедитесь, что ни один из файлов обоев не повреждён, и попробуйте снова."
    static var finishApply = "После продолжения откроется PosterBoard. Закройте его в переключателе приложений. Если обои не появились, попробуйте сбросить Collections, MercuryPoster или Videos в настройках."
    static var applyInfo = "Если обои не появились в PosterBoard, сбросьте Collections в настройках и попробуйте снова."
    static var imprtFailed = "Убедитесь, что выбран корректный файл обоев, и попробуйте снова."
}

struct PosterBoardView: View {
    @AppStorage("pbContainerHash") private var pbContainerHash = ""
    private var pbContainerPath: String {
        "/var/mobile/Containers/Data/Application/\(pbContainerHash)"
    }
    @AppStorage("tendiesArray") private var tendiesArray: [TendiesObject] = []
    @AppStorage("hasShownFirstRunMsg") private var hasShownFirstRunMsg = false
    
    @State private var showImporter = false
    let columns = Array(repeating: GridItem(.flexible()), count: device.userInterfaceIdiom == .pad ? 4 : 2)
    
    @EnvironmentObject private var mgr: ErosionManager
    
    private var versionLabel: String {
        let kind = AppInfo.isDebug ? "Debug" : "Релиз"
        return "Версия \(AppInfo.appVersion) (\(kind))"
    }
    
    private var selectedTendies: [TendiesObject] { tendiesArray.filter { $0.isOn } }
    
    var body: some View {
        List {
            Section {
                Button {
                    showImporter = true
                } label: {
                    ButtonLabel("Выбрать Tendies", symbol: "doc.fill")
                }
                .buttonStyle(RectangleButtonStyle())
                .listRowInsets(EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10))
            } header: {
                HeaderLabel(versionLabel, symbol: "info.circle.fill")
            }
            
            if tendiesArray.isEmpty {
                Section {
                    CompactAlert(title: "Нет импортированных tendies!", symbol: "exclamationmark.triangle.fill", text: PBMsg.noTendies)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
            } else {
                Section {
                    LazyVGrid(columns: columns) {
                        ForEach($tendiesArray) { $tendies in
                            tendiesTile($tendies)
                        }
                    }
                    .padding(.vertical, 4)
                    .foregroundStyle(Color(.label))
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                } header: {
                    HeaderLabel("Обои", symbol: "photo.on.rectangle")
                }
            }
            
            Section {
                if pbContainerHash.isEmpty {
                    Text("Получите хэш контейнера в настройках")
                } else {
                    Button("Применить выбранные") {
                        applyTapped()
                    }
                    .disabled(selectedTendies.isEmpty || !fm.fileExists(atPath: AppURL.pb.path))
                    Button("Очистить импорт") {
                        for object in tendiesArray {
                            let url = AppURL.pbFolders.appendingPathComponent(object.folderName)
                            try? fm.removeItem(at: url)
                        }
                        tendiesArray.removeAll()
                    }
                    .disabled(tendiesArray.isEmpty)
                    Button("Сбросить обои", role: .destructive) {
                        let _ = resetWallpapers(for: PBPath.wpKit)
                        let _ = resetWallpapers(for: PBPath.mercury)
                        let _ = resetWallpapers(for: PBPath.photos)
                    }
                    Button("Открыть PosterBoard") {
                        openApp(withBID: SysBID.poster)
                    }
                }
                Button("Респринг") {
                    mgr.shouldRespring = true
                }
            } header: {
                HeaderLabel("Действия", symbol: "hammer")
            }
        }
        .listStyle(.insetGrouped)
        .onAppear {
            DispatchQueue.global(qos: .userInitiated).async {
                doSetupStuff()
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item]) { result in
            let res = handleImport(result)
            if !res {
                Alertinator.shared.alert(title: "Не удалось импортировать .tendies!", body: PBMsg.imprtFailed)
            }
        }
    }
    
    @ViewBuilder
    private func tendiesTile(_ tendies: Binding<TendiesObject>) -> some View {
        Button {
            if !tendies.wrappedValue.isOn && selectedTendies.flatMap({ $0.descrNames }).count > 15 {
                Alertinator.shared.alert(title: "Достигнут лимит обоев!", body: PBMsg.tooManyTendies)
            } else {
                tendies.wrappedValue.isOn.toggle()
            }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: tendies.wrappedValue.targetDescr == .photos ? "play.rectangle" : "photo")
                    .imageScale(.large)
                    .foregroundStyle(Color.accentColor)
                VStack {
                    Text(tendies.wrappedValue.name)
                        .lineLimit(1)
                        .fontWeight(.medium)
                    Text("Обоев: \(tendies.wrappedValue.descrNames.count)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .padding()
            .padding(.vertical, 10)
            .background {
                if tendies.wrappedValue.targetDescr == .mercury {
                    VStack {
                        Text("M")
                            .font(.footnote)
                            .padding(6)
                            .background(Color.accentColor)
                            .clipShape(.circle)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .frame(maxHeight: .infinity)
                    .padding(12)
                }
            }
            .background {
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay {
                        if tendies.wrappedValue.isOn {
                            RoundedRectangle(cornerRadius: 18)
                                .strokeBorder(Color.accentColor, lineWidth: 2)
                        }
                    }
            }
            .contextMenu {
                Button {
                    let url = AppURL.pbFolders.appendingPathComponent(tendies.wrappedValue.folderName)
                    fsHandlers.openInFilesApp(url)
                } label: {
                    Label("Показать папку с данными", systemImage: "folder")
                }
                
                Button(role: .destructive) {
                    withAnimation {
                        let url = AppURL.pbFolders.appendingPathComponent(tendies.wrappedValue.folderName)
                        try? fm.removeItem(at: url)
                        let id = tendies.wrappedValue.id
                        tendiesArray.removeAll { $0.id == id }
                    }
                } label: {
                    Label("Удалить", systemImage: "trash")
                }
            }
        }
        .buttonStyle(.plain)
    }
    
    private func applyTapped() {
        if !hasShownFirstRunMsg {
            Alertinator.shared.alert(title: "Прежде чем начать...", body: PBMsg.applyInfo, actionLabel: "Продолжить", action: {
                hasShownFirstRunMsg = true
                proceedApply()
            })
        } else if selectedTendies.flatMap({ $0.descrNames }).count > 5 {
            Alertinator.shared.alert(title: "Прежде чем начать...", body: PBMsg.limitWarning, actionLabel: "Подтвердить", action: {
                proceedApply()
            })
        } else {
            proceedApply()
        }
    }
    
    @MainActor
    private func proceedApply() {
        let res = applyObjects(selectedTendies)
        if !res.0 {
            if res.1.contains("an item with the same name already exists") {
                Alertinator.shared.alert(title: "Не удалось применить обои!", body: "Некоторые из выбранных обоев уже добавлены.")
            } else {
                Alertinator.shared.alert(title: "Не удалось применить обои!", body: PBMsg.corruption)
            }
        } else {
            Haptic.shared.play(.soft)
            Alertinator.shared.alert(title: "Перезапустите PosterBoard, чтобы завершить применение!", body: PBMsg.finishApply, showCancel: false, actionLabel: "Продолжить", action: { openApp(withBID: SysBID.poster) })
        }
    }
    
    private func doSetupStuff() {
        if !fm.fileExists(atPath: AppURL.pb.path) {
            do {
                try fm.createDirIfNeeded(at: AppURL.pb)
                try fm.createDirIfNeeded(at: AppURL.pbFolders)
            } catch {
                Alertinator.shared.alert(title: "Не удалось настроить твики PosterBoard!", body: AppMsg.opFailed)
            }
        }
    }
    
    private func applyObjects(_ objects: [TendiesObject]) -> (Bool, String) {
        let descrTargets = Set(objects.map(\.targetDescr))
        for descrTarget in descrTargets {
            let target = "\(pbContainerPath)/\(descrTarget.path)"
            let res = wq.grantAccess(path: target)
            if !res.0 {
                print("(mg) failed to grant access at \(target): \(res.2)")
                return (false, res.2)
            }
        }
        
        for object in objects {
            let container = "\(pbContainerPath)/\(object.targetDescr.path)"
            for descr in object.descrNames {
                let descrURL = AppURL.pbFolders.appendingPathComponent(object.folderName).appendingPathComponent(descr)
                let target = object.targetDescr == .mercury ? URL(fileURLWithPath: container).appendingPathComponent(descrURL.lastPathComponent) : URL(fileURLWithPath: container).appendingPathComponent(UUID().uuidString)
                do {
                    try fm.copyItem(at: descrURL, to: target)
                } catch {
                    print("(mg) failed to copy descriptor (folder: \(object.folderName)): \(error.localizedDescription)")
                    return (false, error.localizedDescription)
                }
            }
        }
        return (true, "")
    }
    
    private func resetWallpapers(for item: PBPath) -> Bool {
        do {
            let target = URL(fileURLWithPath: "\(pbContainerPath)/\(item.path)")
            let contents = try fm.contentsOfDirectory(at: target, includingPropertiesForKeys: nil)
            
            for url in contents {
                try fm.removeItem(at: url)
            }
            return true
        } catch {
            print("(pb) failed to reset \(item.rawValue): \(error.localizedDescription)")
            return false
        }
    }
    
    private func handleImport(_ result: Result<URL, Error>) -> Bool {
        switch result {
        case .success(let fileURL):
            let stopAccess = fileURL.startAccessingSecurityScopedResource()
            defer {
                if stopAccess {
                    fileURL.stopAccessingSecurityScopedResource()
                }
            }
            if let tendies = pbHandler.makeObjectFromTendies(at: fileURL) {
                withAnimation {
                    tendiesArray.append(tendies)
                }
            }
            return true
        case .failure(let error):
            print("(pb) failed to import file: \(error.localizedDescription)")
            return false
        }
    }
}

