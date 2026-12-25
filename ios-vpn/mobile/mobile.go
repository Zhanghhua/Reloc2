// Package relocmobile 是 Reloc2 核心的 gomobile 绑定层。
// 构建时由 scripts/prepare-mobile.sh 把仓库根目录的核心 .go 文件
// (除 main.go 与测试外) 复制进来并改包名为 relocmobile。
package relocmobile

import (
	"errors"
	"log"
	"net"
	"net/http"
	"sync"
	"time"
)

var (
	mu     sync.Mutex
	proxyL net.Listener
	uiL    net.Listener
	uiSrv  *http.Server
)

// Start 在本机启动代理 (proxyAddr) 与选点页 (uiAddr)。
// statePath 为坐标状态文件路径，应放在 App 沙盒 Documents 目录。
func Start(proxyAddr, uiAddr, statePath string) error {
	mu.Lock()
	defer mu.Unlock()
	if proxyL != nil {
		return errors.New("already running")
	}
	store := newStateStore(statePath, log.Printf)
	srv, err := newServer(serverConfig{logger: log.Default()}, store)
	if err != nil {
		return err
	}
	uiLn, err := net.Listen("tcp", uiAddr)
	if err != nil {
		return err
	}
	ln, err := net.Listen("tcp", proxyAddr)
	if err != nil {
		_ = uiLn.Close()
		return err
	}
	uiSrv = &http.Server{Handler: srv.uiHandler(), ReadHeaderTimeout: 10 * time.Second}
	go func() { _ = uiSrv.Serve(uiLn) }()
	go func() {
		for {
			conn, err := ln.Accept()
			if err != nil {
				return
			}
			go srv.handleProxyConn(conn)
		}
	}()
	proxyL, uiL = ln, uiLn
	return nil
}

// Stop 关闭代理与选点页。
func Stop() {
	mu.Lock()
	defer mu.Unlock()
	if proxyL != nil {
		_ = proxyL.Close()
		proxyL = nil
	}
	if uiSrv != nil {
		_ = uiSrv.Close()
		uiSrv = nil
	}
	if uiL != nil {
		_ = uiL.Close()
		uiL = nil
	}
}

// Running 返回代理是否在运行。
func Running() bool {
	mu.Lock()
	defer mu.Unlock()
	return proxyL != nil
}
