setup_first() {
	print_info "Konfigurasi dasar sistem"
	export DEBIAN_FRONTEND=noninteractive

	apt remove --purge -yq apache2 &>/dev/null || true
	apt update -yq
	apt install -yq python3 curl jq wget screen unzip openssl vnstat ca-certificates
	apt autoremove -yq &>/dev/null
	apt clean -q

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/bin/neofetch" -o /usr/local/bin/neofetch
	chmod +x /usr/local/bin/neofetch
	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/.profile" -o /root/.profile
	cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/sshd_config" -o /etc/ssh/sshd_config

	if ! sshd -t; then
		print_error "Konfigurasi sshd tidak valid!"
		print_warning "Melakukan rollback agar ssh tidak terkunci..."
		mv /etc/ssh/sshd_config.bak /etc/ssh/sshd_config
		rm -f "$0"
		exit 1
	fi

	rm -f /etc/ssh/sshd_config.bak
	systemctl restart sshd 2>/dev/null || true
	print_success "Setup dasar selesai."
}
