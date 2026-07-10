check_virt() {
	print_info "Cek jenis virtualisasi"
	if command -v systemd-detect-virt &>/dev/null && [[ "$(systemd-detect-virt)" == "openvz" ]]; then
		print_error "Terdeteksi OpenVZ. Tipe virtualisasi ini tidak didukung."
		rm -f "$0"
		exit 1
	fi
}
