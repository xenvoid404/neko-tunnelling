setup_dropbear() {
	print_info "Instal dropbear"
	export DEBIAN_FRONTEND=noninteractive
	apt install -yq dropbear
	sleep 2
	systemctl stop dropbear 2>/dev/null || true

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/bin/dropbear2019" -o /usr/sbin/dropbear
	chmod +x /usr/sbin/dropbear
	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/dropbear" -o /etc/default/dropbear
	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/banner.why" -o /etc/banner.why
	echo "/bin/false" >>/etc/shells

	systemctl restart dropbear 2>/dev/null || true
	systemctl enable dropbear &>/dev/null

	if systemctl is-active --quiet dropbear; then
		print_success "Dropbear aktif."
	else
		print_error "Service dropbear gagal jalan. Log terakhir:"
		journalctl -u dropbear -n 15 --no-pager || true
		rm -f "$0"
		exit 1
	fi
}
