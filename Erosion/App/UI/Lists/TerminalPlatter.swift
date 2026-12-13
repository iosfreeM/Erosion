//
//  TerminalPlatter.swift
//  PartyUI
//
//  Created by lunginspector on 3/3/26.
//

import SwiftUI

var terminalRad: CGFloat {
    return 14
}

struct TerminalPlatter: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(height: 250)
            .padding(.horizontal)
            .background(Color(.quaternarySystemFill), in: .rect(cornerRadius: terminalRad))
    }
}
