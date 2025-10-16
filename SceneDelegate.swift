import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = (scene as? UIWindowScene) else { return }

        let window = UIWindow(windowScene: scene)
        // Wiring
        let networkClient = URLSessionNetworkClient()
        let repository = DefaultHoldingsRepository(networkClient: networkClient)
        let viewModel = HoldingsViewModel(repository: repository)
        let vc = HoldingsViewController(viewModel: viewModel)
        let nav = UINavigationController(rootViewController: vc)
        window.rootViewController = nav
        self.window = window
        window.makeKeyAndVisible()
    }
}
