//
//  Input Date.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 06/12/2026.
//

import SwiftUI

struct InputDate : View {
    var title: String
    var titleWidth: CGFloat = 150
    @Binding var date: Date
    var onChange: ((Date)->())? = nil
    
    @State private var datePickerPresented = false
    
    var body: some View {

        HStack {
            Button {
                datePickerPresented.toggle()
            } label: {
                Display(title: title, field: date.toString(format: "d MMMM yyyy"), width: 150, cornerRadius: 10, inlineTitle: true, inlineTitleWidth: titleWidth)
                    .id(date)
                    .popover(isPresented: $datePickerPresented, attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
                        DatePicker("", selection: $date, in: ...Date(), displayedComponents: .date)
                            .focusEffectDisabled()
                            .datePickerStyle(.graphical)
                            .padding()
                            .font(inputFont)
                            .onChange(of: date) { _, newValue in
                                date = Date.startOfDay(from: newValue)!
                                datePickerPresented = false
                                onChange?(date)
                            }
                            .controlSize(.large)
                    }
            }
            .buttonStyle(.plain)
        }
    }
}
