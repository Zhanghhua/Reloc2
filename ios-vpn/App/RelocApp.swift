import SwiftUI
import WebKit
import NetworkExtension

@main
struct RelocApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

// VPN 模式主 App：只负责开关 NETunnelProviderManager 与打开选点页。
// 代理核心跑在 Packet Tunnel 扩展进程内（系统常驻，不怕 App 切后台），
// 选点页由扩展在 127.0.0.1:8464 提供，坐标经 App Groups 共享。
final class VPNManager: ObservableObject {
    @Published var status: NEVPNStatus = .invalid
    @Published var message = "未启动"
    private var manager: NETunnelProviderManager?
    private let tunnelBundleId = "com.zhanghhua.reloc.tunnel"

    init() {
        NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange, object: nil, queue: .main) { [weak self] _ in
            self?.status = self?.manager?.connection.status ?? .invalid
        }
        load()
    }

    private func load() {
        NETunnelProviderManager.loadAllFromPreferences { [weak self] managers, _ in
            DispatchQueue.main.async {
                self?.manager = managers?.first
                self?.status = self?.manager?.connection.status ?? .invalid
            }
        }
    }

    func toggle() {
        status == .connected || status == .connecting ? stop() : start()
    }

    private func start() {
        let manager = self.manager ?? NETunnelProviderManager()
        let proto = NETunnelProviderProtocol()
        proto.providerBundleIdentifier = tunnelBundleId
        proto.serverAddress = "Reloc 本地定位"
        manager.protocolConfiguration = proto
        manager.localizedDescription = "Reloc 定位"
        manager.isEnabled = true
        manager.saveToPreferences { [weak self] error in
            if let error {
                DispatchQueue.main.async {
                    self?.message = "保存 VPN 配置失败：\(error.localizedDescription)"
                }
                return
            }
            manager.loadFromPreferences { _ in
                do {
                    try manager.connection.startVPNTunnel()
                    DispatchQueue.main.async {
                        self?.manager = manager
                        self?.message = "VPN 启动中，首次需在系统弹窗允许"
                    }
                } catch {
                    DispatchQueue.main.async {
                        self?.message = "启动失败：\(error.localizedDescription)"
                    }
                }
            }
        }
    }

    private func stop() {
        manager?.connection.stopVPNTunnel()
        message = "已停止"
    }
}

struct ContentView: View {
    @StateObject private var vpn = VPNManager()
    @State private var showPicker = false

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Text("Reloc 定位（VPN 模式）").font(.title2).bold()
                Text(vpn.message).foregroundColor(.secondary)
                Button(vpn.status == .connected ? "停止 VPN" : "启动 VPN") {
                    vpn.toggle()
                }
                .buttonStyle(.borderedProminent)
                Button("打开选点页") { showPicker = true }
                    .disabled(vpn.status != .connected)
                Text("""
                使用步骤：
                1. 点「启动 VPN」，首次在系统弹窗点允许
                2. 打开选点页，选点并储存，按提示刷新定位
                3. 不用改 Wi-Fi 代理，蜂窝网络下同样生效
                4. 用完点「停止 VPN」即可

                仅 5 个定位域名走本地代理，其余流量直通。
                仅改 Wi-Fi/基站网络定位，不是 GPS。
                已修复 CVE-2026-114015 的系统不可用。
                """)
                .font(.footnote)
                .frame(maxWidth: .infinity, alignment: .leading)
                Spacer()
            }
            .padding()
            .sheet(isPresented: $showPicker) {
                WebView(url: URL(string: "http://127.0.0.1:8464/")!)
            }
        }
    }
}

struct WebView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let v = WKWebView()
        v.load(URLRequest(url: url))
        return v
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
