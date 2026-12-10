    //
    // Input String.swift
    // Bridge Score
    //
    //  Created by Marc Shearer on 10/02/2021.
    //

import SwiftUI
import AudioToolbox

struct Input : View {
        
    var title: String?
    @Binding var field: String
    var message: Binding<String>?
    var messageOffset: CGFloat = 0.0
    var desc: Binding<String>?
    var descOffset: CGFloat = 0.0
    var placeHolder: String = ""
    var secure: Bool = false
    var topSpace: CGFloat = inputTopHeight
    var leadingSpace: CGFloat = 10
    var height: CGFloat = inputDefaultHeight
    var width: CGFloat = 1000
    var minWidth: CGFloat? = nil
    var padding: CGFloat = 0
    var inlineTitle: Bool = false
    var inlineTitleWidth: CGFloat = 150
    var cornerRadius: CGFloat = inputCornerRadius
    var keyboardType: KeyboardType = .default
    var autoCapitalize: AutoCapitalization = .sentences
    var autoCorrect: Bool = true
    var isEnabled: Bool = true
    var isReadOnly: Bool = false
    var limitText: Int? = nil
    var focus: FocusState<FocusField?>.Binding?
    var focusValue: FocusField?
    var useTextEditor: Bool = false
    var debugLayout: Bool = false
    var pickerAction: (()->())?
    var pickerDisabled: (()->(Bool))?
    var onKeyPress: ((KeyPress)->(KeyPress.Result, String?))?
    var detectKeys: Set<KeyEquivalent>?
    var onChange: ((String)->())?
    var onLoseFocus: ((String)->())?
    @State private var selection: TextSelection?

