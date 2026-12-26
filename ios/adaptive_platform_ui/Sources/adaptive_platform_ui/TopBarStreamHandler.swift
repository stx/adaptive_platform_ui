import Flutter
import UIKit

/// Streams where UIKit puts a top bar in this window
/// (the bar layout region of iOS 27.1, see `BarLayoutRegion`) to Dart,
/// as `{top, right}`: the bar's top and how far in from the right edge it ends,
/// both in points, or "unsupported" before iOS 27.1.
///
/// On the open iPhone Duo in portrait the safe area starts below the status
/// island (82 pt), but system bars sit in the island's row, so the bar's top
/// is well above the safe area. On other iPhones it equals the safe area top.
/// The island takes more of that row with every Live Activity, which moves the
/// bar's right end in.
final class TopBarStreamHandler: NSObject, FlutterStreamHandler {
    /// The height of the bar the region is requested for.
    private static let barExtent: CGFloat = 44

    private let registrar: FlutterPluginRegistrar
    private var sink: FlutterEventSink?
    private var observer: EdgeObserverView?
    private var lastSent: NSObject?
    private var generation = 0

    init(registrar: FlutterPluginRegistrar) {
        self.registrar = registrar
        super.init()
    }

    func onListen(
        withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
    ) -> FlutterError? {
        generation += 1
        observer?.removeFromSuperview()
        observer = nil
        lastSent = nil
        sink = events
        attach(attempt: 0, generation: generation)
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        generation += 1
        observer?.removeFromSuperview()
        observer = nil
        sink = nil
        lastSent = nil
        return nil
    }

    /// Retries until the Flutter view is in a window, like VerticalBarEdgeStreamHandler.
    private func attach(attempt: Int, generation: Int) {
        guard generation == self.generation, sink != nil, observer == nil else { return }
        guard let host = registrar.viewController?.view, host.window != nil else {
            DispatchQueue.main.asyncAfter(deadline: .now() + (attempt < 20 ? 0.05 : 0.5)) { [weak self] in
                self?.attach(attempt: attempt + 1, generation: generation)
            }
            return
        }
        let view = EdgeObserverView(frame: host.bounds)
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        // UIKit also lays this view out again when a Live Activity changes the
        // region while the app is in front.
        view.onChange = { [weak self] v in self?.send(Self.reading(of: v)) }
        host.insertSubview(view, at: 0)
        observer = view
        send(Self.reading(of: view))
    }

    private func send(_ value: NSObject) {
        if value == lastSent { return }
        lastSent = value
        sink?(value)
    }

    private static func reading(of view: UIView) -> NSObject {
        guard let insets = BarLayoutRegion.edgeInsets(in: view, edge: .top, extent: barExtent) else {
            return "unsupported" as NSString
        }
        return ["top": Double(insets.top), "right": Double(insets.right)] as NSDictionary
    }
}
