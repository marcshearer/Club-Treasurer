//
//  Inset View.swift
//  BridgeScore
//
//  Created by Marc Shearer on 26/01/2022.
//

import SwiftUI

struct InsetView <Content>: View where Content: View {
    var title: String?
    var color: PaletteColor
    var font: Font
    var padding: CGFloat = 10
    var topPadding: CGFloat?
    var bottomPadding: CGFloat?
    var content: Content

    init(title: String? = nil, color: PaletteColor = Palette.inset, font: Font = .body, @ViewBuilder content: ()->Content) {
        self.title = title
        self.color = color
        self.font = font
        self.content = content()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 10)
            if let title = title {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 0) {
                        Spacer().frame(width: 20)
                        Text(title.uppercased()).foregroundColor(Palette.alternate.faintText)
                        Spacer()
                    }
                    Spacer().frame(height: 4)
                }
            }
            HStack(spacing: 0) {
                Spacer().frame(width: 10)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 0) {
                        Spacer().frame(width: 5, height: 10)
                        content
                        Spacer().frame(width: 5, height: 10)
                    }
                }
                .padding(.top, topPadding ?? padding)
                .padding(.bottom, bottomPadding ?? padding)
                .background(color.background)
                .cornerRadius(10)
                Spacer()
            }
        }
        .foregroundColor(color.text)
        .font(font)
    }
}
