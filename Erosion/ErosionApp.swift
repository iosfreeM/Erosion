//
//  ErosionApp.swift
//  Erosion
//
//  Created by lunginspector on 8/14/26.
//

import SwiftUI
import Combine
import UniformTypeIdentifiers

let device = UIDevice.current
let fm = FileManager.default
var pipe = Pipe()
var sema = DispatchSemaphore(value: 0)

@main
struct ErosionApp: App {
    @StateObject private var mgr = ErosionManager.shared
    @State private var currentTab = 0
    @Environment(\.openURL) var openURL
    
    init() {
        setvbuf(stdout, nil, _IONBF, 0)
        dup2(pipe.fileHandleForWriting.fileDescriptor, STDOUT_FILENO)
        
        // fix file picker
        let fixMethod = class_getInstanceMethod(UIDocumentPickerViewController.self, #selector(UIDocumentPickerViewController.fix_init(forOpeningContentTypes:asCopy:)))!
        let origMethod = class_getInstanceMethod(UIDocumentPickerViewController.self, #selector(UIDocumentPickerViewController.init(forOpeningContentTypes:asCopy:)))!
        method_exchangeImplementations(origMethod, fixMethod)
    }
    
    @State private var columnVis: NavigationSplitViewVisibility = .all
    @State private var preferredCompCol: NavigationSplitViewColumn = .detail
    
    var body: some Scene {
        WindowGroup {
            Group {
                if UIDevice.current.userInterfaceIdiom == .pad {
                    NavigationSplitView(columnVisibility: $columnVis, preferredCompactColumn: $preferredCompCol) {
                        ContentView()
                            .scrollContentBackground(.hidden)
                            .background(Color(.secondarySystemBackground).opacity(0.1))
                            .navigationSplitViewColumnWidth(385)
                    } detail: {
                        TabView(selection: $currentTab) {
                            TweaksView()
                                .tabItem {
                                    Label("Твики", systemImage: "wrench.and.screwdriver")
                                }
                                .id(0)
                        }
                        .toolbar(.hidden)
                    }
                } else {
                    TabView {
                        ContentView()
                            .tabItem {
                                Label("Главная", systemImage: "house")
                            }
                            .id(0)
                        TweaksView()
                            .tabItem {
                                Label("Твики", systemImage: "wrench.and.screwdriver")
                            }
                            .id(1)
                    }
                }
            }
            .environmentObject(mgr)
            .onAppear {
                pipe.fileHandleForReading.readabilityHandler = { fh in
                    let data = fh.availableData
                    
                    if data.isEmpty {
                        fh.readabilityHandler = nil
                        sema.signal()
                        return
                    }
                    
                    guard let text = String(data: data, encoding: .utf8) else {
                        return
                    }
                    
                    DispatchQueue.main.async {
                        mgr.logOutput.append(text)
                    }
                }
                print("")
                print("[*] Erosion v\(AppInfo.appVersion) (\(build))")
                print("[*] Running on \(UIDevice.current.systemName) \(UIDevice.current.systemVersion), \(machineName())")
                if !isSupported() && !AppInfo.isDebug {
                    Alertinator.shared.alert(title: "Ваша версия \(device.systemName) не поддерживается!", body: AppMsg.unsupported, showCancel: false, actionLabel: "Выйти", action: { exitinator() })
                }
                group = wq.getAppGroup()
                if group == "group.com.jbdotparty.Erosion.WQ" && !AppInfo.isDebug {
                    // Idiot checker - Skadz 2026-11-09
                    Alertinator.shared.alert(title: "Используется App Group по умолчанию!", body: "GhostBoard не смог определить ID своей App Group и будет использовать значение по умолчанию. Эксплойт, скорее всего, не сработает, а твики не будут работать. Если вы используете LiveContainer или платный/корпоративный сертификат, причина, вероятно, в этом. Рекомендуется установить GhostBoard через свой Apple ID с помощью надёжного инструмента. Пожалуйста, не обращайтесь за поддержкой, если что-то не работает.", showCancel: false, actionLabel: "Понимаю и не буду жаловаться.", action: {})
                }
                print("(wq) Using app group: \(group)")
            }
            .task(priority: .background) {
                await UpdateChecker.shared.getLatestUpdate()
                
                if let update = UpdateChecker.shared.availableUpdate {
                    Alertinator.shared.alert(title: "Доступно обновление!", body: "Вышла новая версия GhostBoard (\(update.name))! Открыть страницу релиза?", actionLabel: "Открыть", action: {
                        openURL(update.url)
                    })
                }
            }
            .overlay {
                if mgr.shouldRespring {
                    RespringView()
                        .brightness(-1.0)
                        .ignoresSafeArea()
                }
            }
        }
    }
}

extension UIDocumentPickerViewController {
    @objc func fix_init(forOpeningContentTypes contentTypes: [UTType], asCopy: Bool) -> UIDocumentPickerViewController {
        return fix_init(forOpeningContentTypes: contentTypes, asCopy: true)
    }
}
