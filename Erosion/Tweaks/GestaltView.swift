//
//  GestaltView.swift
//  Erosion
//
//  Created by lunginspector on 8/14/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct GestaltView: View {
    @EnvironmentObject private var mgr: ErosionManager
    @StateObject private var store = GestaltStore.shared
    @AppStorage("mgOverrideGates") private var mgOverrideGates = false
    @AppStorage("mgWriteAtomically") private var mgWriteAtomically = true
    @AppStorage("mgWriteAltMethod") private var mgWriteAltMethod = false
    @AppStorage("autoRespring") var autoRespring = false
    @AppStorage("hasShownSheet") private var hasShownSheet = false
    @Environment(\.dismiss) private var dismiss
    
    @State private var mgSubtype = 0
    @State private var mgOgSubtype = 0
    @State private var mgOgDeviceName = ""
    @State private var mgEnableDeviceName = false
    @AppStorage("mgDeviceName") private var mgDeviceName = ""
    @AppStorage("ogMachineName") private var ogMachineName = ""
    @AppStorage("showRegionTweak") private var showRegionTweak = false
    @AppStorage("showCustomKeys") private var showCustomKeys = false
    @AppStorage("mgCustKeyArray") var customKeys: [MGCustomKey] = []
    @State private var mgProductType = ""
    
    @State private var showInfoSheet = false
    @State private var showMenu = false
    @State private var showCustomKeysNav = false
    @State private var showGestaltSettingsNav = false
    @State private var idiotButtonTimerComplete = false
    
    private var subtypeOptions: [LegacyPickerOption<Int>] {
        var o = [LegacyPickerOption(label: "Оригинал (\(mgOgSubtype))", value: mgOgSubtype)]
        if isDynamIslandHD() && doubleSysVrs() < 19.0 {
            o.append(LegacyPickerOption(label: "Отключить Dynamic Island", value: 2436))
        }
        o.append(LegacyPickerOption(label: "iPhone 14 Pro", value: 2436))
        o.append(LegacyPickerOption(label: "iPhone 14 Pro Max", value: 2796))
        o.append(LegacyPickerOption(label: "iPhone 15 Pro Max", value: 2976))
        if doubleSysVrs() >= 18.0 {
            o.append(LegacyPickerOption(label: "iPhone 16 Pro", value: 2622))
            o.append(LegacyPickerOption(label: "iPhone 16 Pro Max", value: 2868))
        }
        if doubleSysVrs() >= 26.0 {
            o.append(LegacyPickerOption(label: "iPhone Air", value: 2736))
        }
        if doubleSysVrs() >= 27.0 {
            o.append(LegacyPickerOption(label: "iPhone 18 Pro Max", value: 2670))
        }
        if isHomeButtonHD() {
            o.append(LegacyPickerOption(label: "Жесты iPhone X", value: 2436))
        }
        return o
    }
    
    private var productOptions: [LegacyPickerOption<String>] {
        var o = [LegacyPickerOption(label: "По умолчанию", value: ogMachineName)]
        func add(_ label: String, _ value: String) { o.append(LegacyPickerOption(label: label, value: value)) }
        if ogMachineName.contains("Pad") {
            if doubleSysVrs() >= 17.4 {
                add("iPad Pro 11-inch (M4)", "iPad16,3")
                add("iPad Pro 11-inch (M4, Cellular)", "iPad16,4")
            }
            add("iPad Pro 11-inch (4th Gen)", "iPad14,3")
            add("iPad Pro 11-inch (4th Gen, Cellular)", "iPad14,4")
        } else {
            add("iPhone 15 Pro", "iPhone16,1")
            add("iPhone 15 Pro Max", "iPhone16,2")
            if doubleSysVrs() >= 18.0 {
                add("iPhone 16", "iPhone17,3")
                add("iPhone 16 Plus", "iPhone17,4")
                add("iPhone 16 Pro", "iPhone17,1")
                add("iPhone 16 Pro Max", "iPhone17,2")
            }
            if doubleSysVrs() >= 19.0 {
                add("iPhone 17", "iPhone18,3")
                add("iPhone 17 Pro", "iPhone18,1")
                add("iPhone 17 Pro Max", "iPhone18,2")
                add("iPhone Air", "iPhone18,4")
            }
            if doubleSysVrs() >= 27.0 {
                add("iPhone 18 Pro", "iPhone19,2")
                add("iPhone 18 Pro Max", "iPhone19,3")
                add("iPhone Duo", "iPhone19,4")
            }
        }
        return o
    }
    
    private var legacyMenuItems: [LegacyMenuItem] {
        var items: [LegacyMenuItem] = [
            LegacyMenuItem(title: "Откатить твики", symbol: "xmark") {
                mgRevert()
            },
            LegacyMenuItem(title: "Сбросить Gestalt", symbol: "trash", isDestructive: true) {
                Alertinator.shared.alert(title: "Точно сбросить MobileGestalt?", body: MGMsg.mgReset, actionLabel: "Подтвердить", action: {
                    do {
                        try fm.removeItem(at: MGURL.savedGestaltURL)
                        try fm.removeItem(at: MGURL.fsGestaltURL)
                        store.mgCurrentDict = NSMutableDictionary()
                        Alertinator.shared.alert(title: "MobileGestalt успешно сброшен!", body: MGMsg.mgResetComp, showCancel: false, actionLabel: "Выйти из приложения", action: { exitinator() })
                    } catch {
                        print("(mg) failed to reset mobilegestalt: \(error.localizedDescription)")
                        Alertinator.shared.alert(title: "Не удалось сбросить MobileGestalt!", body: AppMsg.opFailed)
                    }
                })
            }
        ]
        if showCustomKeys {
            items.append(LegacyMenuItem(title: "Свои ключи", symbol: "pencil", dividerBefore: true) {
                showCustomKeysNav = true
            })
        }
        items.append(LegacyMenuItem(title: "Настройки", symbol: "gear", dividerBefore: !showCustomKeys) {
            showGestaltSettingsNav = true
        })
        return items
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        LegacyPicker(title: "Подтип", selection: $mgSubtype, options: subtypeOptions)
                        Spacer()
                        Button {
                            Alertinator.shared.alert(title: "О подтипе", body: MGMsg.subtype)
                        } label: {
                            Image(systemName: "info.circle")
                                .frame(width: 24, height: 22)
                        }
                        .buttonStyle(.plain)
                    }
                    Toggle("Своё имя устройства", isOn: $mgEnableDeviceName)
                    if mgEnableDeviceName {
                        TextField("Имя устройства", text: $mgDeviceName)
                    }
                } header: {
                    HeaderLabel("Оформление экрана", symbol: "paintbrush.pointed")
                }
                
                if !isDynamIslandHD() || !isAODHD() || !isBootChimeHD() || !isChargeLimitHD() || mgOverrideGates {
                    Section {
                        if !isDynamIslandHD() || mgOverrideGates {
                            PlainToggle("Включить Dynamic Island", minVrs: 19.0, isOn: store.mgKeyBinding([MGKey.island]))
                        }
                        if !isAODHD() || mgOverrideGates {
                            PlainToggle("Включить AOD", minVrs: 18.0, isOn: store.mgKeyBinding([MGKey.AOD, MGKey.AOTime]))
                            if store.isEnabled([MGKey.AOD]) {
                                PlainToggle("Включить AOD Vibrancy", minVrs: 18.0, isOn: store.mgKeyBinding([MGKey.AODVibrancy]))
                            }
                        }
                        if !isBootChimeHD() || mgOverrideGates {
                            PlainToggle("Включить лимит зарядки", minVrs: 17.0, isOn: store.mgKeyBinding([MGKey.chargeLim]))
                        }
                        if !isChargeLimitHD() || mgOverrideGates {
                            PlainToggle("Включить звук загрузки", isOn: store.mgKeyBinding([MGKey.bootChime]))
                        }
                    } header: {
                        HeaderLabel("Функции устройства", symbol: "gearshape")
                    }
                }
                
                Section {
                    PlainToggle("Включить Internal Install", infoType: .info, infoMessage: MGMsg.intInstall, isOn: store.mgKeyBinding([MGKey.intInstall]))
                    PlainToggle("Включить Internal Storage", infoType: .info, infoMessage: MGMsg.intStorage, isOn: store.mgKeyBinding([MGKey.intStorage]))
                } header: {
                    HeaderLabel("Внутренние", symbol: "ant")
                }
                .disabled(store.isEnabled([MGKey.appIntell]))
                
                Section {
                    PlainToggle("Включить SRD UI", minVrs: 26.0, isOn: store.mgKeyBinding([MGKey.srd]))
                    if showRegionTweak {
                        PlainToggle("Отключить региональные ограничения", isOn: store.mgRegionRestrictionsBinding())
                    }
                    if !isAppleIntellHD() || mgOverrideGates {
                        PlainToggle("Включить Apple Intelligence", minVrs: 18.1, isOn: store.mgKeyBinding([MGKey.appIntell]))
                            .onChange(of: store.mgKeyBinding([MGKey.appIntell]).wrappedValue) { (oldVal, newVal) in
                                if newVal {
                                    store.mgPullKeys([MGKey.intStorage, MGKey.intInstall])
                                }
                            }
                    }
                    HStack(spacing: 10) {
                        LegacyPicker(title: "Подмена модели", selection: $mgProductType, options: productOptions)
                        Button {
                            Alertinator.shared.alert(title: "О подмене устройства", body: isAppleIntellHD() ? MGMsg.spoofUseless : MGMsg.spoofAI)
                        } label: {
                            Image(systemName: "info.circle")
                                .frame(width: 24, height: 22)
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    HeaderLabel("Доступность функций", symbol: "flag")
                }
                
                Section {
                    if !isCrashDectHD() || mgOverrideGates {
                        PlainToggle("Обнаружение аварий", isOn: store.mgKeyBinding([MGKey.crashDet]))
                    }
                    if !isPWMHD() || mgOverrideGates {
                        PlainToggle("Широтно-импульсная модуляция", minVrs: 19.0, isOn: store.mgKeyBinding([MGKey.pwm]))
                    }
                    if ogMachineName.contains("iPhone") || mgOverrideGates {
                        PlainToggle("Apple Pencil", isOn: store.mgKeyBinding([MGKey.appPencil]))
                    }
                    if !isCamControlHD() || mgOverrideGates {
                        PlainToggle("Кнопка камеры", minVrs: 18.0, isOn: store.mgKeyBinding([MGKey.camButton, MGKey.grapPefr]))
                    }
                    if !isActionButtonHD() || mgOverrideGates {
                        PlainToggle("Кнопка действия", minVrs: 17.0, isOn: store.mgKeyBinding([MGKey.actButton]))
                    }
                    if isHomeButtonHD() || mgOverrideGates {
                        PlainToggle("Пробуждение касанием", isOn: store.mgKeyBinding([MGKey.tapToWake]))
                    }
                } header: {
                    HeaderLabel("Пакеты настроек", symbol: "gear")
                }
                
                Section {
                    if machineName().contains("iPad") || mgOverrideGates {
                        PlainToggle("Включить Stage Manager", isOn: store.mgKeyBinding([MGKey.stageMgr]))
                    }
                    if store.strVal(forKey: MGKey.deviceClass) == "iPhone" || mgOverrideGates {
                        PlainToggle("Включить интерфейс iPadOS", infoType: .warning, infoMessage: MGMsg.ipadOS, isOn: store.mgTrollPadBinding())
                    }
                } header: {
                    HeaderLabel("iPadOS", symbol: "ipad")
                }
            }
            .navigationTitle("MobileGestalt")
            .navigationBarTitleDisplayMode(.inline)
            .legacyMenu(isPresented: $showMenu, items: legacyMenuItems)
            .navigationDestination(isPresented: $showCustomKeysNav) {
                CustomKeyView()
            }
            .navigationDestination(isPresented: $showGestaltSettingsNav) {
                        List {
                            Section {
                                Toggle("Сохранять после перезагрузки", isOn: $mgWriteAtomically)
                                if mgWriteAtomically {
                                    Toggle("Альтернативный метод", isOn: $mgWriteAltMethod)
                                }
                                Button("Сбросить сохранённый Gestalt", role: .destructive) {
                                    Alertinator.shared.alert(title: "Внимание!", body: MGMsg.mgResetSavWarn, action: {
                                        try? fm.removeItem(at: MGURL.savedGestaltURL)
                                        let _ = mgLoadData()
                                    })
                                }
                            } header: {
                                HeaderLabel("Данные", symbol: "loupe")
                            }
                        
                            Section {
                                Button("Экспорт текущего Gestalt") {
                                    presentShareSheet(with: MGURL.fsGestaltURL)
                                }
                                Button("Экспорт оригинального Gestalt") {
                                    presentShareSheet(with: MGURL.savedGestaltURL)
                                }
                            }
                        
                            Section {
                                PlainToggle("Показать скрытые твики", infoType: .warning, infoMessage: MGMsg.hidTweakWarn, isOn: $mgOverrideGates)
                                Toggle("Показать свои ключи", isOn: $showCustomKeys)
                            }
                        }
                .navigationTitle("Настройки Gestalt")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    LegacyMenuButton(isPresented: $showMenu)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Применить", role: .adaptiveConfirm) {
                        if !hasShownSheet {
                            showInfoSheet = true
                        } else {
                            mgApply()
                        }
                    }
                }
            }
            .sheet(isPresented: $showInfoSheet) {
                NavigationStack {
                    VStack {
                        InfoSheet(title: "Прежде чем начать...") {
                            InfoSheetCell(title: "Важное предупреждение!", symbol: "exclamationmark.triangle.fill", context: MGMsg.support)
                                .modifier(SectionPlatter())
                            InfoSheetCell(title: "Apple Intelligence (классический)", symbol: "apple.intelligence", context: MGMsg.spoofAI)
                            InfoSheetCell(title: "Интерфейс iPadOS", symbol: "ipad", context: MGMsg.ipadOS)
                            InfoSheetCell(title: "Региональные ограничения", symbol: "map", context: MGMsg.region)
                        } button: {
                            Button("Применить") {
                                showInfoSheet = false
                                hasShownSheet = true
                                idiotButtonTimerComplete = false
                                mgApply(isFromSheet: true)
                            }
                            .buttonStyle(ConfirmButtonStyle())
                            .padding(.horizontal, 30)
                            .padding(.bottom, device.userInterfaceIdiom == .pad ? 25 : 0)
                            .disabled(!idiotButtonTimerComplete)
                        }
                    }
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                            idiotButtonTimerComplete = true
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Отмена") {
                                showInfoSheet = false
                                idiotButtonTimerComplete = false
                            }
                        }
                    }
                }
            }
            .onAppear {
                store.mgCurrentDict = mgLoadData()
                let isWritable = fm.isWritableFile(atPath: MGURL.fsGestaltURL.path)
                if !isWritable {
                    let res = wq.grantAccess(path: MGURL.fsGestaltURL.deletingLastPathComponent().path)
                    if !res.0 {
                        Alertinator.shared.alert(title: "Не удалось получить доступ на запись к MobileGestalt!", body: "Твики НЕ применятся. Попробуйте перезапустить приложение.")
                    }
                }
            }
        }
    }
    
    private func mgLoadData() -> NSMutableDictionary {
        do {
            let mgData = try Data(contentsOf: MGURL.fsGestaltURL)
            if !fm.fileExists(atPath: MGURL.savedGestaltURL.path) {
                try mgData.write(to: MGURL.savedGestaltURL)
                if let locale = Locale.current.region?.identifier {
                    showRegionTweak = locale != "US"
                }
            }
            
            if let ogDict = NSDictionary(contentsOf: MGURL.savedGestaltURL),
               let ogCacheExtra = ogDict["CacheExtra"] as? NSDictionary,
               let ogArtwork = ogCacheExtra[MGKey.artwork] as? NSDictionary {
                mgOgSubtype = ogArtwork["ArtworkDeviceSubType"] as? Int ?? 0
                mgOgDeviceName = ogArtwork["ArtworkDeviceProductDescription"] as? String ?? ""
            } else {
                throw "failed to get information from mobilegestalt"
            }
            
            guard let currentDict = NSMutableDictionary(contentsOf: MGURL.fsGestaltURL) else {
                throw "failed to get nsmutabledictionary from mobilegestalt"
            }
            
            if let cacheExtra = currentDict["CacheExtra"] as? NSDictionary,
               let artwork = cacheExtra[MGKey.artwork] as? NSDictionary {
                mgSubtype = artwork["ArtworkDeviceSubType"] as? Int ?? 0
                mgDeviceName = artwork["ArtworkDeviceProductDescription"] as? String ?? ""
                if mgDeviceName != mgOgDeviceName {
                    mgEnableDeviceName = true
                }
                mgProductType = cacheExtra[MGKey.prodType] as? String ?? machineName()
            }
            
            return currentDict
        } catch {
            print("(mg) failed to get mobilegestalt: \(error.localizedDescription)")
            Haptic.shared.play(.heavy)
            Alertinator.shared.alert(title: "Не удалось получить MobileGestalt!", body: "Твики не будут работать корректно. Пожалуйста, покиньте эту страницу.", showCancel: false, actionLabel: "Выйти", action: { dismiss() })
        }
        
        return [:]
    }
    
    private func mgApply(isFromSheet: Bool = false) {
        do {
            let mgDictToApply = store.mgCurrentDict
            
            if let cacheExtra = mgDictToApply["CacheExtra"] as? NSMutableDictionary,
               let artwork = cacheExtra[MGKey.artwork] as? NSMutableDictionary {
                artwork["ArtworkDeviceSubType"] = mgSubtype
                if mgEnableDeviceName {
                    artwork["ArtworkDeviceProductDescription"] = mgDeviceName
                }
                cacheExtra[MGKey.prodType] = mgProductType
                for item in customKeys {
                    if item.isOn {
                        cacheExtra[item.key] = item.value
                    } else {
                        cacheExtra.removeObject(forKey: item.key)
                    }
                }
            } else {
                throw "failed to write keys to mobilegestalt!"
            }
            
            let data = try PropertyListSerialization.data(fromPropertyList: mgDictToApply, format: .binary, options: 0)
            let res = mgWrite(data)
            
            if res {
                print("[*] successfully overwrote mobilegestalt!")
                Haptic.shared.play(.soft)
                if autoRespring || isFromSheet {
                    mgr.shouldRespring = true
                } else {
                    Alertinator.shared.alert(title: "Твики MobileGestalt успешно применены!", body: AppMsg.applied + (store.isEnabled([MGKey.appIntell]) ? " Чтобы пользоваться Apple Intelligence, нужно перезагрузить устройство." : ""), actionLabel: "Респринг", action: { mgr.shouldRespring = true })
                }
            } else {
                throw "overwrite failed!"
            }
        } catch {
            print("(mg) failed to apply mobilegestalt: \(error.localizedDescription)")
            Alertinator.shared.alert(title: "Не удалось применить MobileGestalt!", body: "Ошибка: \(error.localizedDescription)")
        }
    }
    
    private func mgRevert() {
        do {
            guard let mgDictToApply = NSMutableDictionary(contentsOf: MGURL.savedGestaltURL) else {
                throw "failed to get mobilegestalt dict!"
            }
            
            let data = try PropertyListSerialization.data(fromPropertyList: mgDictToApply, format: .binary, options: 0)
            let res = mgWrite(data)
            
            if res {
                print("[*] successfully overwrote mobilegestalt!")
                Haptic.shared.play(.soft)
                if let dict = NSMutableDictionary(contentsOf: MGURL.savedGestaltURL) {
                    store.mgCurrentDict = dict
                }
                Alertinator.shared.alert(title: "Твики MobileGestalt успешно откачены!", body: MGMsg.revertComp)
            } else {
                throw "overwrite failed!"
            }
        } catch {
            print("(mg) failed to revert mobilegestalt: \(error.localizedDescription)")
            Alertinator.shared.alert(title: "Не удалось откатить MobileGestalt!", body: AppMsg.opFailed)
        }
    }
}

#Preview {
    ContentView()
}
