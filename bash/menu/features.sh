main_features() {
	while true; do
		clear
		echo -e ""
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${HEADER}                    FEATURES                     ${NC}"
		echo -e "${BL}${HL}${BR}"
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${BLUE2} 1.)${NC} ${ORANGE1}${BULLET}${NC} Cek Bandwidth"
		echo -e "${VL}${BLUE2} 2.)${NC} ${ORANGE1}${BULLET}${NC} Auto Reboot"
		echo -e "${VL}${BLUE2} 3.)${NC} ${ORANGE1}${BULLET}${NC} Reboot Vps"
		echo -e "${VL}${BLUE2} 4.)${NC} ${ORANGE1}${BULLET}${NC} Ubah Versi Dropbear"
		echo -e "${VL}${BLUE1}${HL}${NC}"
		echo -e "${VL}${BLUE2} 5.)${NC} ${ORANGE1}${BULLET}${NC} Ubah Domain"
		echo -e "${VL}${BLUE1}${HL}${NC}"
		echo -e "${VL}${BLUE2} 6.)${NC} ${ORANGE1}${BULLET}${NC} Back"
		echo -e "${VL}${BLUE2} x.)${NC} ${ORANGE1}${BULLET}${NC} exit"
		echo -e "${BL}${HL}${BR}"
		echo -e ""

		read -p " Pilih Menu [1-6 atau x] : " features_opt

		case "$features_opt" in
		1) check_bandwidth ;;
		2) auto_reboot ;;
		3)
			echo -e ""
			echo -e ""
			exit 0
			reboot
			;;
		4) change_dropbear_version ;;
		5) change_domain ;;
		6) break ;;
		x | X)
			echo -e ""
			echo -e ""
			exit 0
			;;
		*)
			echo -e ""
			echo -e "${RED} Input tidak valid!${NC}"
			echo -e ""
			sleep 1
			continue
			;;
		esac
	done
}

check_bandwidth() {
	while true; do
		clear
		echo -e ""
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${HEADER}                  CEK BANDWIDTH                  ${NC}"
		echo -e "${BL}${HL}${BR}"
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${BLUE2} 1.)${NC} ${ORANGE1}${BULLET}${NC} Cek Bandwidth Bulanan"
		echo -e "${VL}${BLUE2} 2.)${NC} ${ORANGE1}${BULLET}${NC} Cek Bandwidth Harian"
		echo -e "${VL}${BLUE2} 3.)${NC} ${ORANGE1}${BULLET}${NC} Cek Bandwidth 5 Menit"
		echo -e "${VL}${BLUE2} 4.)${NC} ${ORANGE1}${BULLET}${NC} Cek Bandwidth Realtime"
		echo -e "${VL}${BLUE1}${HL}${NC}"
		echo -e "${VL}${BLUE2} 5.)${NC} ${ORANGE1}${BULLET}${NC} Back"
		echo -e "${VL}${BLUE2} x.)${NC} ${ORANGE1}${BULLET}${NC} exit"
		echo -e "${BL}${HL}${BR}"
		echo -e ""

		read -p " Pilih Menu [1-5 atau x] : " check_bandwidth_opt

		case "$check_bandwidth_opt" in
		1)
			clear
			echo -e "${TL}${HL}${TR}"
			echo -e "${VL}${HEADER}                 BANDWIDTH BULANAN               ${NC}"
			echo -e "${BL}${HL}${BR}"
			vnstat -m
			echo ""
			echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
			read -r
			;;
		2)
			clear
			echo -e "${TL}${HL}${TR}"
			echo -e "${VL}${HEADER}                 BANDWIDTH HARIAN                ${NC}"
			echo -e "${BL}${HL}${BR}"
			vnstat -d
			echo ""
			echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
			read -r
			;;
		3)
			clear
			echo -e "${TL}${HL}${TR}"
			echo -e "${VL}${HEADER}                BANDWIDTH 5 MENIT                ${NC}"
			echo -e "${BL}${HL}${BR}"
			vnstat -5
			echo ""
			echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
			read -r
			;;
		4)
			clear
			echo -e "${TL}${HL}${TR}"
			echo -e "${VL}${HEADER}               BANDWIDTH REALTIME                ${NC}"
			echo -e "${BL}${HL}${BR}"
			echo -e "\n${YELLOW}  Mengalkulasi trafik jaringan saat ini...${NC}"
			echo ""
			vnstat -tr
			echo ""
			echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
			read -r
			;;
		5) break ;;
		x | X)
			echo -e ""
			echo -e ""
			exit 0
			;;
		*)
			echo -e ""
			echo -e "${RED} Input tidak valid!${NC}"
			echo -e ""
			sleep 1
			continue
			;;
		esac
	done
}

