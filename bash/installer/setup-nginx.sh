setup_nginx() {
	print_info "Instal Nginx"
	export DEBIAN_FRONTEND=noninteractive
	apt install -yq nginx libnginx-mod-stream
	sleep 2
	systemctl stop nginx 2>/dev/null || true

	rm -rf /etc/nginx/*
	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/nginx.zip" -o /tmp/nginx.zip
	unzip -oq /tmp/nginx.zip -d /etc/nginx/
	rm -f /tmp/nginx.zip

	mkdir -p /etc/nginx/modules-enabled
	ln -sf /usr/share/nginx/modules-available/mod-stream.conf /etc/nginx/modules-enabled/50-mod-stream.conf

	local conf_file="/etc/nginx/conf.d/xiaoxi.conf"
	: >"$conf_file"
	echo "real_ip_header X-Forwarded-For;" >>"$conf_file"
	{
		curl -fsSL https://www.cloudflare.com/ips-v4 2>/dev/null | sed 's/^/set_real_ip_from /; s/$/;/'
		curl -fsSL https://www.cloudflare.com/ips-v6 2>/dev/null | sed 's/^/set_real_ip_from /; s/$/;/'
		curl -fsSL https://ip-ranges.amazonaws.com/ip-ranges.json 2>/dev/null | jq -r '.prefixes[] | select(.service=="CLOUDFRONT") | .ip_prefix' | sed 's/^/set_real_ip_from /; s/$/;/'
		curl -fsSL https://ip-ranges.amazonaws.com/ip-ranges.json 2>/dev/null | jq -r '.ipv6_prefixes[] | select(.service=="CLOUDFRONT") | .ipv6_prefix' | sed 's/^/set_real_ip_from /; s/$/;/'
		curl -fsSL https://api.fastly.com/public-ip-list 2>/dev/null | jq -r '.addresses[], .ipv6_addresses[]' | sed 's/^/set_real_ip_from /; s/$/;/'
	} >>"$conf_file" || print_warning "Sebagian IP range CDN gagal diambil, lanjut dengan yang berhasil."

	nginx -t || {
		print_error "Konfigurasi nginx tidak valid."
		rm -f "$0"
		exit 1
	}

	systemctl restart nginx 2>/dev/null || true
	systemctl enable nginx &>/dev/null

	if systemctl is-active --quiet nginx; then
		print_success "Nginx aktif."
	else
		print_error "Service nginx gagal jalan. Log terakhir:"
		journalctl -u nginx -n 15 --no-pager || true
		rm -f "$0"
		exit 1
	fi
}
