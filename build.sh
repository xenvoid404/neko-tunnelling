#!/bin/bash

set -euo pipefail

DEV_DIR="/opt/nekotun-dev"
PROD_DIR="/opt/nekotun-prod"

INSTALLER_SRC="${DEV_DIR}/bash/installer/install.sh"
INSTALLER_BUNDLE="${DEV_DIR}/bash/installer/bundle.sh"
INSTALLER_BIN="${PROD_DIR}/install"

clean_prod_dir() {
	echo -e "[1/4] Mengosongkan folder production (${PROD_DIR})..."
	mkdir -p "${PROD_DIR}"
	rm -rf "${PROD_DIR:?}/"*
	echo -e "  -> Folder berhasil dibersihkan"
}

migrate_assets() {
	echo -e "[2/4] Migrasi assets untuk production..."
	mkdir -p "${PROD_DIR}/assets"
	mkdir -p "${PROD_DIR}/assets/bin"
	mkdir -p "${PROD_DIR}/assets/config"

	cp -r "${DEV_DIR}/assets/bin/"* "${PROD_DIR}/assets/bin/"
	cp -r "${DEV_DIR}/assets/config/.profile" "${PROD_DIR}/assets/config/"
	cp -r "${DEV_DIR}/assets/config/banner.why" "${PROD_DIR}/assets/config/"
	cp -r "${DEV_DIR}/assets/config/dropbear" "${PROD_DIR}/assets/config/"
	cp -r "${DEV_DIR}/assets/config/sshd_config" "${PROD_DIR}/assets/config/"
	echo -e "  -> Migrasi asset berhasil"
}

build_installer() {
	echo -e "[3/4] Melakukan build binary installer..."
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
		"bash/installer/setup-dropbear.sh"
	)

	if [[ ! -f "${INSTALLER_SRC}" ]]; then
		echo -e "[!] File installer (${INSTALLER_SRC}) tidak ditemukan"
		exit 1
	fi

	>"${INSTALLER_BUNDLE}"
	echo "#!/bin/bash" >>"${INSTALLER_BUNDLE}"

	for mod in "${MODULES[@]}"; do
		local mod_path="${DEV_DIR}/${mod}"
		if [[ -f "${mod_path}" ]]; then
			echo -e "  -> Menyisipkan modul installer: $mod"
			echo "# --- MODUL: $mod ---" >>"$INSTALLER_BUNDLE"
			grep -v '^#!/bin/bash' "$mod_path" >>"$INSTALLER_BUNDLE" || true
			echo -e "\n" >>"$INSTALLER_BUNDLE"
		else
			echo -e "[!] Modul $mod_path tidak ditemukan!"
			rm -f "$INSTALLER_BUNDLE"
			exit 1
		fi
	done

	echo "# --- MAIN INSTALLER ---" >>"$INSTALLER_BUNDLE"
	grep -v -E '^#!/bin/bash|^source.*\.sh' "$INSTALLER_SRC" >>"$INSTALLER_BUNDLE" || true

	if shc -r -f "$INSTALLER_BUNDLE" -o "$INSTALLER_BIN"; then
		chmod +x "$INSTALLER_BIN"
		rm -f "$INSTALLER_BUNDLE" "${INSTALLER_BUNDLE}.x.c"
		echo -e "  -> Sukses: ${INSTALLER_BIN}"
	else
		echo -e "[!] Gagal mengompilasi installer"
		rm -f "$INSTALLER_BUNDLE" "${INSTALLER_BUNDLE}.x.c"
		exit 1
	fi
}

clean_prod_dir
migrate_assets
build_installer
