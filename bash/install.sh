#!/bin/bash
set -euo pipefail

# ===============================================
# Konfigurasi Global
# ===============================================
NC='\x1b[0;39;49m'
RED='\x1b[0;38;5;196;49m'
GREEN='\x1b[0;38;5;46;49m'
BLUE1='\x1b[0;38;5;33;49m'
YELLOW='\x1b[0;38;5;226;49m'

GH_RAW="https://raw.githubusercontent.com"
GH_USER="xenvoid404"
GH_REPO="autoscript-tunneling"
GH_BRANCH="master"
GH_RAW_REPO="${GH_RAW}/${GH_USER}/${GH_REPO}/${GH_BRANCH}"

export DEBIAN_FRONTEND=noninteractive

# ===============================================
# Logging
# ===============================================
print_error() { echo -e "${RED}[ERR]${NC} $1"; }
print_success() { echo -e "${GREEN}[OK]${NC} $1"; }
print_info() { echo -e "${BLUE1}[INFO]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARN]${NC} $1"; }

die() {
	print_error "$*"
	rm -f "$0"
	exit 1
}

# ===============================================
# Utilitas Sistem
# ===============================================
ensure_pkg() {
	local missing=()
	local pkg
	for pkg in "$@"; do
		dpkg -s "$pkg" &>/dev/null || missing+=("$pkg")
	done
	if ((${#missing[@]} > 0)); then
		print_info "Memasang paket: ${missing[*]}"
		apt-get install -yq "${missing[@]}"
	fi
}

download() {
	local url="$1" dest="$2"
	local attempt=1
	local max_attempt=3
	while ((attempt <= max_attempt)); do
		if curl -fL --progress-bar --connect-timeout 15 "$url" -o "$dest"; then
			[[ -s "$dest" ]] && return 0
			print_warning "File hasil unduhan kosong: $url (percobaan $attempt/$max_attempt)"
		else
			print_warning "Gagal unduh $url (percobaan $attempt/$max_attempt)"
		fi
		((attempt++))
		sleep 2
	done
	die "Tidak bisa mengunduh $url setelah $max_attempt percobaan."
}

disable_service() {
	local svc="$1"
	if systemctl is-active --quiet "$svc" 2>/dev/null; then
		systemctl stop "$svc" 2>/dev/null || true
	fi
	systemctl disable "$svc" 2>/dev/null || true
}

kill_port() {
	for port in "$@"; do
		local pids
		pids=$(ss -tulwnp 2>/dev/null | grep -P ":${port}(?=\s|,|$)" | grep -oP 'pid=\K[0-9]+' | sort -u) || true
		if [[ -n "$pids" ]]; then
			print_warning "Kill proses lama di port ${port}: $(echo "$pids" | tr '\n' ' ')"
			kill -9 $pids 2>/dev/null || true
		fi
	done
}

reset_dir() {
	local dir="$1"
	if [[ -d "$dir" ]]; then
		print_warning "Folder ${dir} sudah ada — dibersihkan"
		rm -rf "$dir"
	fi
	mkdir -p "$dir"
}

verify_service() {
	local svc="$1"
	if systemctl is-active --quiet "$svc"; then
		print_success "Service ${svc} aktif."
		return 0
	fi
	print_error "Service ${svc} gagal jalan. Log terakhir:"
	journalctl -u "$svc" -n 15 --no-pager 2>/dev/null || true
	return 1
}

# ===============================================
# Tahap Pemeriksaan Awal
# ===============================================
check_arch() {
	print_info "Cek arsitektur CPU"
	local arch
	arch=$(uname -m)
	[[ "$arch" == "x86_64" ]] || die "Arsitektur ${arch} tidak didukung. Script ini hanya untuk amd64 (x86_64)."
}

check_root() {
	print_info "Cek hak akses root"
	[[ $EUID -eq 0 ]] || die "Jalankan sebagai root (sudo atau login root langsung)."
}

check_virt() {
	print_info "Cek jenis virtualisasi"
	if command -v systemd-detect-virt &>/dev/null; then
		local virt
		virt=$(systemd-detect-virt)
		[[ "$virt" != "openvz" ]] || die "Terdeteksi OpenVZ — tidak didukung."
	fi
}

check_os() {
	print_info "Cek sistem operasi"
	[[ -f /etc/os-release ]] || die "Tidak bisa mendeteksi OS (/etc/os-release tidak ada)."

	# shellcheck disable=SC1091
	source /etc/os-release
	local major="${VERSION_ID%%.*}"
	case "$ID" in
	ubuntu) ((major >= 22)) || die "Butuh Ubuntu 22.04+, ini ${VERSION_ID}." ;;
	debian) ((major >= 11)) || die "Butuh Debian 11+, ini ${VERSION_ID}." ;;
	*) die "OS tidak didukung: ${ID}" ;;
	esac
	print_success "${ID} ${VERSION_ID}, amd64 — kompatibel."
}

