//
//  TweaksView.swift
//  Erosion
//
//  Created by lunginspector on 8/26/26.
//

import SwiftUI


struct TweaksView: View {
    @AppStorage("pbContainerHash") private var pbContainerHash = ""
    @AppStorage("mpContainerHash") private var mpContainerHash = ""
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink("Свои обои", destination: PosterBoardView()).disabled(pbContainerHash.isEmpty)
                    NavigationLink("Темы набора номера", destination: KeypadView()).disabled(mpContainerHash.isEmpty)
                } header: {
                    HeaderLabel("Оформление", symbol: "paintbrush")
                } footer: {
                    if pbContainerHash.isEmpty || mpContainerHash.isEmpty {
                        Text("Похоже, один или несколько твиков недоступны. Зайдите в Настройки, чтобы это исправить.")
                    }
                }
                
                Section {
                    if raveSupported() || AppInfo.isDebug {
                        NavigationLink("MobileGestalt", destination: GestaltView())
                        NavigationLink("Конфигурации", destination: ConfigView())
                    }
                    NavigationLink("Операции с файлами", destination: OperationsView())
                } header: {
                    HeaderLabel("Система", symbol: "gear")
                }
            }
            .navigationTitle("Твики")
        }
    }
}
