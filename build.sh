#!/bin/bash

set -euo pipefail

DEV_DIR="/opt/nekotun-dev"
PROD_DIR="/opt/nekotun-prod"

INSTALLER_SRC="${DEV_DIR}/bash/install.sh"
INSTALLER_BIN="${PROD_DIR}/install"

MENU_SRC="${DEV_DIR}/bash/menu/main.sh"
MENU_BUNDLE="${DEV_DIR}/bash/menu/bundle.sh"
MENU_BIN="${PROD_DIR}/assets/bin/menu"

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

log_step() { echo -e "\n${BLUE}>>> $1${NC}"; }
log_info() { echo -e "  -> $1"; }
log_success() { echo -e "  ${GREEN}[OK]${NC} $1"; }
log_err() {
	echo -e "${RED}[!] $1${NC}" >&2
	exit 1
}

build_shc_binary() {
	local name="$1"
	local -n modules_ref="$2"
	local main_src="$3"
	local bundle_file="$4"
	local bin_output="$5"

	if [[ ! -f "${main_src}" ]]; then
		log_err "File utama ${name} (${main_src}) tidak ditemukan"
	fi

	>"${bundle_file}"
	echo "#!/bin/bash" >>"${bundle_file}"

	for mod in "${modules_ref[@]}"; do
		local mod_path="${DEV_DIR}/${mod}"
		if [[ -f "${mod_path}" ]]; then
			log_info "Menyisipkan modul: $mod"
			echo "# --- MODUL: $mod ---" >>"${bundle_file}"
			grep -v '^#!/bin/bash' "${mod_path}" >>"${bundle_file}" || true
			echo -e "\n" >>"${bundle_file}"
		else
			rm -f "${bundle_file}"
			log_err "Modul ${mod_path} tidak ditemukan!"
		fi
	done

	echo "# --- MAIN SCRIPT ---" >>"${bundle_file}"
	grep -v -E '^#!/bin/bash|^source.*\.sh' "${main_src}" >>"${bundle_file}" || true

	if shc -r -f "${bundle_file}" -o "${bin_output}"; then
		chmod +x "${bin_output}"
		rm -f "${bundle_file}" "${bundle_file}.x.c"
		log_success "Kompilasi ${name} sukses: ${bin_output}"
	else
		rm -f "${bundle_file}" "${bundle_file}.x.c"
		log_err "Gagal mengompilasi ${name}"
	fi
}

clean_prod_dir() {
	log_step "[1/4] Mengosongkan folder production (${PROD_DIR})..."
	mkdir -p "${PROD_DIR}"
	find "${PROD_DIR}" -mindepth 1 -maxdepth 1 ! -name ".git" -exec rm -rf {} +
	log_success "Folder berhasil dibersihkan (kecuali .git)"
}

migrate_assets() {
	log_step "[2/4] Migrasi assets untuk production..."
	mkdir -p "${PROD_DIR}/assets/"{badvpn,bin,config/systemd,dropbear,neofetch}

	pushd "${DEV_DIR}/assets/config/xray" >/dev/null
	zip -qr "${PROD_DIR}/assets/config/xray.zip" .
	popd >/dev/null

	cp -r "${DEV_DIR}/assets/badvpn/"* "${PROD_DIR}/assets/badvpn/" 2>/dev/null || true
	cp -r "${DEV_DIR}/assets/bin/"* "${PROD_DIR}/assets/bin/" 2>/dev/null || true
	cp -r "${DEV_DIR}/assets/config/systemd/"* "${PROD_DIR}/assets/config/systemd/" 2>/dev/null || true
	cp -r "${DEV_DIR}/assets/dropbear/"* "${PROD_DIR}/assets/dropbear/" 2>/dev/null || true
	cp -r "${DEV_DIR}/assets/neofetch/"* "${PROD_DIR}/assets/neofetch/" 2>/dev/null || true

	local config_files=(
		".profile"
		"banner.why"
		"jail.local"
		"sshd_config"
		"warp.conf"
	)
	for cfg in "${config_files[@]}"; do
		if [[ -f "${DEV_DIR}/assets/config/${cfg}" ]]; then
			cp -r "${DEV_DIR}/assets/config/${cfg}" "${PROD_DIR}/assets/config/"
		fi
	done

	if [[ -f "${DEV_DIR}/Readme.md" ]]; then
		cp -r "${DEV_DIR}/Readme.md" "${PROD_DIR}/"
	fi

	log_success "Migrasi asset berhasil"
}

build_installer() {
	log_step "[3/4] Melakukan build binary installer..."

	if [[ ! -f "${INSTALLER_SRC}" ]]; then
		log_err "File installer (${INSTALLER_SRC}) tidak ditemukan!"
	fi

	log_info "Kompilasi langsung menggunakan shc..."

	if shc -r -f "${INSTALLER_SRC}" -o "${INSTALLER_BIN}"; then
		chmod +x "${INSTALLER_BIN}"
		rm -f "${INSTALLER_SRC}.x.c"
		log_success "Kompilasi Installer sukses: ${INSTALLER_BIN}"
	else
		rm -f "${INSTALLER_SRC}.x.c"
		log_err "Gagal mengompilasi Installer"
	fi
}

build_menu() {
	log_step "[4/4] Melakukan build binary menu..."
	local MODULES=(
		"bash/shared/env.sh"
		"bash/shared/colors.sh"
		"bash/shared/constants.sh"
		"bash/menu/ssh.sh"
		"bash/menu/features.sh"
		"bash/menu/main.sh"
	)

	build_shc_binary "Menu" MODULES "${MENU_SRC}" "${MENU_BUNDLE}" "${MENU_BIN}"
}

clean_prod_dir
migrate_assets
build_installer
build_menu

echo -e "\n${GREEN}=== SELURUH PROSES BUILD SELESAI ===${NC}\n"
