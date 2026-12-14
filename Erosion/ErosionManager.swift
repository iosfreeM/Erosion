//
//  ErosionManager.swift
//  Erosion
//
//  Created by lunginspector on 8/24/26.
//

import Combine
import SwiftUI

let build = "Release"

enum Errors {
    static var checkLogs = "Подробности смотрите в журнале ошибок."
}

enum AppURL {
    static let pb = URL.documentsDirectory.appendingPathComponent("PosterBoard")
    static let pbFolders = AppURL.pb.appendingPathComponent("Обои")
    static let ps = URL.documentsDirectory.appendingPathComponent("Passcode Themes")
}

enum AppMsg {
    static let opFailed = "Перезапустите приложение и попробуйте снова. Если проблема останется, возможно, ваше устройство не поддерживается или этот твик не работает на нём должным образом."
    static let applied = "Сделайте респринг, чтобы изменения вступили в силу."
    static let unsupported = "К сожалению, эксплойты, на которых работает GhostBoard, закрыты в этой версии. Пожалуйста, закройте приложение."
}

final class ErosionManager: ObservableObject {
    static let shared = ErosionManager()
    @Published var logOutput = ""
    @Published var shouldRespring = false
    
    @AppStorage("pbContainerHash") var pbContainerHash = ""
    @AppStorage("mpContainerHash") var mpContainerHash = ""
    private var leakedPaths = [String]()
    @Published var isFetching = false
    
    init() {}
    
    func fetchContainerHashes(withInode maxInode: Int) -> Bool {
        var mpDidUpdate = false
        var pbDidUpdate = false
        leakedPaths = fsHandlers.getDirPaths(FSPaths.appContainers, maxInode: maxInode)
        if let mpNewHash = fsHandlers.getContainerPath(leakedPaths, forMatch: "com.apple.mobilephone", hashOnly: true) {
            mpContainerHash = mpNewHash
            mpDidUpdate = true
        }
        if let pbNewHash = fsHandlers.getContainerPath(leakedPaths, forMatch: "com.apple.PosterBoard", hashOnly: true) {
            pbContainerHash = pbNewHash
            pbDidUpdate = true
        }
        return mpDidUpdate && pbDidUpdate
    }
}