check_internet() {
	print_info "Cek koneksi internet"
	if ping -c1 -W2 1.1.1.1 &>/dev/null || ping -c1 -W2 8.8.8.8 &>/dev/null; then
		print_success "Internet tersedia"
		return 0
	fi

	print_warning "Mencoba memperbaiki DNS..."
	echo "nameserver 1.1.1.1" >>/etc/resolv.conf
	echo "nameserver 8.8.8.8" >>/etc/resolv.conf

	ping -c1 -W2 8.8.8.8 &>/dev/null || die "Tidak ada koneksi internet. Cek jaringan VPS."
	print_success "Internet tersedia"
}

# ===============================================
# Tahap Instalasi
# ===============================================
setup_first() {
	print_info "Konfigurasi dasar sistem"

	apt-get remove --purge -yq apache2 nginx 2>/dev/null || true
	apt-get autoremove -yq || true
	apt-get clean -q || true
	apt-get update -yq

	ensure_pkg curl wget

	download "${GH_RAW_REPO}/assets/config/.profile" /root/.profile
	cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
	download "${GH_RAW_REPO}/assets/config/sshd_config" /etc/ssh/sshd_config

	if ! sshd -t; then
		print_error "Konfigurasi sshd tidak valid!"
		print_warning "Melakukan rollback..."
		mv /etc/ssh/sshd_config.bak /etc/ssh/sshd_config
		die "Rollback sshd_config selesai, instalasi dibatalkan."
	fi

	rm -f /etc/ssh/sshd_config.bak
	systemctl restart sshd || true
	print_success "Setup dasar selesai."
}

setup_swap() {
	print_info "Konfigurasi swap RAM"

	local current_mb target_mb=2048
	current_mb=$(free -m | awk '/^Swap:/ {print $2}')
	current_mb=${current_mb:-0}

	if ((current_mb < target_mb)); then
		local deficit=$((target_mb - current_mb))
		local idx=1

		while ((deficit > 0)); do
			local size=$deficit
			((size > 1024)) && size=1024

			local file="/swapfile${idx}"
			while [[ -f "$file" ]]; do
				((idx++))
				file="/swapfile${idx}"
			done

			dd if=/dev/zero of="$file" bs=1M count="$size" status=progress
			chmod 600 "$file"
			mkswap "$file"
			swapon "$file"

			grep -q "$file" /etc/fstab || echo "$file none swap sw 0 0" >>/etc/fstab
			deficit=$((deficit - size))
			((idx++))
		done
	fi

	local level=60
	sysctl "vm.swappiness=${level}" 2>/dev/null || true

	if grep -q "^vm.swappiness" /etc/sysctl.conf; then
		sed -i "s/^vm.swappiness.*/vm.swappiness=${level}/" /etc/sysctl.conf
	else
		echo "vm.swappiness=${level}" >>/etc/sysctl.conf
	fi

	print_success "Swap RAM berhasil diatur."
}

