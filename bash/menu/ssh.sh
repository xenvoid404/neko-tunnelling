main_ssh() {
	while true; do
		clear
		echo -e ""
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${HEADER}                       SSH                       ${NC}"
		echo -e "${BL}${HL}${BR}"
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${BLUE2}  1.)${NC} ${ORANGE1}${BULLET}${NC} Create"
		echo -e "${VL}${BLUE2}  2.)${NC} ${ORANGE1}${BULLET}${NC} Trial"
		echo -e "${VL}${BLUE2}  3.)${NC} ${ORANGE1}${BULLET}${NC} Delete"
		echo -e "${VL}${BLUE2}  4.)${NC} ${ORANGE1}${BULLET}${NC} Renew"
		echo -e "${VL}${BLUE2}  5.)${NC} ${ORANGE1}${BULLET}${NC} Edit Password"
		echo -e "${VL}${BLUE2}  6.)${NC} ${ORANGE1}${BULLET}${NC} List Users"
		echo -e "${VL}${BLUE1}${HL}${NC}"
		echo -e "${VL}${BLUE2}  7.)${NC} ${ORANGE1}${BULLET}${NC} Lock"
		echo -e "${VL}${BLUE2}  8.)${NC} ${ORANGE1}${BULLET}${NC} Unlock"
		echo -e "${VL}${BLUE1}${HL}${NC}"
		echo -e "${VL}${BLUE2}  9.)${NC} ${ORANGE1}${BULLET}${NC} Cek Config"
		echo -e "${VL}${BLUE2} 10.)${NC} ${ORANGE1}${BULLET}${NC} Recovery"
		echo -e "${VL}${BLUE2} 11.)${NC} ${ORANGE1}${BULLET}${NC} Edit Limit IP"
		echo -e "${VL}${BLUE2} 12.)${NC} ${ORANGE1}${BULLET}${NC} Edit Limit IP All"
		echo -e "${VL}${BLUE1}${HL}${NC}"
		echo -e "${VL}${BLUE2} 13.)${NC} ${ORANGE1}${BULLET}${NC} Back"
		echo -e "${VL}${BLUE2}  x.)${NC} ${ORANGE1}${BULLET}${NC} exit"
		echo -e "${BL}${HL}${BR}"
		echo -e ""

		read -p " Pilih Menu [1-13 atau x] : " ssh_opt

		case "$ssh_opt" in
		1) create_ssh ;;
		2) trial_ssh ;;
		13)
			break
			;;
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

create_ssh() {
	clear
	echo -e ""
	echo -e "${TL}${HL}${TR}"
	echo -e "${VL}${HEADER}                    CREATE SSH                   ${NC}"
	echo -e "${BL}${HL}${BR}"
	echo -e "${TL}${HL}${TR}"
	echo -e "${VL}${YELLOW} PANDUAN:${NC}"
	echo -e "${VL}${BLUE2} 1.)${NC} ${ORANGE1}${BULLET}${NC} Username berupa huruf dan angka"
	echo -e "${VL}${BLUE2} 2.)${NC} ${ORANGE1}${BULLET}${NC} Kosongkan password untuk auto-generate"
	echo -e "${VL}${BLUE2} 3.)${NC} ${ORANGE1}${BULLET}${NC} Limit IP ${ORANGE1}0${NC} untuk unlimited"
	echo -e "${VL}${BLUE2} 4.)${NC} ${ORANGE1}${BULLET}${NC} Masa aktif menggunakan angka (hari)"
	echo -e "${BL}${HL}${BR}"
	echo -e ""

	read -p " Username   : " set_username
	if [[ -z "$set_username" ]]; then
		return
	fi

	read -p " Password   : " set_password
	read -p " Limit IP   : " set_limit_ip
	read -p " Masa aktif : " set_duration

	set_limit_ip=${set_limit_ip:-0}
	set_duration=${set_duration:-1}

	echo -e ""
	echo -e "${BLUE1} Memproses pembuatan akun...${NC}"

	local payload
	payload=$(jq -n \
		--arg proto "ssh" \
		--arg user "$set_username" \
		--arg pass "$set_password" \
		--argjson limit "$set_limit_ip" \
		--argjson exp "$set_duration" \
		'{protocol: $proto, username: $user, password: $pass, limitIp: $limit, expired: $exp}')

	local response
	response=$(curl -sS -X POST http://127.0.0.1:3000/api/vps/create \
		-H "Content-Type: application/json" \
		-d "$payload")

	local status
	status=$(echo "$response" | jq -r '.success')

	if [[ "$status" == "true" ]]; then
		clear
		echo -e ""
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${HEADER}                     AKUN SSH                    ${NC}"
		echo -e "${BL}${HL}${BR}"
		local hostname=$(echo "$response" | jq -r '.data.hostname')
		echo -e "  Hostname     : ${hostname}"
		local username=$(echo "$response" | jq -r '.data.username')
		echo -e "  Username     : ${username}"
		local password=$(echo "$response" | jq -r '.data.password')
		echo -e "  Password     : ${password}"
		echo -e " ${BLUE1}${HL}${NC}"
		echo -e "  TLS          : 443, 8443"
		echo -e "  None TLS     : 80, 8080"
		echo -e " ${BLUE1}${HL}${NC}"
		local expired=$(echo "$response" | jq -r '.data.expiredAt' | cut -d'T' -f1) # Mengambil tanggal saja
		echo -e "                 ${ORANGE1}Expired ${expired}${NC}"
		echo -e " ${BLUE1}${HL}${NC}"
		echo -e ""
		echo -e ""
		echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
		read -r
	else
		local msg
		local errors
		msg=$(echo "$response" | jq -r 'if .message != null and .message != "no" then .message else empty end')
		errors=$(echo "$response" | jq -r '.errors | select(. != null) | to_entries[]? | "- \(.key): \(.value[0])"')

		echo -e ""
		echo -e "${RED} GAGAL MEMBUAT AKUN${NC}"

		if [[ -n "$msg" ]]; then
			echo -e "  Alasan: ${msg}"
		fi

		if [[ -n "$errors" ]]; then
			echo -e "  Detail Validasi:"
			echo "   $errors"
		fi

		echo -e ""
		echo -e ""
		echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
		read -r
	fi
}

