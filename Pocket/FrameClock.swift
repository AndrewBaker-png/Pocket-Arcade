import SwiftUI

// All rendering follows one display link. Removing the view during a pause,
// game over or app switch also stops the display's high-refresh request.
struct FrameClock: UIViewRepresentable {
    var highRefresh = false
    let tick: (TimeInterval) -> Void

    final class Driver: UIView {
        var highRefresh = false
        var tick: ((TimeInterval) -> Void)?
        private var link: CADisplayLink?
        private static let policyChanges = [Notification.Name.NSProcessInfoPowerStateDidChange,
                                            ProcessInfo.thermalStateDidChangeNotification, UIScreen.modeDidChangeNotification]

        override func didMoveToWindow() {
            super.didMoveToWindow()
            stop()
            guard let scene = window?.windowScene else { return }
            let selector = #selector(refresh(_:))
            let attached: CADisplayLink?
            if #available(iOS 27, *) {
                attached = scene.displayLink(target:self,selector:selector)
            } else {
                attached = scene.screen.displayLink(withTarget:self,selector:selector)
            }
            link = attached ?? CADisplayLink(target:self,selector:selector)
            if highRefresh {
                for name in Self.policyChanges {
                    NotificationCenter.default.addObserver(self, selector:#selector(policyChanged(_:)), name:name, object:nil)
                }
            }
            configure()
            link?.add(to:.main,forMode:.common)
        }

        @objc private nonisolated func policyChanged(_ note: Notification) {
            DispatchQueue.main.async { [weak self] in self?.configure() }
        }

        private func configure() {
            guard let screen = window?.windowScene?.screen, let link else { return }
            let info = ProcessInfo.processInfo
            let limited = info.isLowPowerModeEnabled || info.thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue
            let maxFPS = screen.maximumFramesPerSecond
            let preferred = Float(min(maxFPS > 0 ? maxFPS : 60, highRefresh && !limited ? 120 : 60))
            let minimum = min(preferred, preferred > 60 ? 80 : 30)
            link.preferredFrameRateRange = CAFrameRateRange(minimum:minimum, maximum:preferred, preferred:preferred)
        }

        @objc private func refresh(_ sender: CADisplayLink) {
            tick?(sender.targetTimestamp)
        }

        func stop() {
            for name in Self.policyChanges { NotificationCenter.default.removeObserver(self,name:name,object:nil) }
            link?.invalidate()
            link = nil
        }
    }

    func makeUIView(context: Context) -> Driver {
        let view = Driver()
        view.highRefresh = highRefresh
        return view
    }

    func updateUIView(_ view: Driver, context: Context) { view.tick = tick }

    static func dismantleUIView(_ view: Driver, coordinator: ()) {
        view.stop()
        view.tick = nil
    }
}
