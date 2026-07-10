setup_warp() {
	print_info "Instal WARP (wireproxy)"
	systemctl stop wireproxy 2>/dev/null || true

	mkdir -p /etc/wireproxy
	pushd /etc/wireproxy >/dev/null

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/bin/wgcf" -o /usr/local/bin/wgcf
	chmod +x /usr/local/bin/wgcf
	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/bin/wireproxy" -o /usr/local/bin/wireproxy
	chmod +x /usr/local/bin/wireproxy

	local warp_ready=true

	if [[ ! -f wgcf-account.toml ]]; then
		local attempt=1
		local max_attempts=5
		local success=false

		while ((attempt <= max_attempts)); do
			if wgcf register --accept-tos --config wgcf-account.toml >/dev/null 2>&1; then
				success=true
				break
			fi
			print_warning "Gagal meregistrasi WARP (percobaan $attempt/$max_attempts). Menunggu 3 detik..."
			sleep 3
			((attempt++))
		done

		if [[ "$success" == false ]]; then
			warp_ready=false
		fi
	fi

	if [[ "$warp_ready" == true ]]; then
		wgcf generate --config wgcf-account.toml --profile wgcf-profile.conf >/dev/null 2>&1
	fi

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/warp.conf" -o /tmp/warp.conf
	local private_key public_key endpoint

	private_key=$(grep 'PrivateKey' wgcf-profile.conf 2>/dev/null | cut -d= -f2- | tr -d ' ') || true
	public_key=$(grep 'PublicKey' wgcf-profile.conf 2>/dev/null | cut -d= -f2- | tr -d ' ') || true
	endpoint=$(grep 'Endpoint' wgcf-profile.conf 2>/dev/null | cut -d= -f2- | tr -d ' ') || true

	if [[ -z "$private_key" || -z "$public_key" || -z "$endpoint" ]]; then
		private_key="ISI_MANUAL_PRIVATE_KEY_DISINI"
		public_key="ISI_MANUAL_PUBLIC_KEY_DISINI"
		endpoint="engage.cloudflareclient.com:2408"
		warp_ready=false
	fi

	sed -e "s|__PRIVATE_KEY__|${private_key}|g" \
		-e "s|__PUBLIC_KEY__|${public_key}|g" \
		-e "s|__ENDPOINT__|${endpoint}|g" \
		/tmp/warp.conf >warp.conf
	rm -f /tmp/warp.conf

	popd >/dev/null

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/systemd/wireproxy.service" -o /etc/systemd/system/wireproxy.service

	systemctl daemon-reload
	systemctl restart wireproxy 2>/dev/null || true
	systemctl enable wireproxy &>/dev/null

	if [[ "$warp_ready" == true ]]; then
		if systemctl is-active --quiet wireproxy; then
			print_success "WARP (wireproxy) aktif"
		else
			print_error "Service wireproxy gagal jalan. Log terakhir:"
			journalctl -u wireproxy -n 15 --no-pager || true
		fi
	else
		print_warning "Instalasi file WARP selesai, namun service tidak bisa menyala karena kredensial kosong."
		print_warning "Silakan isi manual di: /etc/wireproxy/warp.conf, lalu jalankan 'systemctl restart wireproxy'."
	fi
}
