setup_haproxy() {
	print_info "Instal HAProxy"
	export DEBIAN_FRONTEND=noninteractive
	apt install -yq haproxy
	sleep 2
	systemctl stop haproxy 2>/dev/null || true

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/haproxy.cfg" -o /etc/haproxy/haproxy.cfg

	haproxy -c -f /etc/haproxy/haproxy.cfg || {
		print_error "Konfigurasi haproxy tidak valid."
		rm -f "$0"
		exit 1
	}

	systemctl restart haproxy 2>/dev/null || true
	systemctl enable haproxy &>/dev/null

	if systemctl is-active --quiet haproxy; then
		print_success "Haproxy aktif."
	else
		print_error "Service haproxy gagal jalan. Log terakhir:"
		journalctl -u haproxy -n 15 --no-pager || true
		rm -f "$0"
		exit 1
	fi
}
