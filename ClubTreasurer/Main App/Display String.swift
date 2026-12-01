//
//  Display String.swift
//  BridgeScore
//
//  Created by Marc Shearer on 01/11/2026.
//

import SwiftUI

struct Display : View {
    
    var title: String?
    let field: String
    var message: String = ""
    var topSpace: CGFloat = 0
    var leadingSpace: CGFloat = 0
    var height: CGFloat = 30
    var width: CGFloat?
    var minWidth: CGFloat?
    var messageOffset: CGFloat = 0
    var color: PaletteColor = Palette.input
    var textType: ThemeTextType = .normal
    var messageTextType: ThemeTextType = .contrast
    var titleTextType: ThemeTextType = .normal
    var cornerRadius: CGFloat = 10
    var multiLine: Bool = false
    var inlineTitle: Bool = true
    var inlineTitleWidth: CGFloat = 180
    var onTapGesture: (()->())? = nil
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: 0) {
            
            if title != nil && !inlineTitle {
                HStack {
                    InputTitle(title: title, topSpace: topSpace, width: (width == nil ? nil : width! + leadingSpace + 16))
                }
                .frame(height: 22)
                Spacer().frame(height: 8)
            } else {
                Spacer().frame(height: topSpace)
            }
            HStack(spacing: 0) {
                HStack(spacing: 0) {
                    Spacer().frame(width: leadingSpace)
                    if title != nil && inlineTitle {
                        HStack {
                            Spacer().frame(width: 8)
                            VStack(spacing: 0) {
                                Spacer().frame(height: 4)
                                Text(title!)
                                    .foregroundColor(color.textColor(titleTextType))
                                Spacer().frame(height: 4)
                            }
                            Spacer()
                        }
                        .frame(width: inlineTitleWidth)
                        .frame(height: height).layoutPriority(999)
                        .if(debugInputColors) { view in view.background(Color.yellow)}
                        Spacer().frame(width: 14)
                            .if(debugInputColors) { view in view.background(Color.cyan)}
                    }
                    HStack {
                        VStack(spacing: 0) {
                            HStack {
                                Spacer().frame(width: 6)
                                LeadingText(field)
                                    .truncationMode(.tail)
                                    .foregroundColor(color.textColor(textType))
                                    .if(multiLine) { view in
                                        view.lineLimit(1)
                                    }
                                    .if(messageOffset != 0) { view in
                                        view.frame(width: messageOffset)
                                    }
                                    .if(debugInputColors) { view in view.background(Color.red)}
                                if messageOffset != 0 {
                                    Text(message)
                                        .foregroundColor(color.textColor(messageTextType))
                                        .if(debugInputColors) { view in view.background(Color.cyan)}
                                }
                            }
                        }
                        .frame(height: height).layoutPriority(999)
                        Spacer()
                    }
                    .frame(minWidth: (minWidth ?? width), maxWidth: width)
                    .background(debugInputColors ? .gray : color.background)
                    .cornerRadius(cornerRadius)
                    .contentShape(Rectangle())
                    .if(onTapGesture != nil) { view in
                        view.onTapGesture {
                            onTapGesture?()
                        }
                    }
                }
                Spacer()
            }
            .frame(minWidth: width == nil ? width : ((minWidth ?? width!) + leadingSpace + (inlineTitle ? inlineTitleWidth : 0) + 10), maxWidth: width == nil ? width : (width! + leadingSpace + (inlineTitle ? inlineTitleWidth : 0) + 10))
            .font(inputFont)
        }
        .frame(height: self.height + self.topSpace + (title != nil && !inlineTitle ? 24 : 0))
        .if(debugInputColors) { view in view.background(Color.green)}
        
    }
}
