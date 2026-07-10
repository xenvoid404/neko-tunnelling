check_internet() {
	print_info "Cek koneksi internet"
	if ping -c1 -W2 1.1.1.1 &>/dev/null || ping -c1 -W2 8.8.8.8 &>/dev/null; then
		return 0
	fi

	echo "nameserver 1.1.1.1" >>/etc/resolv.conf
	echo "nameserver 8.8.8.8" >>/etc/resolv.conf

	if ping -c1 -W2 8.8.8.8 &>/dev/null; then
		print_success "Internet tersedia"
	else
		print_error "Tidak ada koneksi internet. Cek jaringan VPS."
		rm -f "$0"
		exit 1
	fi
}
