check_arch() {
	print_info "Cek arsitektur CPU"
	local arch
	arch=$(uname -m)
	if [[ "$arch" != "x86_64" ]]; then
		print_error "Arsitektur terdeteksi: $arch. Script ini hanya dibuat untuk amd64 (x86_64)."
		rm -f "$0"
		exit 1
	fi
}
