setup_xray() {
	print_info "Instal Xray"
	systemctl stop xray 2>/dev/null || true

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/bin/xray" -o /usr/local/bin/xray
	chmod +x /usr/local/bin/xray

	mkdir -p /etc/xray/conf.d
	mkdir -p /var/log/xray
	touch /var/log/xray/access.log
	touch /var/log/xray/error.log

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/xray.zip" -o /tmp/xray.zip
	unzip -oq /tmp/xray.zip -d /etc/xray/conf.d/
	rm -f /tmp/xray.zip

	local test_uuid
	test_uuid=$(cat /proc/sys/kernel/random/uuid)

	local f
	for f in \
		"05-quantix.json|.inbounds[].settings.clients += [{\"id\": \$uuid, \"alterId\": 0, \"email\": \"tester_vmess\"}]|uuid|$test_uuid" \
		"06-spectrum.json|.inbounds[].settings.clients += [{\"id\": \$uuid, \"email\": \"tester_vless\"}]|uuid|$test_uuid" \
		"07-cipheron.json|.inbounds[].settings.clients += [{\"password\": \$uuid, \"email\": \"tester_trojan\"}]|uuid|$test_uuid"; do
		local file="/etc/xray/conf.d/${f%%|*}"
		local rest="${f#*|}"
		local jqexpr="${rest%%|*}"
		rest="${rest#*|}"
		local argname="${rest%%|*}"
		local argval="${rest#*|}"

		if [[ -f "$file" ]]; then
			jq --arg "$argname" "$argval" "$jqexpr" "$file" >"${file}.tmp" && mv "${file}.tmp" "$file"
		fi
	done

	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/config/systemd/xray.service" -o /etc/systemd/system/xray.service

	systemctl daemon-reload
	systemctl restart xray 2>/dev/null || true
	systemctl enable xray &>/dev/null

	if systemctl is-active --quiet xray; then
		print_success "Xray aktif."
	else
		print_error "Service xray gagal jalan. Log terakhir:"
		journalctl -u xray -n 15 --no-pager || true
		rm -f "$0"
		exit 1
	fi
}
