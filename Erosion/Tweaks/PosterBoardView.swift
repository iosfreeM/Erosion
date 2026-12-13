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
    private var pbContainerPath = {
        if let pbContainerHash = UserDefaults.standard.value(forKey: "pbContainerHash") as? String {
            return "/var/mobile/Containers/Data/Application/\(pbContainerHash)"
        }
        return ""
    }()
    @AppStorage("tendiesArray") private var tendiesArray: [TendiesObject] = []
    @AppStorage("hasShownFirstRunMsg") private var hasShownFirstRunMsg = false
    
    @State private var showImporter = false
    let columns = Array(repeating: GridItem(.flexible()), count: device.userInterfaceIdiom == .pad ? 4 : 2)
    
    var body: some View {
        Group {
            ScrollView {
                if tendiesArray.isEmpty {
                    Button {
                        showImporter = true
                    } label: {
                        VStack(alignment: .leading) {
                            CompactAlert(title: "Нет импортированных tendies!", symbol: "exclamationmark.triangle.fill", text: PBMsg.noTendies)
                                .padding(.horizontal, 15)
                        }
                        .frame(alignment: .leading)
                        .multilineTextAlignment(.leading)
                    }
                }
                LazyVGrid(columns: columns) {
                    ForEach($tendiesArray) { $tendies in
                        Button {
                            if !tendies.isOn && tendiesArray.filter({ $0.isOn }).flatMap({ $0.descrNames }).count > 15 {
                                Alertinator.shared.alert(title: "Достигнут лимит обоев!", body: PBMsg.tooManyTendies)
                            } else {
                                tendies.isOn.toggle()
                            }
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: tendies.targetDescr == .photos ? "play.rectangle" : "photo")
                                    .imageScale(.large)
                                    .foregroundStyle(Color.accentColor)
                                VStack {
                                    Text(tendies.name)
                                        .lineLimit(1)
                                        .fontWeight(.medium)
                                    Text("Обоев: \(tendies.descrNames.count)")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding()
                            .padding(.vertical, 10)
                            .background {
                                if tendies.targetDescr == .mercury {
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
                                RoundedRectangle(cornerRadius: 26)
                                    .fill(Color(.secondarySystemBackground))
                                    .overlay {
                                        if tendies.isOn {
                                            RoundedRectangle(cornerRadius: 26)
                                                .fill(Color.clear)
                                                .strokeBorder(lineWidth: 2)
                                                .foregroundStyle(Color.accentColor)
                                        }
                                    }
                            }
                            .contextMenu {
                                Button {
                                    let url = AppURL.pbFolders.appendingPathComponent(tendies.folderName)
                                    fsHandlers.openInFilesApp(url)
                                } label: {
                                    Label("Показать папку с данными", systemImage: "folder")
                                }
                                
                                Button(role: .destructive) {
                                    withAnimation {
                                        let url = AppURL.pbFolders.appendingPathComponent(tendies.folderName)
                                        try? fm.removeItem(at: url)
                                        tendiesArray.removeAll { $0.id == tendies.id }
                                    }
                                } label: {
                                    Label("Удалить", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 15)
                .foregroundStyle(Color(.label))
            }
        }
        .navigationTitle("Обои")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            DispatchQueue.global(qos: .userInitiated).async {
                doSetupStuff()
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack {
                Button {
                    showImporter = true
                } label: {
                    ButtonLabel("Импорт .tendies", symbol: "arrow.down.doc")
                }
            }
            .buttonStyle(ActionButtonStyle())
            .frame(maxWidth: .infinity)
            .padding(device.userInterfaceIdiom == .pad ? 0 : 15)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        for object in tendiesArray {
                            let url = AppURL.pbFolders.appendingPathComponent(object.folderName)
                            try? fm.removeItem(at: url)
                        }
                        tendiesArray.removeAll()
                    } label: {
                        Label("Очистить импорт", systemImage: "xmark")
                    }
                    Button(role: .destructive) {
                        let _ = resetWallpapers(for: PBPath.wpKit)
                        let _ = resetWallpapers(for: PBPath.mercury)
                        let _ = resetWallpapers(for: PBPath.photos)
                    } label: {
                        Label("Сбросить обои", systemImage: "trash")
                    }
                    Divider()
                    Button {
                        openApp(withBID: SysBID.poster)
                    } label: {
                        Label("Открыть PosterBoard", systemImage: "arrow.up.right.square")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
            }
            
            ToolbarItem(placement: .topBarTrailing) {
                Button("Применить", role: .adaptiveConfirm) {
                    if !hasShownFirstRunMsg {
                        Alertinator.shared.alert(title: "Прежде чем начать...", body: PBMsg.applyInfo, actionLabel: "Продолжить", action: {
                            hasShownFirstRunMsg = true
                            proceed()
                        })
                    } else if tendiesArray.filter({ $0.isOn }).flatMap({ $0.descrNames }).count > 5 {
                        Alertinator.shared.alert(title: "Прежде чем начать...", body: PBMsg.limitWarning, actionLabel: "Подтвердить", action: {
                            proceed()
                        })
                    } else {
                        proceed()
                    }
                    
                    @MainActor
                    func proceed() {
                        let res = applyObjects(tendiesArray.filter { $0.isOn })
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
                }
                .disabled(tendiesArray.filter({ $0.isOn }).isEmpty)
                .disabled(!fm.fileExists(atPath: AppURL.pb.path))
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item]) { result in
            let res = handleImport(result)
            if !res {
                Alertinator.shared.alert(title: "Не удалось импортировать .tendies!", body: PBMsg.imprtFailed)
            }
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

