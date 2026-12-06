//
//  Input Toggle.swift
//  Shortcut Menu
//
//  Created by Marc Shearer on 15/03/2021.
//  Copyright © 2021 Marc Shearer. All rights reserved.
//

import SwiftUI

struct InputToggle : View {
    
    var title: String?
    var text: String?
    var field: Binding<Bool>
    var color: PaletteColor
    var textType: ThemeTextType = .normal
    @Binding var disabled: Bool
    var message: Binding<String>?
    var messageOffset: CGFloat = 0.0
    var topSpace: CGFloat = 10
    var leadingSpace: CGFloat = 0
    var labelWidth: CGFloat?
    var inlineTitle: Bool = true
    var inlineTitleWidth: CGFloat = 180
    var onChange: ((Bool)->())?
    
    var body: some View {
        VStack(spacing: 0) {
            if title != nil && !inlineTitle {
                InputTitle(title: title, message: message, topSpace: topSpace)
                Spacer().frame(height: 8)
            } else {
                Spacer().frame(height: topSpace)
            }
            
            HStack {
                Spacer().frame(width: leadingSpace)
                if inlineTitle {
                    HStack {
                        Spacer().frame(width: 8)
                        Text(title ?? "")
                            .foregroundColor(disabled ? Palette.background.faintText : Palette.background.text)
                        Spacer()
                    }
                    .frame(width: inlineTitleWidth)
                    Spacer().frame(width: 12)
                }
                Button {
                    field.wrappedValue.toggle()
                    onChange?(field.wrappedValue)
                } label: {
                    Text(field.wrappedValue ? "􀆅" : " ")
                        .font(defaultFont)
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .background(color.background)
                .foregroundColor(color.textColor(textType))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(color.text, lineWidth: 2)
                )
                .buttonStyle(.plain)
                .focusable(false)
            }
            Spacer()
        }
        .disabled(disabled)
    }
}
