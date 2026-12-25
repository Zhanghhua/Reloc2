import SwiftUI
import WebKit
import Relocmobile

@main
struct RelocApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var running = false
    @State private var message = "未启动"
    @State private var showPicker = false

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Text("Reloc 定位").font(.title2).bold()
                Text(message).foregroundColor(.secondary)
                Button(running ? "停止代理" : "启动代理") {
                    running ? stop() : start()
                }
                .buttonStyle(.borderedProminent)
                Button("打开选点页") { showPicker = true }
                    .disabled(!running)
                Text("""
                使用步骤：
                1. 点「启动代理」，保持 App 在前台
                2. 设置 → Wi-Fi → (i) → 配置代理 → 手动
                   服务器 127.0.0.1，端口 8463，认证关闭
                3. 回到 App 打开选点页，选点并储存
                4. 按选点页提示刷新定位
                5. 用完把配置代理改回关闭

                注意：iOS 会在 App 切后台后不久挂起它，
                代理随之中断；刷新定位期间请勿锁屏太久。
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

    private func start() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let state = docs.appendingPathComponent("reloc-state.json").path
        var err: NSError?
        RelocmobileStart("127.0.0.1:8463", "127.0.0.1:8464", state, &err)
        if let err {
            message = "启动失败：\(err.localizedDescription)"
        } else {
            running = true
            message = "运行中：代理 127.0.0.1:8463，选点页 127.0.0.1:8464"
        }
    }

    private func stop() {
        RelocmobileStop()
        running = false
        message = "已停止"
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
