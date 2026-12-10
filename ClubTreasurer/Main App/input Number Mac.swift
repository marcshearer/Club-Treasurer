    //
    //  Input Number Mac.swift
    //  BridgeScore
    //
    //  Created by Marc Shearer on 07/02/2022.
    //

import SwiftUI

struct InputNumberMac : View {
    
    var title: String?
    @Binding var field: Float
    var message: Binding<String>?
    var topSpace: CGFloat = 0
    var leadingSpace: CGFloat = 10
    var height: CGFloat = 30
    var width: CGFloat?
    var cornerRadius: CGFloat
    var places: Int = 2
    var negative: Bool
    var maxCharacters: Int
    var inlineTitle: Bool = true
    var inlineTitleWidth: CGFloat = 180
    var focus: FocusState<FocusField?>.Binding?
    var focusValue: FocusField?
    var onChange: ((Float?)->())?
    
    @State private var refresh = false
    @State private var wrappedText = ""
    var text: Binding<String> {
        Binding {
            wrappedText
        } set: { (newValue) in
            wrappedText = newValue
        }
    }
    @FocusState var focused: Bool
    
    
    var body: some View {
        let characters = "0123456789" + (places > 0 ? "." : "") + (negative ? "-" : "")
        
        VStack(spacing: 0) {
            
            // Just to trigger view refresh
            if refresh { EmptyView() }
            
            if title != nil && !inlineTitle {
                HStack(spacing: 0) {
                    InputTitle(title: title, message: message, topSpace: topSpace, width: (width == nil ? nil : width! + leadingSpace + 16))
                }
                Spacer().frame(height: 8)
            } else {
                Spacer().frame(height: topSpace)
            }
            HStack(spacing: 0) {
                Spacer().frame(width: leadingSpace)
                    .if(debugInputColors) { view in view.background(.black)}
                if title != nil && inlineTitle {
                    VStack(spacing: 0) {
                        Spacer()
                        HStack(spacing: 0) {
                            if let title = title {
                                Text(title)
                            }
                            Spacer()
                        }
                        Spacer().frame(height: 13)
                    }
                    .frame(width: inlineTitleWidth, height: height)
                    .if(debugInputColors) { view in view.background(.yellow)}
                }

                HStack(spacing: 0) {
                    UndoWrapper(text) { text in
                        TextField("", text: text)
                            .padding(.horizontal, 12)
                            .textFieldStyle(.plain)
                            .if(focus != nil && focusValue != nil) { view in
                                view.focused(focus!, equals: focusValue!)
                            }
                            .onChange(of: text.wrappedValue, initial: false) { (_, newValue) in
                                let filtered = newValue.filter { characters.contains($0) }
                                let oldField = field
                                if filtered != newValue {
                                    text.wrappedValue = filtered
                                }
                                let trailingDecimal = (places > 0 && text.wrappedValue.rtrim().right(1) == "." ? ("." + text.wrappedValue.components(separatedBy: ".").last!) : "")
                                if text.wrappedValue != "" && text.wrappedValue != "-" {
                                    if let float = Float(text.wrappedValue) {
                                        text.wrappedValue = float.toString(places: places, exact: !focused) + trailingDecimal
                                    } else {
                                        text.wrappedValue = field.toString(places: places, exact: !focused)
                                    }
                                }
                                if text.wrappedValue.length > min(maxCharacters, 7 + places + (negative ? 1 : 0)) {
                                    text.wrappedValue = (field.toString(places: places))
                                } else {
                                    let formatter = NumberFormatter()
                                    formatter.numberStyle = .decimal
                                    if let number = formatter.number(from: text.wrappedValue) {
                                        field = number.floatValue
                                    } else {
                                        field = 0
                                    }

                                    if oldField != field {
                                        onChange?(field)
                                    }
                                }
                            }
                            .focused($focused)
                            .onChange(of: focused) { oldValue, newValue in
                                if !newValue {
                                    wrappedText = (field.toString(places: places, exact: true))
                                }
                            }
                            .lineLimit(1)
                            .padding(.vertical, 1)
                            .disableAutocorrection(false)
                            .if(debugInputColors) { view in view.background(.red)}
                    }
                }
                .if(width != nil) { (view) in
                    view.frame(width: width)
                }
                .frame(height: height)
                .background(debugInputColors ? .gray :  Palette.input.background)
                .cornerRadius(cornerRadius)
    
                Spacer(minLength: 0)
            }
            .font(inputFont)
            .onAppear {
                text.wrappedValue = (field.toString(places: places, exact: true))
            }
        }
        .frame(height: self.height + ((self.inlineTitle ? 0 : self.topSpace) + (title == nil || inlineTitle ? 0 : 30)))
        .if(width != nil) { (view) in
            view.frame(width: width! + leadingSpace + (inlineTitle && title != nil ? inlineTitleWidth : 0))
        }
        .focusEffectDisabled()
        .if(debugInputColors) { view in view.background(.green)}
    }
}
