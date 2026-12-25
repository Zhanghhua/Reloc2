import NetworkExtension
import Relocmobile

// VPN 模式：隧道本身不转发任何数据包（只声明一条基准测试网段的假路由），
// 唯一作用是通过 NEProxySettings 发布全系统生效的代理设置——
// 仅 5 个 Apple/高德定位域名走扩展进程内的本地 MITM 代理，其余流量直通。
// 因此 Wi-Fi 与蜂窝下都生效，无需手动配置 Wi-Fi 代理。
final class PacketTunnelProvider: NEPacketTunnelProvider {

    private let proxyPort = 8463
    private let uiPort = 8464
    private let appGroup = "group.com.zhanghhua.reloc"
    private let interceptDomains = [
        "gs-loc.apple.com",
        "gs-loc-cn.apple.com",
        "gsp-ssl.ls.apple.com",
        "bluedot.is.autonavi.com",
        "bluedot.is.autonavi.com.gds.alibabadns.com",
    ]

    override func startTunnel(options: [String: NSObject]?,
                              completionHandler: @escaping (Error?) -> Void) {
        // 状态文件放 App Groups 共享容器，主 App 选点页与扩展共用同一份坐标。
        let container = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroup)
        let statePath = container?
            .appendingPathComponent("reloc-state.json").path ?? ""
        var err: NSError?
        RelocmobileStart("127.0.0.1:\(proxyPort)", "127.0.0.1:\(uiPort)", statePath, &err)
        if let err {
            completionHandler(err)
            return
        }

        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "198.18.0.1")
        // 假路由：198.18.0.0/15 为 RFC2544 基准测试网段，无真实流量进入隧道，
        // 不读 packetFlow，其余流量全部直通，不影响网速与电量。
        let ipv4 = NEIPv4Settings(addresses: ["198.18.0.2"], subnetMasks: ["255.255.0.0"])
        ipv4.includedRoutes = [NEIPv4Route(destinationAddress: "198.18.0.0",
                                           subnetMask: "255.254.0.0")]
        settings.ipv4Settings = ipv4
        settings.mtu = 1500

        let proxy = NEProxySettings()
        let server = NEProxyServer(address: "127.0.0.1", port: proxyPort)
        proxy.httpEnabled = true
        proxy.httpServer = server
        proxy.httpsEnabled = true
        proxy.httpsServer = server
        // 只代理定位域名；matchDomains 是后缀匹配，未列出的域名不进代理。
        proxy.matchDomains = interceptDomains
        proxy.exceptionList = ["127.0.0.1", "localhost"]
        proxy.excludeSimpleHostnames = true
        settings.proxySettings = proxy

        setTunnelNetworkSettings(settings) { error in
            if error != nil { RelocmobileStop() }
            completionHandler(error)
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason,
                             completionHandler: @escaping () -> Void) {
        RelocmobileStop()
        completionHandler()
    }
}
