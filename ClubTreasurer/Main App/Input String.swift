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
    var leadingSpace: CGFloat = 0
    var height: CGFloat = inputDefaultHeight
    var width: CGFloat = 1000
    var lineLimit: Int = 1
    var minWidth: CGFloat? = nil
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
    var pickerAction: (()->())?
    var onKeyPress: ((KeyPress)->(KeyPress.Result, String?))?
    var detectKeys: Set<KeyEquivalent>?
    var onChange: ((String)->())?
    var onLoseFocus: ((String)->())?
    @State private var selection: TextSelection?

    var body: some View {
        let pickerWidth: CGFloat = (pickerAction == nil ? 0 : inputDefaultHeight * 0.95)
        VStack(spacing: 0) {
            if title != nil && !inlineTitle {
                InputTitle(title: title, message: message, messageOffset: messageOffset, topSpace: topSpace, isEnabled: isEnabled)
                    .frame(width: width + (inlineTitle ? inlineTitleWidth : 0) + leadingSpace + 67)
                Spacer().frame(height: 8)
            } else {
                Spacer().frame(height: topSpace)
            }
            HStack {
                Spacer().frame(width: leadingSpace)
                if title != nil && inlineTitle {
                    HStack {
                        Text(title!)
                            .font(inputFont)
                        Spacer()
                    }
                    .frame(width: inlineTitleWidth)
                }
                ZStack(alignment: .leading){
                    HStack {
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
                            HStack {
                                Spacer().frame(width: descOffset)
                                HStack {
                                    Text(desc)
                                        .font(lookupFont)
                                        .foregroundColor(Palette.input.themeText)
                                        .truncationMode(.tail)
                                    Spacer()
                                }
                                .frame(minWidth: (minWidth ?? width) - descOffset - pickerWidth, maxWidth:  width - descOffset - pickerWidth)
                            }
                        }
                    }
                    if let pickerAction = pickerAction, isEnabled {
                        HStack {
                            Spacer()
                            pickerButton(width: pickerWidth, height: height, pickerAction: pickerAction)
                                .frame(width: pickerWidth, height: height)
                        }
                    }
                    if field.isEmpty && placeHolder != "" && (pickerAction == nil || !isReadOnly || !isEnabled) {
                        VStack {
                            HStack {
                                Spacer().frame(width: 10)
                                LeadingClickableText(placeHolder)
                                    .font(inputFont)
                                    .foregroundColor(Palette.input.faintText)
                            }
                        }
                    }
                    HStack {
                        if secure {
                            VStack {
                                Spacer().frame(height: (MyApp.target == .macOS ? 2 :10))
                                SecureField("", text: $field)
                                    .font(inputFont)
                                    .onChange(of: field, initial: false) { (_, value) in
                                        if let limitText = limitText, value.count > limitText {
                                            field = String(value.prefix(limitText))
                                        }
                                        onChange?(value)
                                    }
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
                                Spacer()
                            }
                        } else if useTextEditor {
                            VStack {
                                if isEnabled && !isReadOnly {
                                    TextEditor(text: $field)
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
                                } else {
                                    VStack {
                                        Spacer()
                                        HStack {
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
                                }
                            }
                            .font(inputFont)
                            .frame(height: height)
                        } else {
                            BorderlessTextField(text: $field, selection: $selection)
                                .font(inputFont)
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
                            Spacer()
                        }
                    }
                    if field.isEmpty && placeHolder != "" && pickerAction != nil && isReadOnly && isEnabled {
                        VStack {
                            HStack {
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
            }
        }
        .frame(height: height + topSpace + (title == nil || inlineTitle ? 0 : 20))
        .onAppear {
            desc?.wrappedValue = "Invalid Expense Code"
        }
    }
    
    func pickerButton(width: CGFloat, height: CGFloat, pickerAction: @escaping ()->()) -> some View {
        VStack {
            let spacing: CGFloat = 2.0
            Spacer().frame(height: spacing * 2)
            HStack {
                Spacer().frame(width: spacing)
                HStack {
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
