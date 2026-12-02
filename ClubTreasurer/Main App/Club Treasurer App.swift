import SwiftUI

@main struct ClubTreasurerApp : App {
    public let context = PersistenceController.shared.container.viewContext
    
    init() {
        CoreData.context = context
        
        MyApp.shared.start()
    }
    
    var body: some Scene {
        MyScene()
    }
}

struct MyScene: Scene {
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some Scene {
        WindowGroup {
                RootView()
                .onReceive(NotificationCenter.default.publisher(for: NSTextView.didChangeSelectionNotification)) { notification in
                    // Set selection to end of field rather than all
                    guard let textView = notification.object as? NSTextView,
                          textView.isFieldEditor, // Ensures this only affects TextFields, not multi-line TextEditors
                          !textView.string.isEmpty,
                          textView.selectedRange == NSRange(location: 0, length: textView.string.count)
                    else { return }

                    DispatchQueue.main.async {
                        textView.setSelectedRange(NSRange(location: textView.string.count, length: 0))
                    }
                }
                .focusEffectDisabled(true)
                .frame(minWidth: 800, maxWidth: .infinity, minHeight: 600, maxHeight: .infinity)
#if os(macOS)
                .background(TitleBarZoomMonitor().frame(width: 0, height: 0))
#endif
        }
        .windowStyle(.hiddenTitleBar)
        .onChange(of: scenePhase, initial: false) { (_, phase) in
            if phase == .active {
                
            }
        }
    }
}

#if os(macOS)
import SwiftUI
import AppKit

struct TitleBarZoomMonitor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            context.coordinator.attach(to: window)
        }
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {}
    
    func makeCoordinator() -> Coordinator { Coordinator() }
    
    class Coordinator {
        private var monitor: Any?
        
        func attach(to window: NSWindow) {
            guard monitor == nil else { return }
            
            monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak window] event in
                guard let window = window,
                      event.window === window,
                      event.clickCount == 2 else {
                    return event
                }
                
                // Distance from the very top edge of the window
                let distanceFromTop = window.frame.height - event.locationInWindow.y
                
                // Only trigger in the top 32pt strip, past the traffic lights (x > 75)
                if distanceFromTop >= 0 && distanceFromTop <= 32 && event.locationInWindow.x > 75 {
                    let action = UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") ?? "Maximize"

                    switch action {
                    case "Minimize":
                        window.miniaturize(nil)
                        return nil
                    case "None":
                        return event
                    default:
                        window.zoom(nil)
                        return nil
                    }
                }
                
                return event
            }
        }
        
        deinit {
            if let monitor = monitor {
                NSEvent.removeMonitor(monitor)
            }
        }
    }
}
#endif
