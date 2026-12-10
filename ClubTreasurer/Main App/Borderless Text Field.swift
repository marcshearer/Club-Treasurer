//
//  Borderless Text Field.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 08/12/2026.
//

import SwiftUI

struct BorderlessTextField: NSViewRepresentable {
    @Environment(\.fontResolutionContext) var fontContext
    @Binding var text: String
    var selection: Binding<TextSelection?>? = nil
    var font: Font
    var alignment: NSTextAlignment = .left

    func makeNSView(context: Context) -> NSTextField {
        let textField = FocusableTextField()
        textField.isBordered = false
        textField.drawsBackground = false
        textField.focusRingType = .none
        let resolved = font.resolve(in: fontContext)
        let nsFont = resolved.ctFont as NSFont
        textField.font = nsFont
        textField.alignment = alignment
        textField.cell?.sendsActionOnEndEditing = true
        textField.delegate = context.coordinator
        textField.usesSingleLineMode = true
        textField.lineBreakMode = .byClipping
        textField.cell?.isScrollable = true
        textField.cell?.wraps = false
        context.coordinator.attachSelectionObserver(to: textField)
        return textField
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        // Keep coordinator's parent reference up to date on every SwiftUI render
        context.coordinator.parent = self

        let wasEnabled = nsView.isEnabled
        let nowEnabled = context.environment.isEnabled
        
        nsView.isEnabled = nowEnabled
        nsView.isEditable = nowEnabled
        nsView.isSelectable = nowEnabled
        
        // If re-enabled while/before tabbing in, ensure AppKit's field editor restarts its cursor blink timer
        if !wasEnabled && nowEnabled {
            DispatchQueue.main.async {
                if let editor = nsView.currentEditor() as? NSTextView {
                    editor.updateInsertionPointStateAndRestartTimer(true)
                }
            }
        }
        
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
        let resolved = font.resolve(in: fontContext)
        let nsFont = resolved.ctFont as NSFont
        nsView.font = nsFont
        nsView.alignment = alignment

        // Sync SwiftUI TextSelection -> AppKit NSTextView.selectedRange
        guard let selectionBinding = selection,
              let editor = nsView.currentEditor() as? NSTextView,
              !context.coordinator.isUpdatingSelection else { return }

        if let textSelection = selectionBinding.wrappedValue,
           case .selection(let range) = textSelection.indices {
            if range.lowerBound >= text.startIndex && range.upperBound <= text.endIndex {
                let start = text.distance(from: text.startIndex, to: range.lowerBound)
                let length = text.distance(from: range.lowerBound, to: range.upperBound)
                let nsRange = NSRange(location: start, length: length)
                
                if editor.selectedRange() != nsRange {
                    context.coordinator.isUpdatingSelection = true
                    editor.setSelectedRange(nsRange)
                    context.coordinator.isUpdatingSelection = false
                }
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: BorderlessTextField
        var isUpdatingSelection = false
        private var selectionObserver: NSObjectProtocol?

        init(_ parent: BorderlessTextField) {
            self.parent = parent
        }

        deinit {
            if let selectionObserver {
                NotificationCenter.default.removeObserver(selectionObserver)
            }
        }

        func attachSelectionObserver(to textField: NSTextField) {
            selectionObserver = NotificationCenter.default.addObserver(
                forName: NSTextView.didChangeSelectionNotification,
                object: nil,
                queue: .main
            ) { [weak self, weak textField] notification in
                guard let self,
                      let textField,
                      let editor = notification.object as? NSTextView,
                      editor === textField.currentEditor() else { return }
                self.syncSelectionFromEditor(editor)
            }
        }
        
        func controlTextDidBeginEditing(_ obj: Notification) {
            guard let textField = obj.object as? NSTextField,
                  let editor = textField.currentEditor() as? NSTextView else { return }
            DispatchQueue.main.async {
                editor.updateInsertionPointStateAndRestartTimer(true)
            }
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let textField = obj.object as? NSTextField else { return }
            parent.text = textField.stringValue
            syncSelectionFromEditor(textField.currentEditor() as? NSTextView)
        }

        private func syncSelectionFromEditor(_ editor: NSTextView?) {
            guard let editor,
                  let selectionBinding = parent.selection,
                  !isUpdatingSelection else { return }

            let nsRange = editor.selectedRange()
            let currentText = editor.string
            guard let start = currentText.index(currentText.startIndex, offsetBy: nsRange.location, limitedBy: currentText.endIndex),
                  let end = currentText.index(start, offsetBy: nsRange.length, limitedBy: currentText.endIndex) else { return }

            isUpdatingSelection = true
            Task { @MainActor in
                selectionBinding.wrappedValue = TextSelection(range: end..<end)
                isUpdatingSelection = false
            }
        }
    }
}

class FocusableTextField: NSTextField {
    override func becomeFirstResponder() -> Bool {
        print("Tab focused: \(self.stringValue)")
        let became = super.becomeFirstResponder()
        if became, isEditable, isEnabled {
            DispatchQueue.main.async { [weak self] in
                guard let self, self.window?.firstResponder == self || self.currentEditor() != nil else { return }
                // Forces AppKit to attach currentEditor() (NSTextView) immediately on Tab focus
                if self.currentEditor() == nil {
                    self.selectText(nil)
                }
                if let editor = self.currentEditor() as? NSTextView {
                    editor.textContainerInset = NSSize(width: 2, height: 0)
                    editor.insertionPointColor = self.textColor ?? .labelColor
                    editor.updateInsertionPointStateAndRestartTimer(true)
                }
            }
        }
        return became
    }
}
