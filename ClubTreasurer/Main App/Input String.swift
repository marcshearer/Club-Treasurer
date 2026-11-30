    //
    // Input String.swift
    // Bridge Score
    //
    //  Created by Marc Shearer on 10/02/2021.
    //

import SwiftUI

struct Input : View {
    
#if canImport(UIKit)
    typealias KeyboardType = UIKeyboardType
#else
    enum KeyboardType {
        case `default`
        case URL
    }
#endif
    
#if canImport(UIKit)
    typealias CapitalizationType = UITextAutocapitalizationType
#else
    enum CapitalizationType {
        case sentences
        case none
    }
#endif
    
    var title: String?
    @Binding var field: String
    var message: Binding<String>?
    var placeHolder: String? = nil
    var topSpace: CGFloat = 0
    var leadingSpace: CGFloat = 0
    var height: CGFloat = 30
    var width: CGFloat?
    var minWidth: CGFloat? = nil
    var color: PaletteColor = Palette.input
    var cornerRadius: CGFloat = 10
    var keyboardType: KeyboardType = .default
    var autoCapitalize: CapitalizationType = .sentences
    var autoCorrect: Bool = true
    var multiLine: Bool = false
    var clearText: Bool = true
    var asText: Bool = false
    var inlineTitle: Bool = true
    var inlineTitleWidth: CGFloat = 180
    var onChange: ((String)->())?
    var focus: FocusState<FocusField?>.Binding? = nil
    var focusValue: FocusField? = nil
    @State private var refresh = false
    
    var body: some View {
        
        VStack(spacing: 0) {
            // Just to trigger view refresh
            if refresh { EmptyView() }
            
            if title != nil && !inlineTitle {
                HStack {
                    InputTitle(title: title, message: message, topSpace: topSpace, width: (width == nil ? nil : width! + leadingSpace + 16 + (clearText && !asText ? 20 : 0)))
                    Spacer().frame(width: clearText && !asText ? 20 : 0)
                }
                .frame(height: 22)
                Spacer().frame(height: 8)
            } else if let message = message?.wrappedValue {
                HStack {
                    Spacer()
                    Text(message)
                        .foregroundColor(Palette.background.strongText)
                        .font(messageFont)
                    Spacer().frame(width: 30 + (clearText ? 20 : 0))
                }
                .frame(height: 16)
                .if(debugInputColors) { view in view.background(.cyan)}
            } else {
                Spacer().frame(height: topSpace)
            }
            HStack(spacing: 0) {
                Spacer().frame(width: leadingSpace)
                    .if(debugInputColors) { view in view.background(.pink)}
                if title != nil && inlineTitle {
                    HStack {
                        Spacer().frame(width: 8)
                        VStack(spacing: 0) {
                            Spacer()
                            Text(title!)
                                .frame(height: height - 8)
                            Spacer()
                        }
                        Spacer()
                    }
                    .frame(width: inlineTitleWidth)
                    .frame(height: height).layoutPriority(999)
                    .if(debugInputColors) { view in view.background(.yellow)}
                    Spacer().frame(width: 14)
                        .if(debugInputColors) { view in view.background(Color.cyan)}
                }
                HStack {
                    ZStack {
                        if !asText && field == "" {
                            if let placeHolder = placeHolder {
                                VStack(spacing: 0) {
                                    HStack {
                                        Spacer().frame(width: 5)
                                        Text(placeHolder)
                                            .foregroundColor(Palette.input.faintText)
                                        Spacer()
                                    }
                                    .frame(height: height)
                                }
                                .frame(height: height).layoutPriority(999)
                            }
                        }
                        VStack(spacing: 0) {
                            HStack(spacing: 0) {
                                if asText {
                                    HStack {
                                        Spacer().frame(width: 6)
                                        Text(field)
                                            .truncationMode(.tail)
                                            .foregroundColor(color.text)
                                            .if(multiLine) { view in
                                                view.lineLimit(1)
                                            }
                                    }
                                    .if(debugInputColors) { view in view.background(.red)}
                                } else {
                                    UndoWrapper($field) { field in
                                        TextField("", text: field)
                                            .background(.clear)
                                            .scrollContentBackground(.hidden)
                                            .textFieldStyle(.plain)
                                            .padding(.horizontal, 12)
                                            .frame(height: height)
                                            .if(focus != nil && focusValue != nil) { view in
                                                view.focused(focus!, equals: focusValue!)
                                            }
                                            .if(multiLine) { view in
                                                view.lineLimit(1)
                                            }
                                            .disableAutocorrection(!autoCorrect)
                                            .focusEffectDisabled()
                                            .foregroundColor(color.text)
                                            .if(debugInputColors) { view in view.background(.red)}
                                    }
                                }
                                if clearText && !asText {
                                    VStack {
                                        Spacer()
                                        HStack {
                                            Spacer().frame(width: 10)
                                            Button {
                                                field = ""
                                            } label: {
                                                Image(systemName: "x.circle.fill").font(inputTitleFont).foregroundColor(Palette.clearText)
                                            }
                                            .focusable(false)
                                            .buttonStyle(.plain)
                                        }
                                        Spacer()
                                    }
                                    .frame(width: 35)
                                    .if(debugInputColors) { view in view.background(.blue)}
                                }
                            }
                        }
                        .frame(height: height).layoutPriority(999)
                    }
                }
                .background(debugInputColors ? .gray : color.background)
                .cornerRadius(cornerRadius)
                .if(width != nil) { (view) in
                    view.frame(minWidth: minWidth ?? width, maxWidth: width!)
                }

                Spacer()

            }
            .font(inputFont)
        }
        .if(width != nil) { view in
            view.frame(minWidth: (minWidth ?? width!) + leadingSpace + (inlineTitle ? inlineTitleWidth : 0) + 10, maxWidth: width! + leadingSpace + (inlineTitle ? inlineTitleWidth : 0) + 10)
        }
        .frame(height: self.height + self.topSpace + (title != nil && !inlineTitle ? 24 : (message != nil ? 14 : 0)))
        .if(debugInputColors) { view in view.background(.green)}
    }
}

private struct OptionalFocusModifier<Value: Hashable>: ViewModifier {
    var binding: FocusState<Value?>.Binding?
    var value: Value?

    func body(content: Content) -> some View {
        if let binding, let value {
            content.focused(binding, equals: value)
        } else {
            content
        }
    }
}