auto_reboot() {
	header() {
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${HEADER}                   AUTO REBOOT                   ${NC}"
		echo -e "${BL}${HL}${BR}"
	}

	while true; do
		clear
		echo -e ""
		header
		local current_cron=$(crontab -l 2>/dev/null | grep "/sbin/reboot")
		if [[ -n "$current_cron" ]]; then
			local c_min=$(echo "$current_cron" | awk '{print $1}')
			local c_hour=$(echo "$current_cron" | awk '{print $2}')
			local c_day=$(echo "$current_cron" | awk '{print $3}')
			local day_str="1 Hari Sekali"
			if [[ "$c_day" == "*/"* ]]; then
				day_str="${c_day#*/} Hari Sekali"
			fi
			printf -v c_hour "%02d" "$c_hour"
			printf -v c_min "%02d" "$c_min"
			echo -e "${VL} STATUS  : ${GREEN}Aktif${NC}"
			echo -e "${VL} JADWAL  : ${ORANGE1}${day_str}${NC}, Pukul ${ORANGE1}${c_hour}:${c_min}${NC}"
		else
			echo -e "${VL} STATUS  : ${RED}Nonaktif${NC}"
		fi
		echo -e "${BL}${HL}${BR}"
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${BLUE2} 1.)${NC} ${ORANGE1}${BULLET}${NC} Atur Jadwal"
		echo -e "${VL}${BLUE2} 2.)${NC} ${ORANGE1}${BULLET}${NC} Hapus Auto Reboot"
		echo -e "${VL}${BLUE2} 3.)${NC} ${ORANGE1}${BULLET}${NC} Ubah ke Pengaturan Bawaan"
		echo -e "${VL}${BLUE1}${HL}${NC}"
		echo -e "${VL}${BLUE2} 4.)${NC} ${ORANGE1}${BULLET}${NC} Back"
		echo -e "${VL}${BLUE2} x.)${NC} ${ORANGE1}${BULLET}${NC} exit"
		echo -e "${BL}${HL}${BR}"
		echo -e ""

		read -p "   Pilih Menu [1-4 atau x] : " auto_reboot_opt

		case "$auto_reboot_opt" in
		1)
			clear
			echo ""
			header
			echo ""
			read -p "  Berapa Hari Sekali? (1-31) : " set_day
			read -p "  Jam Berapa? (00-23)        : " set_hour
			read -p "  Menit Berapa? (00-59)      : " set_min

			if ! [[ "$set_day" =~ ^[0-9]+$ ]] || ! [[ "$set_hour" =~ ^[0-9]+$ ]] || ! [[ "$set_min" =~ ^[0-9]+$ ]]; then
				echo ""
				echo -e "${RED}  Semua input harus berupa angka${NC}"
				sleep 2
				continue
			fi

			if ((set_day < 1 || set_day > 31)) || ((set_hour < 0 || set_hour > 23)) || ((set_min < 0 || set_min > 59)); then
				echo ""
				echo -e "${RED}  Format waktu tidak valid${NC}"
				sleep 2
				continue
			fi

			local cron_day="*"
			if ((set_day > 1)); then
				cron_day="*/$set_day"
			fi

			(crontab -l 2>/dev/null | grep -v "/sbin/reboot") | crontab -
			(
				crontab -l 2>/dev/null
				echo "$set_min $set_hour $cron_day * * /sbin/reboot"
			) | crontab -

			echo -e ""
			echo -e "${GREEN}  Auto Reboot berhasil diatur ke ${set_day} hari sekali, pukul ${set_hour}:${set_min}${NC}"
			echo -e ""
			echo -e ""
			echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
			read -r
			;;
		2)
			clear
			echo ""
			header
			echo ""

			(crontab -l 2>/dev/null | grep -v "/sbin/reboot") | crontab -

			echo -e "${GREEN}  Auto Reboot berhasil dimatikan${NC}"
			echo ""
			echo ""
			echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
			read -r
			;;
		3)
			clear
			echo ""
			header
			echo ""

			(crontab -l 2>/dev/null | grep -v "/sbin/reboot") | crontab -
			(
				crontab -l 2>/dev/null
				echo "0 3 * * * /sbin/reboot"
			) | crontab -

			echo -e "${GREEN}  Auto Reboot dikembalikan ke bawaan: 1 hari sekali, pukul 03:00.${NC}"
			echo ""
			echo ""
			echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
			read -r
			;;
		4) break ;;
		x | X)
			echo -e ""
			echo -e ""
			exit 0
			;;
		*)
			echo -e ""
			echo -e "${RED} Input tidak valid!${NC}"
			echo -e ""
			sleep 1
			continue
			;;
		esac
	done
}

