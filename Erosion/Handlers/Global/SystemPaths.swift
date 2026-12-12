//
//  SystemPaths.swift
//  Erosion
//

import SwiftUI

enum FSPaths {
    static let appContainers = "/var/mobile/Containers/Data/Application"
    static var appBundles = "/var/containers/Bundle/Application"
}

enum FSURL {
    static let appContainers = URL(fileURLWithPath: FSPaths.appContainers)
    static var sysGroup = URL(fileURLWithPath: "/var/containers/Shared/SystemGroup")
    static var configProfiles = FSURL.sysGroup.appendingPathComponent("systemgroup.com.apple.configurationprofiles/Library/ConfigurationProfiles")
    static var internalDaemons = URL(fileURLWithPath: "/var/mobile/Containers/Data/InternalDaemon")
    static var appPlugins = URL(fileURLWithPath: "/var/mobile/Containers/Data/PluginKitPlugin")
    static var appGroup = URL(fileURLWithPath: "/var/mobile/Containers/Shared/AppGroup")
    static var systemData = URL(fileURLWithPath: "/var/containers/Data/System")
}

// skidded from worse_query. thx forcequit 1000x!!
func getBIDFromXattr(_ url: URL) -> String? {
    let handle = wq.grantAccess(path: url.path).1
    
    if handle > 0 {
        var buf = [CChar](repeating: 0, count: 512)
        let len = getxattr(url.path, "com.apple.containermanager.identifier", &buf, 511, 0, 0)
        
        if len < 0 {
            // errno 93: attribute not found
            if errno != 93 {
                print("failed to read xattr: \(String(cString: strerror(errno))) (errno \(errno))")
            }
            return nil
        }
        
        let bid = String(cString: buf)
        
        wq.releaseHandle(handle)
        
        if !bid.isEmpty {
            return bid
        }
    }
    return nil
}

enum SysBID {
    static var phone = "com.apple.mobilephone"
    static var poster = "com.apple.PosterBoard"
}
