setup_swap() {
	print_info "Konfigurasi swap ram"

	local current_swap_mb
	current_swap_mb=$(free -m | awk '/^Swap:/ {print $2}')
	local target_swap_mb=2048

	if ((current_swap_mb < target_swap_mb)); then
		local deficit_mb=$((target_swap_mb - current_swap_mb))
		local file_index=1

		while ((deficit_mb > 0)); do
			local size_mb=$deficit_mb
			if ((size_mb > 1024)); then
				size_mb=1024
			fi

			local swap_file="/swapfile${file_index}"
			while [[ -f "$swap_file" ]]; do
				((file_index++))
				swap_file="/swapfile${file_index}"
			done

			dd if=/dev/zero of="$swap_file" bs=1M count="$size_mb" status=progress
			chmod 600 "$swap_file"
			mkswap "$swap_file"
			swapon "$swap_file"

			if ! grep -q "$swap_file" /etc/fstab; then
				echo "$swap_file none swap sw 0 0" >>/etc/fstab
			fi

			deficit_mb=$((deficit_mb - size_mb))
			((file_index++))
		done
	fi

	local swap_level=60
	sysctl vm.swappiness=${swap_level} >/dev/null 2>&1 || true

	if grep -q "^vm.swappiness" /etc/sysctl.conf; then
		sed -i "s/^vm.swappiness.*/vm.swappiness=${swap_level}/" /etc/sysctl.conf
	else
		echo "vm.swappiness=${swap_level}" >>/etc/sysctl.conf
	fi

	print_success "Swap ram berhasil diatur."
}
