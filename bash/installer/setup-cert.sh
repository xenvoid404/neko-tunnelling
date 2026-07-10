setup_cert() {
	print_info "Unduh dan pasang acme.sh"
	if [[ ! -d "/root/.acme.sh" ]]; then
		local acme_email="admin@changeme-nekotun.com}"
		curl -s https://get.acme.sh | sh -s email="$acme_email" >/dev/null 2>&1 || true
		if [[ -f "/root/.acme.sh/acme.sh" ]]; then
			/root/.acme.sh/acme.sh --set-default-ca --server letsencrypt >/dev/null 2>&1 || true
			print_success "acme.sh berhasil dipasang (CA: Let's Encrypt)."
		else
			print_warning "Gagal memasang acme.sh secara otomatis."
		fi
	fi

	print_success "Buat sertifikat self-signed untuk HAProxy"
	mkdir -p /etc/haproxy/certs
	echo "changeme" >/root/.mydomain

	local tmp_key tmp_crt
	tmp_key="$(mktemp)"
	tmp_crt="$(mktemp)"

	openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
		-keyout "$tmp_key" -out "$tmp_crt" \
		-subj "/C=ID/ST=Local/L=Local/O=SSHWS/CN=changeme"

	cat "$tmp_crt" "$tmp_key" >/etc/haproxy/certs/haproxy.pem
	chmod 600 /etc/haproxy/certs/haproxy.pem
	rm -f "$tmp_key" "$tmp_crt"

	[[ -s /etc/haproxy/certs/haproxy.pem ]] || {
		print_error "Gagal membuat sertifikat gabungan."
		rm -f "$0"
		exit 1
	}
	print_success "Sertifikat siap"
}
