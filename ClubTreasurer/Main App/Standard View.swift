//
//  Standard View.swift
//  Bridge Score
//
//  Created by Marc Shearer on 02/03/2021.
//

import SwiftUI

struct StandardView <Content> : View where Content : View {
    private var messageBox = MessageBox.shared
    var slideInId: UUID?
    var path: Binding<NavigationPath>?
    var navigation: Bool
    var animate = false
    var debugLines: Int?
    var debugLineSpacing: CGFloat?
    var content: ()->Content
    var info: String
    var backgroundColor: PaletteColor

    init(_ info: String, slideInId: UUID? = nil, navigation: Bool = false, path: Binding<NavigationPath>? = nil, animate: Bool = false, backgroundColor: PaletteColor = Palette.background, debugLines: Int? = nil, debugLineSpacing: CGFloat? = 10, @ViewBuilder content: @escaping ()->Content) {
        self.info = info
        self.slideInId = slideInId
        self.navigation = navigation
        self.animate = animate
        self.backgroundColor = backgroundColor
        self.debugLines = debugLines
        self.debugLineSpacing = debugLineSpacing
        self.content = content
        self.path = path
    }
        
    var body: some View {
        if navigation {
            if let path = path {
                NavigationStack(path: path) {
                    contentView()
                        .buttonStyle(.plain)
                }
                .navigationViewStyle(IosStackNavigationViewStyle())
            } else {
                NavigationStack() {
                    contentView()
                        .buttonStyle(.plain)
                }
                .navigationViewStyle(IosStackNavigationViewStyle())
            }
        } else {
            contentView()
                .buttonStyle(.plain)
        }
    }
    
    private func contentView() -> some View {
        GeometryReader { (geometry) in
            ZStack {
                backgroundColor.background
                    .ignoresSafeArea()
                
                VStack {
                    Spacer().frame(height: geometry.safeAreaInsets.top)
                    self.content()
                }
                .ignoresSafeArea(edges: .vertical)
                if let slideInId = slideInId {
                    SlideInMenuView(id: slideInId)
                }
                if messageBox.isShown {
                    Palette.maskBackground
                        .ignoresSafeArea(edges: .all)
                    VStack() {
                        Spacer()
                        HStack {
                            Spacer()
                            let width = min(geometry.size.width - 40, 400)
                            let height = min(geometry.size.height - 40, MessageBox.shared.height ?? 250)
                            MessageBoxView(showIcon: width >= 400)
                                .frame(width: width, height: height)
                                .cornerRadius(20)
                            Spacer()
                        }
                        Spacer()
                    }
                }
                if let debugLines = debugLines, let debugLineSpacing = debugLineSpacing {
                    HStack(spacing: 0) {
                        ForEach(0..<debugLines, id: \.self) { _ in
                            HStack(spacing: 0) {
                                Spacer()
                                Rectangle()
                                    .fill(Color.black).opacity(0.1)
                                    .frame(width: 1)
                            }.frame(width: debugLineSpacing)
                        }
                        Spacer()
                    }
                }
            }
            .animation(animate || messageBox.isShown ? .easeInOut(duration: 1.0) : .none, value: messageBox.isShown)
            .noNavigationBar
        }
    }
}

struct PopupStandardView <Content> : View where Content : View {
    private var messageBox = MessageBox.shared
    var slideInId: UUID?
    var navigation: Bool
    var animate = false
    var content: ()->Content
    var info: String
    var debugLines: Int?
    var debugLineSpacing: CGFloat?
    var backgroundColor: PaletteColor

    init(_ info: String, slideInId: UUID? = nil, navigation: Bool = false, animate: Bool = false, backgroundColor: PaletteColor = Palette.background, debugLines: Int? = nil, debugLineSpacing: CGFloat? = 10, @ViewBuilder content: @escaping ()->Content) {
        self.info = info
        self.slideInId = slideInId
        self.navigation = navigation
        self.animate = animate
        self.backgroundColor = backgroundColor
        self.debugLines = debugLines
        self.debugLineSpacing = debugLineSpacing
        self.content = content
    }
        
    var body: some View {
        if navigation {
            NavigationStack {
                contentView()
            }
            .navigationViewStyle(IosStackNavigationViewStyle())
        } else {
            contentView()
        }
    }
    
    private func contentView() -> some View {
        GeometryReader { (geometry) in
            ZStack {
                VStack(spacing: 0) {
                    Spacer().frame(height: geometry.safeAreaInsets.top)
                    self.content()
                }
                .ignoresSafeArea(edges: .vertical)
                if let slideInId = slideInId {
                    SlideInMenuView(id: slideInId)
                }
                if messageBox.isShown {
                    Palette.maskBackground
                        .ignoresSafeArea(edges: .all)
                    VStack() {
                        Spacer()
                        HStack {
                            Spacer()
                            let width = min(geometry.size.width - 40, 400)
                            let height = min(geometry.size.height - 40, 250)
                            MessageBoxView(showIcon: width >= 400)
                                .frame(width: width, height: height)
                                .cornerRadius(20)
                            Spacer()
                        }
                        Spacer()
                    }
                }
                if let debugLines = debugLines, let debugLineSpacing = debugLineSpacing {
                    HStack {
                        ForEach(0..<debugLines, id: \.self) { _ in
                            HStack {
                                Spacer().frame(width: debugLineSpacing)
                                Rectangle()
                                    .fill(Color.black).opacity(0.1)
                                    .frame(width: 1)
                            }
                        }
                        Spacer()
                    }
                }
            }
         }
        .animation(animate || messageBox.isShown ? .easeInOut(duration: 1.0) : .none, value: messageBox.isShown)
    }
}
