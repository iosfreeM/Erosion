//
//  KeypadView.swift
//  Erosion
//
//  Created by lunginspector on 8/28/26.
//

import SwiftUI

import PhotosUI

struct KeypadView: View {
    @StateObject private var kpMgr = KeypadManager.shared
    @AppStorage("mpContainerHash") private var mpContainerHash = ""
    private var mpContainerPath = {
        if let mpContainerHash = UserDefaults.standard.value(forKey: "mpContainerHash") as? String {
            return "/var/mobile/Containers/Data/Application/\(mpContainerHash)"
        }
        return ""
    }()
    let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)
    @State private var size: KPSize = KPSize.defSize
    @State private var showSizeAlert = false
    @State private var showMenu = false
    @State private var custW = 0
    @State private var custH = 0
    @State private var showFileImporter = false
    
    var body: some View {
        VStack {
            LazyVGrid(columns: columns, alignment: .center, spacing: 16) {
                ForEach($kpMgr.mpKeypad) { $item in
                    KeyItem(size: $size, kpID: item.kpID, imgData: $item.imgData)
                        .environmentObject(kpMgr)
                }
            }
            .safeAreaInset(edge: .top) {
                VStack(spacing: 2) {
                    Text("Размер клавиш")
                    Picker("", selection: $size) {
                        ForEach(KPSize.allCases, id: \.self) { kpSize in
                            Text(kpSize.label).tag(kpSize)
                        }
                    }
                    .pickerStyle(.segmented)
                    .alert("Какой размер клавиш вы хотите задать?", isPresented: $showSizeAlert) {
                        TextField("Ширина", value: $custW, format: .number)
                            .keyboardType(.numberPad)
                        TextField("Высота", value: $custH, format: .number)
                            .keyboardType(.numberPad)
                        Button("Отмена", role: .cancel) {
                            size = .defSize
                        }
                        Button("Задать") {
                            kpMgr.changeSizeOfKeypads(size: size, custW: custW, custH: custH)
                        }
                    }
                    .onChange(of: size) { _, newSize in
                        if newSize != KPSize.custom {
                            kpMgr.changeSizeOfKeypads(size: newSize)
                        } else {
                            showSizeAlert.toggle()
                        }
                    }
                    if size == .custom {
                        Text("\(custW)x\(custH)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(6)
                .background(Color(.systemBackground), in: .rect(cornerRadius: cornerRad.component))
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    let res = kpMgr.applyKeypadItems()
                    if res {
                        Alertinator.shared.alert(title: "Свои клавиши успешно применены!", body: KPMsg.applyComp, actionLabel: "Открыть Телефон", action: {
                            openApp(withBID: SysBID.phone)
                        })
                        Haptic.shared.play(.soft)
                    } else {
                        Alertinator.shared.alert(title: "Не удалось применить свои клавиши!", body: AppMsg.opFailed)
                    }
                } label: {
                    Image(systemName: "checkmark")
                }
                .buttonStyle(KeypadButtonStyle(isConfirm: true))
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 10)
            }
        }
        .navigationTitle(isPad() ? "" : "Темы набора номера")
        .frame(maxWidth: 325)
        .navigationBarTitleDisplayMode(.inline)
        .legacyMenu(isPresented: $showMenu, items: [
            LegacyMenuItem(title: "Маскировать клавиши", symbol: "circle") {
                kpMgr.maskKeysIntoCircle(size: size, custW: custW, custH: custH)
            },
            LegacyMenuItem(title: "Получить текущие клавиши", symbol: "goforward") {
                size = .defSize
                kpMgr.getCurrentKeypads()
            },
            LegacyMenuItem(title: "Открыть Телефон", symbol: "arrow.up.right.square") {
                openApp(withBID: SysBID.phone)
            },
            LegacyMenuItem(title: "Очистить клавиши", symbol: "xmark", dividerBefore: true) {
                size = .defSize
                kpMgr.clearKeypads()
            },
            LegacyMenuItem(title: "Сбросить клавиши", symbol: "trash", isDestructive: true) {
                Alertinator.shared.alert(title: "Точно сбросить клавиши?", body: KPMsg.resetWarn, actionLabel: "Подтвердить", action: {
                    let res = kpMgr.resetKeypadItems()
                    if res {
                        kpMgr.mpKeypad = emptyKeypadArray
                        kpMgr.getCurrentKeypads()
                        Alertinator.shared.alert(title: "Клавиши набора номера успешно сброшены!", body: KPMsg.applyComp)
                    } else {
                        Alertinator.shared.alert(title: "Не удалось сбросить клавиши набора номера!", body: AppMsg.opFailed)
                    }
                })
            }
        ])
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                LegacyMenuButton(isPresented: $showMenu)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Импорт") {
                    showFileImporter = true
                }
            }
        }
        .onAppear {
            if !fm.isReadableFile(atPath: mpContainerPath) {
                let _ = wq.grantAccess(path: mpContainerPath)
            }
            kpMgr.getCurrentKeypads(size: size, saveOgData: true)
        }
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.item]) { result in
            handleImport(result)
        }
    }
    
    private struct KeyItem: View {
        @EnvironmentObject private var kpMgr: KeypadManager
        @Binding var size: KPSize
        @State var kpID: KeypadID
        @Binding var imgData: Data
        @State private var showPicker = false
        
        var body: some View {
            Button {
                showPicker = true
            } label: {
                if let img = UIImage(data: imgData) {
                    let denoVal: Float = isPad() ? 2.1 : 3.0
                    Image(uiImage: img)
                        .resizable()
                        .frame(width: CGFloat(Float(img.size.width)/denoVal), height: CGFloat(Float(img.size.height)/denoVal))
                        .background {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 78, height: 78)
                        }
                } else {
                    Image(systemName: "plus")
                        .font(.system(size: 24))
                        .frame(width: 78, height: 78)
                        .foregroundStyle(Color(.label))
                        .fontWeight(.medium)
                        .background(.ultraThinMaterial, in: .circle)
                }
            }
            .frame(width: 80, height: 80)
            .sheet(isPresented: $showPicker) {
                ImagePickerView() { data in
                    imgData = data
                    guard let img = UIImage(data: imgData) else { return }
                    let imgData = {
                        switch size {
                        case .defSize: return kpMgr.resizeAndRet(withData: data, isDefault: true)
                        case .custom: return kpMgr.resizeAndRet(withData: data, customSize: CGSize(width: Int(img.size.width), height: Int(img.size.height)))
                        default: return kpMgr.resizeAndRet(withData: data, newSize: size.float)
                        }
                    }()
                    kpMgr.updateKeypadItem(forID: kpID, withData: imgData, ogData: imgData)
                }
            }
        }
    }
    
    // MARK: handle import
    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let fileURL):
            do {
                let stopAccess = fileURL.startAccessingSecurityScopedResource()
                defer {
                    if stopAccess {
                        fileURL.stopAccessingSecurityScopedResource()
                    }
                }
                let res = kpMgr.importTheme(fromURL: fileURL)
                if res {
                    Haptic.shared.play(.soft)
                } else {
                    throw "failed to import theme!"
                }
            } catch {
                print("(kp) failed to import theme: \(error.localizedDescription)")
                Alertinator.shared.alert(title: "Не удалось импортировать файл!", body: AppMsg.opFailed)
            }
        case .failure(let error):
            print("(kp) failed to import file: \(error.localizedDescription)")
            Alertinator.shared.alert(title: "Не удалось импортировать файл!", body: "\(error.localizedDescription)")
        }
    }
    
}

// MARK: UI
struct KeypadButtonStyle: ButtonStyle {
    var isConfirm = false
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 24))
            .frame(width: 75, height: 75)
            .foregroundStyle(Color(.label))
            .fontWeight(.medium)
            .background(isConfirm ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Material.ultraThinMaterial), in: .circle)
    }
}