change_dropbear_version() {
	header() {
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${HEADER}               UBAH VERSI DROPBEAR               ${NC}"
		echo -e "${BL}${HL}${BR}"
	}

	while true; do
		clear
		echo -e ""
		header
		local current_version=$(dropbear -V 2>&1 | awk '{print $2}')
		[[ -z "$current_version" ]] && current_version="Tidak Terdeteksi"
		echo -e "${VL} Versi Saat Ini : ${ORANGE1}${current_version}${NC}"
		echo -e "${BL}${HL}${BR}"
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}  ${BLUE2}  1.)${NC} ${ORANGE1}${BULLET}${NC} Dropbear 2016"
		echo -e "${VL}  ${BLUE2}  2.)${NC} ${ORANGE1}${BULLET}${NC} Dropbear 2017"
		echo -e "${VL}  ${BLUE2}  3.)${NC} ${ORANGE1}${BULLET}${NC} Dropbear 2018"
		echo -e "${VL}  ${BLUE2}  4.)${NC} ${ORANGE1}${BULLET}${NC} Dropbear 2019"
		echo -e "${VL}  ${BLUE2}  5.)${NC} ${ORANGE1}${BULLET}${NC} Dropbear 2020"
		echo -e "${VL}  ${BLUE2}  6.)${NC} ${ORANGE1}${BULLET}${NC} Dropbear 2022"
		echo -e "${VL}  ${BLUE2}  7.)${NC} ${ORANGE1}${BULLET}${NC} Dropbear 2024"
		echo -e "${VL}  ${BLUE2}  8.)${NC} ${ORANGE1}${BULLET}${NC} Dropbear 2025"
		echo -e "${VL}  ${BLUE2}  9.)${NC} ${ORANGE1}${BULLET}${NC} Dropbear 2026"
		echo -e "${VL}${BLUE1}${HL}${NC}"
		echo -e "${VL}  ${BLUE2} 10.)${NC} ${ORANGE1}${BULLET}${NC} Back"
		echo -e "${VL}  ${BLUE2}  x.)${NC} ${ORANGE1}${BULLET}${NC} exit"
		echo -e "${BL}${HL}${BR}"
		echo -e ""

		read -p "   Pilih Menu [1-10 atau x] : " opt

		local target_year=""

		case "$opt" in
		1) target_year="2016" ;;
		2) target_year="2017" ;;
		3) target_year="2018" ;;
		4) target_year="2019" ;;
		5) target_year="2020" ;;
		6) target_year="2022" ;;
		7) target_year="2024" ;;
		8) target_year="2025" ;;
		9) target_year="2026" ;;
		10) break ;;
		x | X)
			echo -e ""
			echo -e ""
			exit 0
			;;
		*)
			echo -e ""
			echo -e "${RED} Input tidak valid!${NC}"
			echo -e ""
			sleep 1
			continue
			;;
		esac

		clear
		echo ""
		header
		echo ""

		if [[ -n "$target_year" ]]; then
			echo -e "${BLUE1}  Memproses penggantian Dropbear ke versi ${target_year}...${NC}"

			systemctl stop dropbear 2>/dev/null

			if curl -fsSL "${GH_RAW_REPO}/assets/bin/dropbear${target_year}" -o /usr/sbin/dropbear; then
				chmod +x /usr/sbin/dropbear
				systemctl restart dropbear

				if systemctl is-active --quiet dropbear; then
					echo ""
					echo -e "${GREEN}  Dropbear berhasil diubah ke versi ${target_year}${NC}"
				else
					echo ""
					echo -e "${RED}  Dropbear versi ${target_year} crash/tidak cocok dengan sistem OS Anda${NC}"
				fi
			else
				echo ""
				echo -e "${RED}  Gagal mengunduh binary dropbear versib${target_year}${NC}"
				systemctl start dropbear 2>/dev/null
			fi

			echo -e ""
			echo -e "${BLUE2} Tekan [Enter] untuk kembali...${NC}"
			read -r
		fi
	done
}

