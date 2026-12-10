//  Input Float.swift
//  BridgeScore
//
//  Created by Marc Shearer on 07/02/2022.
//

import SwiftUI

struct InputFloat : View {
    var title: String?
    @Binding var field: Float
    var message: Binding<String>?
    var topSpace: CGFloat = 0
    var leadingSpace: CGFloat = 10
    var height: CGFloat = 30
    var width: CGFloat?
    var cornerRadius: CGFloat = 10
    var places: Int = 2
    var maxCharacters: Int
    var inlineTitle: Bool = true
    var inlineTitleWidth: CGFloat = 180
    var focus: FocusState<FocusField?>.Binding?
    var focusValue: FocusField?
    var onChange: ((Float?)->())?

    var body : some View {
        #if os(macOS)
        InputNumberMac(title: title, field: $field, message: message, topSpace: topSpace, leadingSpace: leadingSpace, height: height, width: width, cornerRadius: cornerRadius, places: places, negative: true, maxCharacters: maxCharacters, inlineTitle: inlineTitle, inlineTitleWidth: inlineTitleWidth, focus: focus, focusValue: focusValue, onChange: onChange)
        #else
        InputFloatIOS(title: title, field: field, message: message, topSpace: topSpace, leadingSpace: leadingSpace, height: height, width: width, cornerRadius: cornerRadius, places: places, inlineTitle: inlineTitle, inlineTitleWidth: inlineTitleWidth, onChange: onChange)
        #endif
    }
}

#if os(macOS)
#else
struct InputFloatIOS : View {
    
    var title: String?
    @Binding var field: Float
    var message: Binding<String>?
    var topSpace: CGFloat = 0
    var leadingSpace: CGFloat = 10
    var height: CGFloat = 40
    var width: CGFloat?
    var cornerRadius: CGFloat = 10
    var places: Int = 2
    var inlineTitle: Bool = true
    var inlineTitleWidth: CGFloat = 180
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
    
    
    var body: some View {
        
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
                if title != nil && inlineTitle {
                    HStack(spacing: 0) {
                        Spacer().frame(width: 2)
                        Text(title!)
                        Spacer()
                    }
                    .frame(width: inlineTitleWidth)
                }

                HStack(spacing: 0) {
                    Spacer().frame(width: 8)
                    
                    UndoWrapper(text) { text in
                        TextField("", text: text, onEditingChanged: {(editing) in
                            text.wrappedValue = Float(text.wrappedValue)?.toString(places: places) ?? ""
                            field = Float(text.wrappedValue)
                        })
                            .onSubmit {
                                text.wrappedValue = Float(text.wrappedValue)?.toString(places: places) ?? ""
                                field = Float(text.wrappedValue)
                            }
                            .onChange(of: text.wrappedValue, initial: false) { (_, newValue) in
                                let filtered = newValue.filter { "0123456789 -,.".contains($0) }
                                let oldField = field
                                if filtered != newValue {
                                    text.wrappedValue = filtered
                                }
                                field = Float(text.wrappedValue)
                                if oldField != field {
                                    onChange?(field)
                                }
                            }
                            .lineLimit(1)
                            .padding(.all, 1)
                            .disableAutocorrection(false)
                    }
                }
                .if(width != nil) { (view) in
                    view.frame(width: width)
                }
                .frame(height: height)
                .background(Palette.input.background)
                .cornerRadius(cornerRadius)
    
                if width == nil {
                    Spacer()
                }
            }
            .font(inputFont)
            .onChange(of: field, initial: false) { (_, field) in
                let newValue = (field == nil ? "" : field!.toString(places: places))
                if newValue != wrappedText {
                    wrappedText = newValue
                }
            }
            .onAppear {
                text.wrappedValue = (field == nil ? "" : field!.toString(places: places))
            }
        }
        .frame(height: self.height + ((self.inlineTitle ? 0 : self.topSpace) + (title == nil || inlineTitle ? 0 : 30)))
        .if(width != nil) { (view) in
            view.frame(width: width! + leadingSpace + (inlineTitle && title != nil ? inlineTitleWidth : 0) + 16)
        }
        .focusEffectDisabled()
    }
}
#endif