setup_dropbear() {
	print_info "Instal dropbear"
	disable_service dropbear
	kill_port 90 143 69

	local need_ver="2019.78"
	local current_ver
	current_ver=$(dropbear -V 2>&1 || true)

	if [[ "$current_ver" == *"$need_ver"* ]]; then
		print_info "Dropbear versi $need_ver sudah terpasang, lewati kompilasi ulang."
	else
		ensure_pkg build-essential zlib1g-dev bzip2
		local build_dir="/tmp/dropbear-build"
		rm -rf "$build_dir"
		mkdir -p "$build_dir"
		pushd "$build_dir" >/dev/null || die "Gagal masuk ${build_dir}"

		download "${GH_RAW_REPO}/assets/dropbear/dropbear-${need_ver}.tar.bz2" "dropbear-${need_ver}.tar.bz2"
		tar -xf "dropbear-${need_ver}.tar.bz2"
		cd "dropbear-${need_ver}"
		./configure
		make
		make install

		popd >/dev/null
		rm -rf "$build_dir"
	fi

	reset_dir /etc/dropbear
	[[ -f /etc/dropbear/dropbear_rsa_host_key ]] || /usr/local/bin/dropbearkey -t rsa -f /etc/dropbear/dropbear_rsa_host_key
	[[ -f /etc/dropbear/dropbear_ecdsa_host_key ]] || /usr/local/bin/dropbearkey -t ecdsa -f /etc/dropbear/dropbear_ecdsa_host_key

	grep -q "/bin/false" /etc/shells || echo "/bin/false" >>/etc/shells
	grep -q "/usr/sbin/nologin" /etc/shells || echo "/usr/sbin/nologin" >>/etc/shells

	download "${GH_RAW_REPO}/assets/config/banner.why" /etc/banner.why
	download "${GH_RAW_REPO}/assets/config/systemd/dropbear.service" /etc/systemd/system/dropbear.service

	systemctl daemon-reload
	systemctl enable dropbear
	systemctl restart dropbear || true

	verify_service dropbear || die "Dropbear gagal dijalankan."
}

setup_warp() {
	print_info "Instal WARP (wireproxy)"
	disable_service wireproxy
	kill_port 40000
	ensure_pkg curl
	reset_dir /etc/wireproxy
	pushd /etc/wireproxy >/dev/null || die "Gagal masuk /etc/wireproxy"

	download "${GH_RAW_REPO}/assets/bin/wgcf" /usr/local/bin/wgcf
	download "${GH_RAW_REPO}/assets/bin/wireproxy" /usr/local/bin/wireproxy
	chmod +x /usr/local/bin/wgcf /usr/local/bin/wireproxy

	local warp_ready=true
	if [[ ! -f wgcf-account.toml ]]; then
		local attempt=1 max=5 ok=false
		while ((attempt <= max)); do
			if wgcf register --accept-tos --config wgcf-account.toml; then
				ok=true
				break
			fi
			print_warning "Gagal registrasi WARP (${attempt}/${max}). Retry 3 detik..."
			sleep 3
			((attempt++))
		done
		[[ "$ok" == true ]] || warp_ready=false
	fi

	if [[ "$warp_ready" == true ]]; then
		wgcf generate --config wgcf-account.toml --profile wgcf-profile.conf
		rm -f /usr/local/bin/wgcf
	fi

	download "${GH_RAW_REPO}/assets/config/warp.conf" /tmp/warp.conf

	local priv pub ep
	priv=$(grep 'PrivateKey' wgcf-profile.conf | cut -d= -f2- | tr -d ' ') || true
	pub=$(grep 'PublicKey' wgcf-profile.conf | cut -d= -f2- | tr -d ' ') || true
	ep=$(grep 'Endpoint' wgcf-profile.conf | cut -d= -f2- | tr -d ' ') || true

	if [[ -z "$priv" || -z "$pub" || -z "$ep" ]]; then
		priv="ISI_MANUAL_PRIVATE_KEY_DISINI"
		pub="ISI_MANUAL_PUBLIC_KEY_DISINI"
		ep="engage.cloudflareclient.com:2408"
		warp_ready=false
	fi

	sed -e "s|__PRIVATE_KEY__|${priv}|g" -e "s|__PUBLIC_KEY__|${pub}|g" -e "s|__ENDPOINT__|${ep}|g" /tmp/warp.conf >warp.conf
	rm -f /tmp/warp.conf
	popd >/dev/null

	download "${GH_RAW_REPO}/assets/config/systemd/wireproxy.service" /etc/systemd/system/wireproxy.service

	systemctl daemon-reload
	systemctl enable wireproxy

	if [[ "$warp_ready" == true ]]; then
		systemctl restart wireproxy || true
		if systemctl is-active --quiet wireproxy; then
			print_success "WARP (wireproxy) aktif."
		else
			print_error "Service wireproxy gagal jalan. Log terakhir:"
			journalctl -u wireproxy -n 15 --no-pager 2>/dev/null || true
		fi
	else
		print_warning "File WARP terpasang, tetapi kredensial kosong."
		print_warning "Isi manual di /etc/wireproxy/warp.conf lalu: systemctl restart wireproxy"
	fi
}