change_domain() {
	while true; do
		clear
		echo -e ""
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${HEADER}                   Ubah Domain                   ${NC}"
		echo -e "${BL}${HL}${BR}"
		local current_domain=$(cat /root/.mydomain 2>/dev/null || echo "Unknown")
		local current_ip=$(cat /root/.myip 2>/dev/null)
		echo -e "  DOMAIN SAAT INI : ${ORANGE1}${current_domain}${NC}"
		echo -e "  IP VPS          : ${ORANGE1}${current_ip}${NC}"
		echo ""

		read -p " Masukkan Domain Baru : " new_domain

		if [[ -z "$new_domain" ]]; then
			break
		fi

		echo -e ""
		echo -e "  Memverifikasi domain..."
		local resolved_ip=$(getent ahosts "$new_domain" | awk '{ print $1 }' | head -1)
		if [[ "$resolved_ip" != "$current_ip" ]]; then
			echo -e ""
			echo -e "  DOMAIN        : ${RED}${new_domain}${NC}"
			echo -e "  IP VPS        : ${ORANGE1}${current_ip}${NC}"
			echo -e "  IP Terdeteksi : ${ORANGE1}${resolved_ip:-Tidak ada/belum propagasi}${NC}"
			echo -e ""
			echo -e "${RED}  [!] Validasi Gagal: A Record domain tidak cocok dengan IP VPS.${NC}"
			echo -e "${YELLOW}  [!] Pastikan domain sudah dipointing ke IP VPS.${NC}"
			echo -e ""
			echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
			read -r
			break
		fi

		systemctl stop haproxy nginx 2>/dev/null

		if [[ ! -d "/root/.acme.sh" ]]; then
			local acme_email="admin@${new_domain}"
			curl -s https://get.acme.sh | sh -s email="$acme_email" >/dev/null 2>&1 || true
			if [[ -f "/root/.acme.sh/acme.sh" ]]; then
				/root/.acme.sh/acme.sh --set-default-ca --server letsencrypt >/dev/null 2>&1 || true
			fi
		fi

		echo -e ""
		echo -e "  Mengubah ke ${BLUE1}${new_domain}${NC}..."
		if /root/.acme.sh/acme.sh --issue -d "$new_domain" --standalone --keylength ec-256 --force >/dev/null 2>&1; then
			cat "/root/.acme.sh/${new_domain}_ecc/${new_domain}.cer" "/root/.acme.sh/${new_domain}_ecc/${new_domain}.key" >/etc/haproxy/certs/haproxy.pem
			chmod 600 /etc/haproxy/certs/haproxy.pem
			echo "$new_domain" >/root/.mydomain
			echo -e ""
			echo -e "  ${GREEN}Berhasil mengubah domain!${NC}"
			echo -e ""
			echo -e "  Dari : ${ORANGE1}${current_domain}${NC}"
			echo -e "  Ke   : ${ORANGE1}${new_domain}${NC}"
		fi

		systemctl start haproxy nginx 2>/dev/null
		echo -e ""
		echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
		read -r
		break
	done
}
