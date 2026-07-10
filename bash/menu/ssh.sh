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
	while true; do
		clear
		echo -e ""
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${HEADER}                    CREATE SSH                   ${NC}"
		echo -e "${BL}${HL}${BR}"
		echo -e "${TL}${HL}${TR}"
		echo -e "${VL}${YELLOW} PANDUAN:${NC}"
		echo -e "${VL}${BLUE2} 1.)${NC} ${ORANGE1}${BULLET}${NC} Username berupa huruf kecil"
		echo -e "${VL}${BLUE2} 2.)${NC} ${ORANGE1}${BULLET}${NC} Username berupa huruf kecil"
		echo -e "${VL}${BLUE2} 3.)${NC} ${ORANGE1}${BULLET}${NC} Limit IP ${ORANGE1}0${NC} untuk unlimited"
		echo -e "${VL}${BLUE2} 4.)${NC} ${ORANGE1}${BULLET}${NC} Masa aktif angka dalam hari"
		echo -e "${BL}${HL}${BR}"
		echo -e ""

		read -p " Username: " set_username
		read -p " Password: " set_password
		read -p " Masa aktif: " set_duration
	done
}
