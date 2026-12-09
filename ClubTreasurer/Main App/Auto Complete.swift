//
//  Auto Complete.swift
//  ImportUsebio
//
//  Created by Marc Shearer on 19/02/2026.
//

import SwiftUI

struct AutoCompleteData : Hashable {
    var index: Int
    var code: String
    var desc: String
}

final class AutoCompleteBridge {
    var onSelect: ((String)->())?
}

class AutoComplete {
    
    static let detectKeys: Set<KeyEquivalent> = [.upArrow, .downArrow, .return]
    
    static func onKeyPress(_ keyPress: KeyPress, selected: Binding<Int?>, maxSelected: Int, onSelect: ()->()) -> KeyPress.Result {
        switch keyPress.key {
        case .downArrow:
            selected.wrappedValue = min(maxSelected - 1, (selected.wrappedValue ?? -1) + 1)
            return .handled
        case .upArrow:
            selected.wrappedValue = ((selected.wrappedValue ?? 0) == 0 ? nil : selected.wrappedValue! - 1)
            return .handled
        case .return:
            if selected.wrappedValue != nil {
                onSelect()
            }
            return .handled
        default:
            return .ignored
        }
    }
}

struct AutoCompleteView<ID:Hashable> : View {
    var autoComplete: Namespace.ID
    var field: ID
    var selected: Binding<Int?>
    var bridge: AutoCompleteBridge?
    var codeWidth: CGFloat
    var width: CGFloat = 270
    var data: Binding<[AutoCompleteData]>
    var valid: Bool = false
    var hideList: Bool = false
    var hasDescription: Bool = true
    var cornerRadius: CGFloat = 0
    var rowHeight: CGFloat = 25
    
    var body: some View {
        HStack {
            Spacer().frame(width: cornerRadius)
            VStack(spacing: 0) {
                if !hideList {
                    if data.wrappedValue.count > (valid ? 1 : 0) {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(data.wrappedValue, id: \.index) { (element) in
                                    VStack(spacing: 0) {
                                        HStack(spacing: 0) {
                                            Spacer().frame(width: 12)
                                            HStack(spacing: 0) {
                                                Text(element.code)
                                                    .font(inputFont)
                                                    .lineLimit(1)
                                                    .truncationMode(.tail)
                                                    .padding(0)
                                                Spacer()
                                            }
                                            .frame(width: codeWidth - 24)
                                            if hasDescription {
                                                Text(element.desc)
                                                    .font(lookupFont)
                                                    .lineLimit(1)
                                                    .truncationMode(.tail)
                                                    .padding(0)
                                            }
                                            Spacer()
                                        }
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            bridge?.onSelect?(element.code)
                                        }
                                    }
                                    .frame(height: rowHeight)
                                    .background(element.index != selected.wrappedValue ? Palette.autoComplete.background : Palette.autoCompleteSelected.background)
                                    .foregroundColor(element.index != selected.wrappedValue ? Palette.autoComplete.text : Palette.autoCompleteSelected.text)
                                }
                            }
                            .scrollTargetLayout()
                            .listStyle(DefaultListStyle())
                        }
                        .scrollPosition(id: selected)
                    }
                }
            }
            .background(Palette.subtle.background)
            .clipShape(.rect(topLeadingRadius: 0, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 0)
            )
            .overlay(OpenTopRoundedBorder(cornerRadius: 10).stroke(.gray, lineWidth: 2))
            Spacer().frame(width: cornerRadius)
        }
        .zIndex(1)
        .frame(width: width, height: CGFloat(min(6, data.wrappedValue.count)) * rowHeight)
        .matchedGeometryEffect(
            id: field,
            in: autoComplete,
            properties: .position,
            anchor: .topTrailing,
            isSource: false)
    }
}
