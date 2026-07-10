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
	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/sshd_config" -o /tmp/sshd_config
	cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
	sed -e "s|__OPENSSH_PORT_1__|${OPENSSH_PORT_1}|g" \
		-e "s|__OPENSSH_PORT_2__|${OPENSSH_PORT_2}|g" \
		-e "s|__OPENSSH_PORT_3__|${OPENSSH_PORT_3}|g" \
		-e "s|__SSH_BANNER_PATH__|${SSH_BANNER_PATH}|g" \
		/tmp/sshd_config >/etc/ssh/sshd_config
	rm -f /tmp/sshd_config

	if ! sshd -t; then
		print_error "Konfigurasi sshd tidak valid!"
		print_warning "Melakukan rollback agar ssh tidak terkunci..."
		mv /etc/ssh/sshd_config.bak /etc/ssh/sshd_config
		exit 1
	fi

	rm -f /etc/ssh/sshd_config.bak
	systemctl restart sshd
	print_success "Setup dasar selesai."
}
