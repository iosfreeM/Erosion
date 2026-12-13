//
//  LegacyMenu.swift
//  Erosion
//
//  Плоское меню и выбор значений в стиле iOS 18 (без Liquid Glass).
//

import SwiftUI

// MARK: меню "три точки"
struct LegacyMenuItem: Identifiable {
    let id = UUID()
    var title: String
    var symbol: String
    var isDestructive = false
    var dividerBefore = false
    var action: () -> Void
}

struct LegacyMenuModifier: ViewModifier {
    @Binding var isPresented: Bool
    var items: [LegacyMenuItem]
    
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topTrailing) {
                if isPresented {
                    ZStack(alignment: .topTrailing) {
                        Color.black.opacity(0.001)
                            .ignoresSafeArea()
                            .onTapGesture {
                                withAnimation(.easeOut(duration: 0.15)) { isPresented = false }
                            }
                        menuCard
                            .padding(.top, 6)
                            .padding(.trailing, 12)
                            .transition(.scale(scale: 0.85, anchor: .topTrailing).combined(with: .opacity))
                    }
                }
            }
    }
    
    private var menuCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                if item.dividerBefore {
                    Rectangle()
                        .fill(Color(.separator))
                        .opacity(0.35)
                        .frame(height: 6)
                }
                Button {
                    withAnimation(.easeOut(duration: 0.15)) { isPresented = false }
                    item.action()
                } label: {
                    HStack(spacing: 12) {
                        Text(item.title)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 8)
                        Image(systemName: item.symbol)
                    }
                    .foregroundStyle(item.isDestructive ? Color.red : Color(.label))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if index < items.count - 1 && !items[index + 1].dividerBefore {
                    Divider()
                }
            }
        }
        .frame(width: 270)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(.separator).opacity(0.4), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.18), radius: 14, y: 4)
    }
}

extension View {
    func legacyMenu(isPresented: Binding<Bool>, items: [LegacyMenuItem]) -> some View {
        modifier(LegacyMenuModifier(isPresented: isPresented, items: items))
    }
}

// кнопка "три точки" для тулбара
struct LegacyMenuButton: View {
    @Binding var isPresented: Bool
    
    var body: some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) { isPresented.toggle() }
        } label: {
            Image(systemName: "ellipsis")
        }
    }
}

// MARK: выбор значения (вместо Picker с всплывающим меню)
struct LegacyPickerOption<Value: Hashable>: Identifiable {
    let id = UUID()
    var label: String
    var value: Value
}

struct LegacyPicker<Value: Hashable>: View {
    var title: String
    var showsTitle = true
    @Binding var selection: Value
    var options: [LegacyPickerOption<Value>]
    @State private var showList = false
    
    private var currentLabel: String {
        options.first(where: { $0.value == selection })?.label ?? ""
    }
    
    var body: some View {
        Button {
            showList = true
        } label: {
            HStack(spacing: 6) {
                if showsTitle {
                    Text(title)
                        .foregroundStyle(Color(.label))
                }
                Spacer(minLength: 8)
                Text(currentLabel)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .navigationDestination(isPresented: $showList) {
            List {
                ForEach(options) { option in
                    Button {
                        selection = option.value
                        showList = false
                    } label: {
                        HStack {
                            Text(option.label)
                                .foregroundStyle(Color(.label))
                            Spacer()
                            if option.value == selection {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
