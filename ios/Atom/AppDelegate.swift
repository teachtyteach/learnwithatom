import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: "Main", sessionRole: session.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var web: WebViewController? { window?.rootViewController as? WebViewController }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        let web = WebViewController()
        if let item = options.shortcutItem { web.startPath = Self.path(for: item) }
        window.rootViewController = web
        window.makeKeyAndVisible()
        self.window = window
    }

    // Press and hold the app icon: Reading or Math
    func windowScene(_ windowScene: UIWindowScene, performActionFor item: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) {
        web?.open(path: Self.path(for: item))
        completionHandler(true)
    }

    private static func path(for item: UIApplicationShortcutItem) -> String {
        item.type.hasSuffix("math") ? "/math/" : "/read/"
    }
}