    var body: some View {
        let pickerWidth: CGFloat = (pickerAction == nil ? 0 : inputDefaultHeight * 0.95)
        VStack(alignment: .leading, spacing: 0) {
            if title != nil && !inlineTitle {
                InputTitle(title: title, message: message, messageOffset: messageOffset, topSpace: topSpace, isEnabled: isEnabled)
                    .frame(width: width + (inlineTitle ? inlineTitleWidth : 0) + leadingSpace)
                Spacer().frame(height: 8)
            } else {
                Spacer().frame(height: topSpace)
            }
            
            if title == nil || inlineTitle, let message = message {
                HStack(spacing: 0) {
                    Spacer()
                    Text(message.wrappedValue)
                        .foregroundColor(Palette.input.strongText)
                }
                .if(debugInputColors) { view in view.background(.cyan)}
                .frame(minWidth: ((minWidth ?? width) + leadingSpace + (inlineTitle ? inlineTitleWidth : 0)) - cornerRadius + 5, maxWidth: (width + leadingSpace + (inlineTitle ? inlineTitleWidth : 0)) - cornerRadius)
                .frame(height: 14)
            }
            
            HStack(spacing: 0) {
                Spacer().frame(width: leadingSpace).fixedSize().layoutPriority(2)
                    .if(debugInputColors) { view in view.background(.black)}
                    .debugLayout("Leading space", debugLayout)
                if title != nil && inlineTitle {
                    HStack(spacing: 0) {
                        Text(title!)
                            .font(inputFont)
                        Spacer()
                    }
                    .frame(width: inlineTitleWidth).fixedSize().layoutPriority(1)
                    .if(debugInputColors) { view in view.background(.yellow)}
                    .debugLayout("Leading title", debugLayout)
                }
                ZStack(alignment: .leading){
                    HStack(spacing: 0) {
                        Rectangle()
                            .foregroundColor(Palette.input.background)
                            .cornerRadius(cornerRadius)
                    }
                    .if(pickerAction != nil && isReadOnly && isEnabled) { (view) in
                        view.onTapGesture {
                            pickerAction?()
                        }
                    }
                    if inlineTitle || title == nil {
                        if let desc = desc?.wrappedValue {
                            HStack(spacing: 0) {
                                Spacer().frame(width: descOffset)
                                HStack(spacing: 0) {
                                    Text(desc)
                                        .font(lookupFont)
                                        .foregroundColor(Palette.input.themeText)
                                        .truncationMode(.tail)
                                    Spacer()
                                }
                                .frame(minWidth: (minWidth ?? width) - descOffset - pickerWidth, maxWidth:  width - descOffset - pickerWidth)
                            }
                            .if(debugInputColors) { view in view.background(.blue)}
                        }
                    }
                    if let pickerAction = pickerAction, isEnabled {
                        HStack(spacing: 0) {
                            Spacer()
                            pickerButton(width: pickerWidth, height: height, pickerAction: pickerAction)
                                .frame(width: pickerWidth, height: height)
                                .if(pickerDisabled != nil) { (view) in
                                    view.disabled(pickerDisabled!())
                                        .opacity(pickerDisabled!() ? 0.5 : 1.0)
                                }
                        }
                    }
                    if field.isEmpty && placeHolder != "" && (pickerAction == nil || !isReadOnly || !isEnabled) {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(spacing: 0) {
                                Spacer().frame(width: 10)
                                LeadingClickableText(placeHolder)
                                    .font(inputFont)
                                    .foregroundColor(Palette.input.faintText)
                            }
                        }
                    }
                    HStack(spacing: 0) {
                        if secure {
                            VStack(alignment: .leading, spacing: 0) {
                                Spacer().frame(height: (MyApp.target == .macOS ? 2 :10))
                                SecureField("", text: $field)
                                    .font(inputFont)
                                    .onChange(of: field, initial: false) { (_, value) in
                                        Task { @MainActor in
                                            if let limitText = limitText, value.count > limitText {
                                                field = String(value.prefix(limitText))
                                            }
                                            onChange?(value)
                                        }
                                    }
                                    .padding(.horizontal, padding)
                                    .textFieldStyle(PlainTextFieldStyle())
                                    .disabled(!isEnabled || isReadOnly)
                                    .foregroundColor(isEnabled ? Palette.input.text : Palette.input.faintText)
                                    .background(.clear)
                                    .inputStyle(width: width, height: inputDefaultHeight)
                                    .frame(width: descOffset == 0 ? width - pickerWidth : descOffset)
                                    .if(detectKeys != nil && onKeyPress != nil) { (view) in
                                        view.onKeyPress(keys: detectKeys!) { press in
                                            let (handled, newValue) = onKeyPress!(press)
                                            if let newValue {
                                                // Reset field and reset selection to end
                                                Utility.mainThread {
                                                    field = newValue
                                                    selection = TextSelection(insertionPoint: field.endIndex)
                                                }
                                            }
                                            return handled
                                        }
                                    }
                                    .if(debugInputColors) { view in view.background(.red)}
                                Spacer()
                            }
                        } else if useTextEditor {
                            VStack(alignment: .leading, spacing: 0) {
                                if isEnabled && !isReadOnly {
                                    TextEditor(text: $field)
                                        .padding(.horizontal, padding)
                                        .font(inputFont)
                                        .onChange(of: field, initial: false)
                                    { (_, value) in
                                        if let limitText = limitText, value.count > limitText {
                                            field = String(value.prefix(limitText))
                                        }
                                        onChange?(field)
                                    }
                                    .if(focus != nil && focusValue != nil) { view in
                                        view.onChange(of: focus!.wrappedValue) {
                                            if !(focus!.wrappedValue == focusValue!) {
                                                onLoseFocus?(field)
                                            }
                                        }
                                    }
                                    .disabled(!isEnabled || isReadOnly)
                                    .foregroundColor(isEnabled ? Palette.input.text : Palette.input.faintText)
                                    .background(.clear)
                                    .inputStyle(width: width, height: height - (MyApp.target == .macOS ? 16 : 0), padding: 5.0)
                                    .myKeyboardType(self.keyboardType)
                                    .myAutocapitalization(autoCapitalize)
                                    .disableAutocorrection(!autoCorrect)
                                    .textCase(.uppercase)
                                    .frame(width: descOffset == 0 ? width - pickerWidth : descOffset)
                                    .if(detectKeys != nil && onKeyPress != nil) { (view) in
                                        view.onKeyPress(keys: detectKeys!) { press in
                                            let (handled, newValue) = onKeyPress!(press)
                                            if let newValue {
                                                // Reset field and reset selection to end
                                                Utility.mainThread {
                                                    field = newValue
                                                    selection = TextSelection(insertionPoint: field.endIndex)
                                                }
                                            }
                                            return handled
                                        }
                                    }
                                    .if(debugInputColors) { view in view.background(.red)}
                                } else {
                                    VStack(alignment: .leading, spacing: 0) {
                                        Spacer()
                                        HStack(spacing: 0) {
                                            Spacer().frame(width: 10)
                                            Text(field)
                                                .foregroundColor(Palette.input.faintText)
                                                .font(inputFont)
                                                .frame(height: height)
                                            Spacer()
                                        }
                                        Spacer()
                                    }
                                    .if(pickerAction != nil && isReadOnly && isEnabled) { (view) in
                                        view.onTapGesture {
                                            pickerAction?()
                                        }
                                    }
                                    .frame(minWidth: descOffset == 0 ? (minWidth ?? width) - pickerWidth : descOffset, maxWidth: descOffset == 0 ? width - pickerWidth : descOffset)
                                    .if(debugInputColors) { view in view.background(.red)}
                                }
                            }
                            .font(inputFont)
                            .frame(height: height)
                        } else {
                            BorderlessTextField(text: $field, selection: $selection, font: inputFont)
                                .padding(.horizontal, padding)
                                .onChange(of: field, initial: false) { (oldValue, value) in
                                    if let limitText = limitText, value.count > limitText {
                                        field = String(value.prefix(limitText))
                                    }
                                    onChange?(field)
                                }
                                .if(focus != nil && focusValue != nil) { view in
                                    view.focused(focus!, equals: focusValue!)
                                }
                                .if(focus != nil && focusValue != nil) { view in
                                    view.onChange(of: focus!.wrappedValue) {
                                        if !(focus!.wrappedValue == focusValue!) {
                                            onLoseFocus?(field)
                                        }
                                    }
                                }
                                .foregroundColor(Palette.input.text)
                                .background(.clear)
                                .inputStyle(width: width, height: height)
                                .myKeyboardType(self.keyboardType)
                                .myAutocapitalization(autoCapitalize)
                                .disableAutocorrection(!autoCorrect)
                                .disabled(!isEnabled || isReadOnly)
                                .frame(height: height)
                                .if(detectKeys != nil && onKeyPress != nil) { (view) in
                                    view.onKeyPress(keys: detectKeys!) { press in
                                        let (handled, newValue) = onKeyPress!(press)
                                        if let newValue {
                                            // Reset field and reset selection to end
                                            Utility.mainThread {
                                                field = newValue
                                                selection = TextSelection(insertionPoint: field.endIndex)
                                            }
                                        }
                                        return handled
                                    }
                                }
                                .frame(minWidth: descOffset == 0 ? (minWidth ?? width) - pickerWidth : descOffset, maxWidth: descOffset == 0 ? width - pickerWidth : descOffset)
                                .debugLayout("TextField", debugLayout)
                                .if(debugInputColors) { view in view.background(.red)}
                            Spacer(minLength: 1)
                        }
                    }
                    if field.isEmpty && placeHolder != "" && pickerAction != nil && isReadOnly && isEnabled {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(spacing: 0) {
                                Spacer().frame(width: 10)
                                LeadingClickableText(placeHolder)
                                    .font(inputFont)
                                    .foregroundColor(Palette.input.faintText)
                            }
                        }
                        .onTapGesture {
                            // Allow click on placeHolder to activate picker
                            pickerAction?()
                        }
                    }
                }
                .frame(minWidth: (minWidth ?? width), maxWidth: width)
                Spacer(minLength: 1)
            }
        }
        .frame(minWidth: ((minWidth ?? width) + leadingSpace + (inlineTitle ? inlineTitleWidth : 0)), maxWidth: (width + leadingSpace + (inlineTitle ? inlineTitleWidth : 0))).layoutPriority(1)
        .font(inputFont)
        .frame(height: height + topSpace + (title == nil || inlineTitle ? 0 : 20) + (inlineTitle && message != nil ? 14 : 0))
        .debugLayout("Input", debugLayout)
    }
    
    func pickerButton(width: CGFloat, height: CGFloat, pickerAction: @escaping ()->()) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            let spacing: CGFloat = 2.0
            Spacer().frame(height: spacing * 2)
            HStack(spacing: 0) {
                Spacer().frame(width: spacing)
                HStack(spacing: 0) {
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .frame(width: width - (2 * spacing), height: height - (2 * spacing))
                        .background(Palette.pickerButton.background)
                        .foregroundColor(Palette.pickerButton.text)
                        .bold()
                        .cornerRadius(cornerRadius)
                        .font(pickerFont)
                    Spacer()
                }
                Spacer().frame(width: spacing)
            }
            Spacer().frame(height: spacing * 2)
        }
        .onTapGesture {
            pickerAction()
        }
    }
}