setup_xray() {
	print_info "Instal Xray"
	disable_service xray
	kill_port 62789 1054 1055 1056 1057 1058 1059 1060 1061 1062
	ensure_pkg jq unzip

	download "${GH_RAW_REPO}/assets/bin/xray" /usr/local/bin/xray
	chmod +x /usr/local/bin/xray

	reset_dir /etc/xray
	mkdir -p /etc/xray/conf.d
	mkdir -p /var/log/xray
	touch /var/log/xray/access.log /var/log/xray/error.log

	download "${GH_RAW_REPO}/assets/config/xray.zip" /tmp/xray.zip
	unzip -oq /tmp/xray.zip -d /etc/xray/conf.d/
	rm -f /tmp/xray.zip

	local test_uuid
	test_uuid=$(cat /proc/sys/kernel/random/uuid)

	local entry
	for entry in \
		"05-quantix.json|.inbounds[].settings.clients += [{\"id\": \$uuid, \"alterId\": 0, \"email\": \"tester_vmess\"}]|uuid|$test_uuid" \
		"06-spectrum.json|.inbounds[].settings.clients += [{\"id\": \$uuid, \"email\": \"tester_vless\"}]|uuid|$test_uuid" \
		"07-cipheron.json|.inbounds[].settings.clients += [{\"password\": \$uuid, \"email\": \"tester_trojan\"}]|uuid|$test_uuid"; do
		local file="/etc/xray/conf.d/${entry%%|*}"
		local rest="${entry#*|}"
		local jqexpr="${rest%%|*}"
		rest="${rest#*|}"
		local argname="${rest%%|*}"
		local argval="${rest#*|}"

		if [[ -f "$file" ]]; then
			jq --arg "$argname" "$argval" "$jqexpr" "$file" >"${file}.tmp" && mv "${file}.tmp" "$file"
		fi
	done

	download "${GH_RAW_REPO}/assets/config/systemd/xray.service" /etc/systemd/system/xray.service

	systemctl daemon-reload
	systemctl enable xray
	systemctl restart xray || true
	verify_service xray || die "Xray gagal dijalankan."
}

