setup_wsproxy() {
	print_info "Instal proxy websocket"

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/ws-proxy.py" -o /usr/local/bin/ws-proxy.py
	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/systemd/ws-proxy.service" -o /etc/systemd/system/ws-proxy.service

	systemctl daemon-reload
	systemctl restart ws-proxy 2>/dev/null || true
	systemctl enable ws-proxy &>/dev/null

	if systemctl is-active --quiet ws-proxy; then
		print_success "Proxy websocket aktif"
	else
		print_error "Service proxy websocket gagal jalan. Log terakhir:"
		journalctl -u ws-proxy -n 15 --no-pager || true
		rm -f "$0"
		exit 1
	fi
}
