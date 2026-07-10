setup_dropbear() {
	print_info "Instal dropbear"
	export DEBIAN_FRONTEND=noninteractive
	apt install -yq dropbear
	sleep 2
	systemctl stop dropbear 2>/dev/null || true

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/bin/dropbear2019" -o /usr/sbin/dropbear
	chmod +x /usr/sbin/dropbear

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/dropbear" -o /tmp/dropbear
	sed -e "s|__DROPBEAR_PORT_1__|${DROPBEAR_PORT_1}|g" \
		-e "s|__DROPBEAR_PORT_2__|${DROPBEAR_PORT_2}|g" \
		-e "s|__DROPBEAR_PORT_3__|${DROPBEAR_PORT_3}|g" \
		-e "s|__SSH_BANNER_PATH__|${SSH_BANNER_PATH}|g" \
		-e "s|__DROPBEAR_RECEIVE_WINDOW__|${DROPBEAR_RECEIVE_WINDOW}|g" \
		/tmp/dropbear >/etc/default/dropbear
	rm -f /tmp/dropbear

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/banner.why" "${SSH_BANNER_PATH}"

	systemctl restart dropbear
	systemctl enable dropbear &>/dev/null
	sleep 1
	if systemctl is-active --quiet dropbear; then
		print_success "Dropbear aktif."
	else
		print_error "Service dropbear gagal jalan. Log terakhir:"
		journalctl -u dropbear -n 15 --no-pager || true
		exit 1
	fi
}
