setup_final() {
	print_info "Instal menu"
	curl -sSfL --connect-timeout 15 "${GH_RAW_REPO}/assets/bin/menu" /usr/local/bin/menu
	chmod +x /usr/local/bin/menu
	print_success "Menu berhasil di install"
}