trial_ssh() {
	clear
	echo -e ""
	echo -e "${TL}${HL}${TR}"
	echo -e "${VL}${HEADER}                    TRIAL SSH                   ${NC}"
	echo -e "${BL}${HL}${BR}"
	echo -e "${TL}${HL}${TR}"
	echo -e "${VL}${YELLOW} PANDUAN:${NC}"
	echo -e "${VL}${BLUE2} 1.)${NC} ${ORANGE1}${BULLET}${NC} Masa aktif menggunakan angka (menit)"
	echo -e "${BL}${HL}${BR}"
	echo -e ""

	read -p " Masa aktif : " set_duration
	if [[ -z "$set_duration" ]]; then
		return
	fi

	echo -e ""
	echo -e "${BLUE1} Memproses pembuatan akun...${NC}"

	local payload
	payload=$(jq -n \
		--arg proto "ssh" \
		--argjson exp "$set_duration" \
		'{protocol: $proto, expired: $exp}')

	local response
	response=$(curl -sS -X POST http://127.0.0.1:3000/api/vps/trial \
		-H "Content-Type: application/json" \
		-d "$payload")

	local status
	status=$(echo "$response" | jq -r '.success')

	if [[ "$status" == "true" ]]; then
		clear
		echo -e ""
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${HEADER}                     AKUN SSH                    ${NC}"
		echo -e "${BL}${HL}${BR}"
		local hostname=$(echo "$response" | jq -r '.data.hostname')
		echo -e "  Hostname     : ${hostname}"
		local username=$(echo "$response" | jq -r '.data.username')
		echo -e "  Username     : ${username}"
		local password=$(echo "$response" | jq -r '.data.password')
		echo -e "  Password     : ${password}"
		echo -e " ${BLUE1}${HL}${NC}"
		echo -e "  TLS          : 443, 8443"
		echo -e "  None TLS     : 80, 8080"
		echo -e " ${BLUE1}${HL}${NC}"
		local expired=$(echo "$response" | jq -r '.data.expiredAt' | cut -d'T' -f1) # Mengambil tanggal saja
		echo -e "                 ${ORANGE1}Expired ${expired}${NC}"
		echo -e " ${BLUE1}${HL}${NC}"
		echo -e ""
		echo -e ""
		echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
		read -r
	else
		local msg
		local errors
		msg=$(echo "$response" | jq -r 'if .message != null and .message != "no" then .message else empty end')
		errors=$(echo "$response" | jq -r '.errors | select(. != null) | to_entries[]? | "- \(.key): \(.value[0])"')

		echo -e ""
		echo -e "${RED} GAGAL MEMBUAT AKUN${NC}"

		if [[ -n "$msg" ]]; then
			echo -e "  Alasan: ${msg}"
		fi

		if [[ -n "$errors" ]]; then
			echo -e "  Detail Validasi:"
			echo "   $errors"
		fi

		echo -e ""
		echo -e ""
		echo -e "${WHITE} Tekan [Enter] untuk kembali...${NC}"
		read -r
	fi
}
