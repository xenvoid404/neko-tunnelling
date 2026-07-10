check_root() {
	print_info "Cek hak akses"
	if [[ $EUID -ne 0 ]]; then
		print_error "Jalankan sebagai root ya, pakai sudo atau login root langsung."
		rm -f "$0"
		exit 1
	fi
}
