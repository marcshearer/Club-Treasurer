//
//  Input Toggle.swift
//  Shortcut Menu
//
//  Created by Marc Shearer on 15/03/2021.
//  Copyright © 2021 Marc Shearer. All rights reserved.
//

import SwiftUI

struct InputToggle : View {
    
    var field: Binding<Bool>
    var text: String?
    var color: PaletteColor
    var textType: ThemeTextType = .normal
    @Binding var disabled: Bool
    var message: Binding<String>?
    var messageOffset: CGFloat = 0.0
    var topSpace: CGFloat = 0
    var leadingSpace: CGFloat = 0
    var onChange: ((Bool)->())?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if topSpace != 0 {
                Spacer().frame(height: topSpace)
            }
            
            HStack {
                Spacer().frame(width: leadingSpace)
                Button {
                    field.wrappedValue.toggle()
                    onChange?(field.wrappedValue)
                } label: {
                    HStack {
                        Text(field.wrappedValue ? "􀆅" : " ")
                            .font(inputFont)
                            .frame(width: 20, height: 20)
                            .contentShape(Rectangle())
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .strokeBorder(color.text, lineWidth: 2)
                            )
                        if let text = text {
                            Spacer().frame(width: 8)
                            Text(text)
                                .foregroundColor(disabled ? Palette.background.faintText : Palette.background.text)
                        }
                    }
                }
                .background(color.background)
                .foregroundColor(color.textColor(textType))
                .buttonStyle(.plain)
                .focusable(false)
            }
        }
        .disabled(disabled)
    }
}
