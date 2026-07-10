#!/bin/bash

set -euo pipefail

# ==========================================
# KONFIGURASI PATH
# ==========================================
DEV_DIR="/opt/nekotun-dev"
PROD_DIR="/opt/nekotun-prod"

INSTALLER_SRC="${DEV_DIR}/bash/installer/install.sh"
INSTALLER_BUNDLE="${DEV_DIR}/bash/installer/bundle.sh"
INSTALLER_BIN="${PROD_DIR}/install"

MENU_SRC="${DEV_DIR}/bash/menu/main.sh"
MENU_BUNDLE="${DEV_DIR}/bash/menu/bundle.sh"
MENU_BIN="${PROD_DIR}/assets/bin/menu"

# ==========================================
# UTILITAS LOGGING
# ==========================================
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

# ==========================================
# FUNGSI ABSTRAKSI BUNDLE & SHC COMPILER
# ==========================================
build_shc_binary() {
	local name="$1"
	local -n modules_ref="$2" # Bash 4.3+ Nameref untuk menerima array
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

# ==========================================
# WORKFLOW EXECUTION
# ==========================================
clean_prod_dir() {
	log_step "[1/5] Mengosongkan folder production (${PROD_DIR})..."
	mkdir -p "${PROD_DIR}"

	# Hapus isi tanpa menghapus folder root prod
	find "${PROD_DIR}" -mindepth 1 -delete
	log_success "Folder berhasil dibersihkan"
}

migrate_assets() {
	log_step "[2/5] Migrasi assets untuk production..."

	mkdir -p "${PROD_DIR}/assets/"{bin,config/systemd}

	pushd "${DEV_DIR}/assets/config/nginx" >/dev/null
	zip -qr "${PROD_DIR}/assets/config/nginx.zip" .
	popd >/dev/null

	pushd "${DEV_DIR}/assets/config/xray" >/dev/null
	zip -qr "${PROD_DIR}/assets/config/xray.zip" .
	popd >/dev/null

	cp -r "${DEV_DIR}/assets/bin/"* "${PROD_DIR}/assets/bin/"
	cp -r "${DEV_DIR}/assets/config/systemd/"* "${PROD_DIR}/assets/config/systemd/"

	local config_files=(
		".profile"
		"banner.why"
		"dropbear"
		"haproxy.cfg"
		"sshd_config"
		"warp.conf"
		"ws-proxy.py"
	)
	for cfg in "${config_files[@]}"; do
		cp -r "${DEV_DIR}/assets/config/${cfg}" "${PROD_DIR}/assets/config/"
	done

	cp -r "${DEV_DIR}/Readme.md" "${PROD_DIR}/"
	log_success "Migrasi asset berhasil"
}

build_installer() {
	log_step "[3/5] Melakukan build binary installer..."
	local MODULES=(
		"bash/shared/env.sh"
		"bash/shared/colors.sh"
		"bash/shared/logger.sh"
		"bash/installer/check-arch.sh"
		"bash/installer/check-root.sh"
		"bash/installer/check-virt.sh"
		"bash/installer/check-os.sh"
		"bash/installer/check-internet.sh"
		"bash/installer/setup-first.sh"
		"bash/installer/setup-swap.sh"
		"bash/installer/setup-dropbear.sh"
		"bash/installer/setup-wsproxy.sh"
		"bash/installer/setup-warp.sh"
		"bash/installer/setup-xray.sh"
		"bash/installer/setup-cert.sh"
		"bash/installer/setup-haproxy.sh"
		"bash/installer/setup-nginx.sh"
		"bash/installer/setup-final.sh"
	)

	build_shc_binary "Installer" MODULES "${INSTALLER_SRC}" "${INSTALLER_BUNDLE}" "${INSTALLER_BIN}"
}

build_menu() {
	log_step "[4/5] Melakukan build binary menu..."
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

build_backend() {
	log_step "[5/5] Melakukan build backend Node.js..."
	local DEV_BACKEND="${DEV_DIR}/backend"
	local PROD_BACKEND="${PROD_DIR}/backend"

	if [[ ! -d "${DEV_BACKEND}" ]]; then
		log_err "Folder backend (${DEV_BACKEND}) tidak ditemukan!"
	fi

	mkdir -p "${PROD_BACKEND}"
	pushd "${DEV_BACKEND}" >/dev/null

	log_info "Membersihkan folder data..."
	mkdir -p data
	find data -mindepth 1 -delete # Metode aman menghapus isi folder tanpa error jika kosong

	log_info "Menjalankan migrasi database..."
	pnpm db:generate
	pnpm db:push

	log_info "Menyalin folder data ke production..."
	cp -r data "${PROD_BACKEND}/"

	log_info "Menjalankan build production (tsup)..."
	pnpm build

	log_info "Menyalin folder dist ke production..."
	cp -r dist "${PROD_BACKEND}/"

	log_info "Menyalin file konfigurasi package manager..."
	cp package.json "${PROD_BACKEND}/"
	cp pnpm-lock.yaml "${PROD_BACKEND}/"

	# Penanganan workspace file (bisa di root project atau backend)
	if [[ -f "pnpm-workspace.yaml" ]]; then
		cp pnpm-workspace.yaml "${PROD_BACKEND}/"
	elif [[ -f "../pnpm-workspace.yaml" ]]; then
		cp ../pnpm-workspace.yaml "${PROD_BACKEND}/"
	fi

	popd >/dev/null
	log_success "Build backend berhasil"
}

# ==========================================
# MAIN EXECUTION
# ==========================================
clean_prod_dir
migrate_assets
build_installer
build_menu
build_backend

echo -e "\n${GREEN}=== SELURUH PROSES BUILD SELESAI ===${NC}\n"