setup_badvpn() {
	print_info "Instal BadVPN UDPGW"
	disable_service badvpn
	kill_port 36712

	if [[ -x /usr/local/bin/badvpn ]]; then
		print_info "BadVPN UDPGW sudah terpasang, lewati kompilasi ulang."
	else
		ensure_pkg cmake gcc make unzip
		local build_dir="/tmp/badvpn-build"
		rm -rf "$build_dir"
		mkdir -p "$build_dir"
		pushd "$build_dir" >/dev/null || die "Gagal masuk ${build_dir}"

		download "${GH_RAW_REPO}/assets/badvpn/badvpn-1.999.130.zip" "badvpn-1.999.130.zip"
		unzip -q "badvpn-1.999.130.zip"
		cd "badvpn-1.999.130"

		mkdir -p build
		cd build

		cmake .. -DBUILD_NOTHING_BY_DEFAULT=1 -DBUILD_UDPGW=1
		make

		cp udpgw/badvpn-udpgw /usr/local/bin/badvpn
		chmod +x /usr/local/bin/badvpn

		popd >/dev/null
		rm -rf "$build_dir"
	fi

	download "${GH_RAW_REPO}/assets/config/systemd/badvpn.service" /etc/systemd/system/badvpn.service

	systemctl daemon-reload
	systemctl enable badvpn
	systemctl restart badvpn || true
	verify_service badvpn || print_error "Service badvpn gagal jalan."
}

setup_fail2ban() {
	print_info "Instal Fail2Ban"
	disable_service fail2ban
	ensure_pkg fail2ban
	download "${GH_RAW_REPO}/assets/config/jail.local" /etc/fail2ban/jail.local
	systemctl daemon-reload
	systemctl enable fail2ban
	systemctl restart fail2ban || true
	verify_service fail2ban || print_error "Service fail2ban gagal jalan."
}

setup_iptables() {
	print_info "Konfigurasi iptables"
	ensure_pkg iptables iptables-persistent netfilter-persistent

	grep -q "^net.ipv4.ip_forward=1" /etc/sysctl.conf || echo "net.ipv4.ip_forward=1" >>/etc/sysctl.conf
	grep -q "^net.ipv6.conf.all.forwarding=1" /etc/sysctl.conf || echo "net.ipv6.conf.all.forwarding=1" >>/etc/sysctl.conf
	sysctl -p 2>/dev/null || true

	local eth eth6
	eth=$(ip -o -4 route show to default | awk '{print $5}')
	eth6=$(ip -o -6 route show to default | awk '{print $5}' | head -n1)

	iptables -F || true
	iptables -X || true
	iptables -t nat -F || true
	iptables -t nat -X || true
	ip6tables -F || true
	ip6tables -X || true
	ip6tables -t nat -F || true
	ip6tables -t nat -X || true

	iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
	iptables -A INPUT -i lo -j ACCEPT
	ip6tables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
	ip6tables -A INPUT -i lo -j ACCEPT

	local ports=(
		22 80 443 8080 8443 69 90 143 1230 3000
		40000 62789 1054 1055 1056 1057 1058
		1059 1060 1061 1062
	)
	local port
	for port in "${ports[@]}"; do
		iptables -A INPUT -p tcp --dport "$port" -j ACCEPT
		iptables -A INPUT -p udp --dport "$port" -j ACCEPT
	done

	iptables -A INPUT -p udp --dport 36712 -j ACCEPT
	ip6tables -A INPUT -p udp --dport 36712 -j ACCEPT

	local torrent_strings=(
		"BitTorrent" "BitTorrent protocol" "peer_id=" ".torrent"
		"announce.php?passkey=" "torrent" "announce" "info_hash"
		"/default.ida?" ".exe?/c+dir" ".exe?/c_tftp" "peer_id"
		"bittorrent-announce" "find_node" "get_peers" "announce_peers"
	)
	local str
	for str in "${torrent_strings[@]}"; do
		iptables -A FORWARD -m string --string "$str" --algo bm -j DROP
	done

	local ranges=(
		"1:21" "23:52" "54" "56:68" "70:79" "81:142"
		"144:442" "444:807" "809:1193" "1195:2221" "2223:5299"
		"5301:5354" "5356:7099" "7101:7199" "7201:7299"
		"7301:7399" "7401:7499" "7501:7599" "7601:8487"
		"8489:9999" "10001:24999" "25001:65535"
	)
	local range
	if [[ -n "$eth" ]]; then
		for range in "${ranges[@]}"; do
			iptables -t nat -A PREROUTING -i "$eth" -p udp -m udp --dport "$range" -j DNAT --to-destination :36712
		done
		iptables -t nat -A POSTROUTING -o "$eth" -j MASQUERADE
	fi
	if [[ -n "$eth6" ]]; then
		for range in "${ranges[@]}"; do
			ip6tables -t nat -A PREROUTING -i "$eth6" -p udp -m udp --dport "$range" -j DNAT --to-destination :36712
		done
		ip6tables -t nat -A POSTROUTING -o "$eth6" -j MASQUERADE
	fi

	netfilter-persistent save >/dev/null 2>&1 || true
	netfilter-persistent reload >/dev/null 2>&1 || true

	print_success "Iptables berhasil dikonfigurasi."
}

