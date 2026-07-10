check_os() {
	print_info "Cek sistem operasi"
	if [[ ! -f /etc/os-release ]]; then
		print_error "Tidak bisa mendeteksi OS (/etc/os-release tidak ada)."
		rm -f "$0"
		exit 1
	fi
	# shellcheck disable=SC1091
	source /etc/os-release
	local os_id="$ID" major="${VERSION_ID%%.*}"

	case "$os_id" in
	ubuntu)
		((major >= 22)) || {
			print_error "Butuh Ubuntu 22.04 ke atas, ini $VERSION_ID."
			rm -f "$0"
			exit 1
		}
		;;
	debian)
		((major >= 11)) || {
			print_error "Butuh Debian 11 ke atas, ini $VERSION_ID."
			rm -f "$0"
			exit 1
		}
		;;
	*)
		print_error "OS tidak didukung: $os_id"
		rm -f "$0"
		exit 1
		;;
	esac
	print_success "$os_id $VERSION_ID, amd64 — kompatibel."
}
