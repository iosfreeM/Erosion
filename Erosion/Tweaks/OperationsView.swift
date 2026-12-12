//
//  OperationsView.swift
//  Erosion
//
//  Created by lunginspector on 8/17/26.
//

import SwiftUI
import UniformTypeIdentifiers


struct OperationsView: View {
    @State private var path = ""
    @State private var isAcc = false
    @State private var showImporter = false
    
    @State private var imprtName = ""
    @State private var imprtData = Data()
    
    var body: some View {
        List {
            Section {
                TextField("Путь", text: $path)
                    .disabled(isAcc)
                HStack {
                    Button("Получить доступ") {
                        let res = wq.grantAccess(path: path)
                        if !res.0 {
                            Alertinator.shared.alert(title: "Не удалось получить доступ к \(path)!", body: "\(res.1): \(res.2)")
                        } else {
                            isAcc = true
                        }
                    }
                    .disabled(isAcc)
                    if isAcc {
                        Spacer()
                        HStack {
                            Image(systemName: "checkmark")
                            Text("Доступ получен")
                        }
                        .foregroundStyle(.green)
                    }
                }
                if isAcc {
                    Button("Сменить путь", role: .destructive) {
                        isAcc = false
                        imprtName = ""
                        imprtData = Data()
                    }
                    
                    Button("Экспорт файла") {
                        presentShareSheet(with: URL(fileURLWithPath: path))
                    }
                }
            } header: {
                HeaderLabel("Цель", symbol: "dot.scope")
            }
            
            Section {
                HStack {
                    Button("Импорт файла") {
                        showImporter = true
                    }
                    .disabled(!imprtData.isEmpty)
                    if !imprtName.isEmpty {
                        Spacer()
                        Text(imprtName)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
                
                Button("Перезаписать файл") {
                    do {
                        let targetURL = URL(fileURLWithPath: path)
                        try imprtData.write(to: targetURL)
                        print("(ov) successfully overwrote file: \(targetURL.path) (\(imprtData.count))")
                        Haptic.shared.play(.soft)
                    } catch {
                        print("(ov) failed to overwrite: \(error.localizedDescription)")
                        Alertinator.shared.alert(title: "Не удалось перезаписать файл!", body: "Убедитесь, что пути указаны верно и у вас есть доступ. Подробности смотрите в журнале ошибок.")
                    }
                }
                .disabled(imprtData.isEmpty)
                
                Button("Переместить файл") {
                    do {
                        let targetURL = URL(fileURLWithPath: path)
                        try imprtData.write(to: targetURL)
                        print("(ov) successfully moved file: \(imprtName) -> \(targetURL.path)")
                        Haptic.shared.play(.soft)
                    } catch {
                        print("(ov) failed to move: \(error.localizedDescription)")
                        Alertinator.shared.alert(title: "Не удалось переместить файл!", body: "Убедитесь, что пути указаны верно и у вас есть доступ. Подробности смотрите в журнале ошибок.")
                    }
                }
                .disabled(imprtData.isEmpty)
                
                Button("Удалить файл", role: .destructive) {
                    do {
                        let targetURL = URL(fileURLWithPath: path)
                        try fm.removeItem(at: targetURL)
                        print("(ov) successfully deleted file: \(targetURL.path)")
                        Haptic.shared.play(.heavy)
                    } catch {
                        print("(ov) failed to delete: \(error.localizedDescription)")
                        Alertinator.shared.alert(title: "Не удалось удалить файл!", body: "Убедитесь, что пути указаны верно и у вас есть доступ. Подробности смотрите в журнале ошибок.")
                    }
                }
                .disabled(imprtData.isEmpty)
            } header: {
                HeaderLabel("Операции", symbol: "wrench.and.screwdriver")
            }
        }
        .navigationTitle("Операции с файлами")
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item]) { result in
            handleImport(result)
        }
    }
    
    func handleImport(_ res: Result<URL, Error>) {
        switch res {
        case .success(let recURL):
            do {
                let stopAccess = recURL.startAccessingSecurityScopedResource()
                defer {
                    if stopAccess {
                        recURL.stopAccessingSecurityScopedResource()
                    }
                }
                
                imprtData = try Data(contentsOf: recURL)
                imprtName = recURL.lastPathComponent
            } catch {
                print("(ov) failed to import file: \(error.localizedDescription)")
                Alertinator.shared.alert(title: "Не удалось импортировать файл!", body: "Файл, вероятно, недействителен, повреждён или недоступен. Попробуйте другой файл для перезаписи.")
            }
        case .failure(let error):
            print("(ov) failed to import file: \(error.localizedDescription)")
            Alertinator.shared.alert(title: "Не удалось импортировать файл!", body: "Файл, вероятно, недействителен, повреждён или недоступен. Попробуйте другой файл для перезаписи.")
        }
    }
}