setup_cert() {
	print_info "Unduh & pasang acme.sh"
	if [[ ! -d "/root/.acme.sh" ]]; then
		local acme_email="admin@changeme-nekotun.com"
		curl -s https://get.acme.sh | sh -s "email=${acme_email}" >/dev/null 2>&1 || true
		if [[ -f "/root/.acme.sh/acme.sh" ]]; then
			/root/.acme.sh/acme.sh --set-default-ca --server letsencrypt >/dev/null 2>&1 || true
			print_success "acme.sh terpasang (CA: Let's Encrypt)."
		else
			print_warning "Gagal memasang acme.sh otomatis."
		fi
	fi

	print_info "Buat sertifikat self-signed default"
	ensure_pkg openssl

	local cert_dir="/etc/nekotun/certs"
	reset_dir /etc/nekotun
	mkdir -p "$cert_dir"

	echo "changeme" >/root/.mydomain

	local priv="${cert_dir}/private.key"
	local pub="${cert_dir}/fullchain.cer"
	openssl req -x509 -nodes -days 3650 -newkey rsa:2048 -keyout "$priv" -out "$pub" -subj "/C=ID/ST=Local/L=Local/O=NekoTun/CN=changeme" >/dev/null 2>&1
	chmod 600 "$priv"
	chmod 644 "$pub"

	if [[ -s "$priv" && -s "$pub" ]]; then
		print_success "Sertifikat siap di ${cert_dir}"
	else
		die "Gagal membuat sertifikat SSL."
	fi
}

setup_final() {
	print_info "Konfigurasi final"
	disable_service nekotun
	ensure_pkg unzip make vnstat screen
	kill_port 3000 1230 80 443

	download "${GH_RAW_REPO}/assets/bin/nekotun" /usr/local/bin/nekotun
	chmod +x /usr/local/bin/nekotun
	download "${GH_RAW_REPO}/assets/config/systemd/nekotun.service" /etc/systemd/system/nekotun.service

	local build_dir="/tmp/neofetch-build"
	local ver="7.1.0"
	rm -rf "$build_dir"
	mkdir -p "$build_dir"
	pushd "$build_dir" >/dev/null || die "Gagal masuk ${build_dir}"

	download "${GH_RAW_REPO}/assets/neofetch/neofetch-${ver}.zip" "neofetch-${ver}.zip"
	unzip -q "neofetch-${ver}.zip"
	cd "neofetch-${ver}"
	make install

	popd >/dev/null
	rm -rf "$build_dir"

	download "${GH_RAW_REPO}/assets/bin/menu" /usr/local/bin/menu
	chmod +x /usr/local/bin/nekotun /usr/local/bin/menu

	systemctl daemon-reload
	systemctl enable nekotun
	systemctl restart nekotun || true
	verify_service nekotun || die "Konfigurasi final gagal."
}

main() {
	check_arch
	check_root
	check_virt
	check_os
	check_internet

	setup_first
	setup_swap
	setup_dropbear
	setup_warp
	setup_xray
	setup_badvpn
	setup_fail2ban
	setup_iptables
	setup_cert
	setup_final
}

main "$@"
