set -euo pipefail

check_arch
check_root
check_virt
check_os
check_internet
setup_first
setup_swap
setup_dropbear
setup_wsproxy
setup_warp
setup_xray
setup_cert
setup_haproxy
setup_nginx
setup_final

echo -e ""
echo -e ""
print_success "Instalasi telah berhasil."
rm -f "$0"
echo -e ""
print_info "Sistem akan otomatis reboot dalam 10 detik..."
print_info "Atau tekan [Ctrl+C] untuk membatalkan reboot."

sleep 10
reboot
