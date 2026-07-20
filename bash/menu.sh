#!/bin/bash

# ===============================================
# Konfigurasi Global
# ===============================================
NC='\x1b[0;39;49m'
RED='\x1b[0;38;5;196;49m'
GREEN='\x1b[0;38;5;46;49m'
BLUE1='\x1b[0;38;5;33;49m'
BLUE2='\x1b[0;38;5;27;49m'
YELLOW='\x1b[0;38;5;226;49m'
ORANGE1='\x1b[0;38;5;214;49m'
WHITE='\x1b[0;38;5;15;49m'
HEADER="\x1b[0;38;5;15;48;5;129m"

GH_RAW="https://raw.githubusercontent.com"
GH_USER="xenvoid404"
GH_REPO="autoscript-tunneling"
GH_BRANCH="master"
GH_RAW_REPO="${GH_RAW}/${GH_USER}/${GH_REPO}/${GH_BRANCH}"

TL="${BLUE1}┌"
TR="┐${NC}"
BL="${BLUE1}└"
BR="┘${NC}"
VL="${BLUE1}│${NC}"
HL="─────────────────────────────────────────────────"
BULLET="${ORANGE1}⋈${NC}"

# ===============================================
# Utilitas Sistem
# ===============================================
check_status() {
	if systemctl is-active --quiet "$1"; then
		echo -e "${GREEN}ON${NC}"
	else
		echo -e "${RED}ERR${NC}"
	fi
}

# ===============================================
# Menu Utama
# ===============================================
while true; do
	clear
	echo -e ""
	echo -e "${TL}${HL}${TR}"
	echo -e "${VL}${HEADER}                  NEKO TUNNELING                 ${NC}"
	echo -e "${BL}${HL}${BR}"
	echo -e "${TL}${HL}${TR}"
	if [[ -f /etc/os-release ]]; then
		source /etc/os-release
		OS_INFO="${PRETTY_NAME//\"/}"
	else
		OS_INFO="Unknown OS"
	fi
	echo -e "${VL}  OS       : ${OS_INFO}"
	RAM_INFO=$(free -m | awk '/Mem:/ {print $3" MB / "$2" MB"}')
	SWAP_INFO=$(free -m | awk '/Swap:/ {print $3" MB / "$2" MB"}')
	echo -e "${VL}  RAM      : ${RAM_INFO}"
	echo -e "${VL}  SWAP     : ${SWAP_INFO}"
	if [[ ! -s /root/.myip || ! -s /root/.mycity || ! -s /root/.myisp ]]; then
		fetch_data=$(curl -sS --max-time 5 http://ip-api.com/json/)

		if [[ -n "$fetch_data" ]]; then
			IP_INFO=$(echo "$fetch_data" | jq -r '.query')
			CITY_INFO=$(echo "$fetch_data" | jq -r '.city')
			ISP_INFO=$(echo "$fetch_data" | jq -r '.isp')

			echo "$IP_INFO" >/root/.myip
			echo "$CITY_INFO" >/root/.mycity
			echo "$ISP_INFO" >/root/.myisp
		else
			IP_INFO="Unknown"
			CITY_INFO="Unknown"
			ISP_INFO="Unknown"
		fi
	else
		IP_INFO=$(cat /root/.myip)
		CITY_INFO=$(cat /root/.mycity)
		ISP_INFO=$(cat /root/.myisp)
	fi
	echo -e "${VL}  CITY     : ${CITY_INFO}"
	echo -e "${VL}  ISP      : ${ISP_INFO}"
	echo -e "${VL}  IP       : ${BLUE1}${IP_INFO}${NC}"
	DOMAIN_INFO=$(cat /root/.mydomain 2>/dev/null || echo "Unknown")
	UPTIME_INFO=$(uptime -p | sed 's/up //')
	echo -e "${VL}  DOMAIN   : ${BLUE1}${DOMAIN_INFO}${NC}                        "
	echo -e "${VL}  UPTIME   : ${UPTIME_INFO}"
	echo -e "${VL}${BLUE1}${HL}${NC}"
	IFACE=$(ip route get 8.8.8.8 | awk 'NR==1 {print $5}')
	if [[ -z "$IFACE" ]]; then IFACE="eth0"; fi

	MONTH_RX="0 B"
	MONTH_TX="0 B"
	MONTH_TOT="0 B"
	DAY_RX="0 B"
	DAY_TX="0 B"
	DAY_TOT="0 B"

	MONTH_NAME=$(date +"%B")
	DAY_NAME=$(date +"%A")

	if command -v vnstat &>/dev/null; then
		MONTH_DATE=$(date +"%Y-%m")
		DAY_DATE=$(date +"%Y-%m-%d")

		M_LINE=$(vnstat -m -i "$IFACE" 2>/dev/null | grep "$MONTH_DATE" | head -n 1)
		if [[ -n "$M_LINE" ]]; then
			MONTH_RX=$(echo "$M_LINE" | awk '{print $2" "$3}')
			MONTH_TX=$(echo "$M_LINE" | awk '{print $5" "$6}')
			MONTH_TOT=$(echo "$M_LINE" | awk '{print $8" "$9}')
		fi

		D_LINE=$(vnstat -d -i "$IFACE" 2>/dev/null | grep "$DAY_DATE" | head -n 1)
		if [[ -n "$D_LINE" ]]; then
			DAY_RX=$(echo "$D_LINE" | awk '{print $2" "$3}')
			DAY_TX=$(echo "$D_LINE" | awk '{print $5" "$6}')
			DAY_TOT=$(echo "$D_LINE" | awk '{print $8" "$9}')
		fi
	fi

	RX1=$(cat /sys/class/net/$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)
	TX1=$(cat /sys/class/net/$IFACE/statistics/tx_bytes 2>/dev/null || echo 0)
	sleep 1
	RX2=$(cat /sys/class/net/$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)
	TX2=$(cat /sys/class/net/$IFACE/statistics/tx_bytes 2>/dev/null || echo 0)

	RX_SPD=$(((RX2 - RX1) * 8))
	TX_SPD=$(((TX2 - TX1) * 8))
	TOT_SPD=$((RX_SPD + TX_SPD))

	if ((TOT_SPD > 1048576)); then
		LIVE_TRAFFIC=$(awk "BEGIN {printf \"%.2f Mbit/s\", $TOT_SPD / 1048576}")
	else
		LIVE_TRAFFIC=$(awk "BEGIN {printf \"%.2f kbit/s\", $TOT_SPD / 1024}")
	fi
	echo -e "${VL}  MONTH    : ${MONTH_TOT}    [${MONTH_NAME}]"
	echo -e "${VL}  RX       : ${MONTH_RX}"
	echo -e "${VL}  TX       : ${MONTH_TX}"
	echo -e "${VL}${BLUE1}${HL}${NC}"
	echo -e "${VL}  DAY      : ${DAY_TOT}  [${DAY_NAME}]"
	echo -e "${VL}  RX       : ${DAY_RX}"
	echo -e "${VL}  TX       : ${DAY_TX}"
	echo -e "${VL}  TRAFFIC  : ${LIVE_TRAFFIC}"
	echo -e "${BL}${HL}${BR}"
	echo -e "${TL}${HL}${TR}"
	XRAY_STAT=$(check_status xray)
	SSH_STAT=$(check_status dropbear)
	MUX_STAT=$(check_status nekotun)
	echo -e "${VL}     XRAY : ${XRAY_STAT}   |   SSH : ${SSH_STAT}   |   MUX : ${MUX_STAT}"
	echo -e "${BL}${HL}${BR}"
	echo -e "${TL}${HL}${TR}"
	echo -e "${VL}${BLUE2}  1.)${NC} ${ORANGE1}${BULLET}${NC} SSH               ${BLUE2}5.)${NC} ${ORANGE1}${BULLET}${NC} FEATURES                 "
	echo -e "${VL}${BLUE2}  2.)${NC} ${ORANGE1}${BULLET}${NC} VMESS             ${BLUE2}6.)${NC} ${ORANGE1}${BULLET}${NC} SET REDUCE/TIME          "
	echo -e "${VL}${BLUE2}  3.)${NC} ${ORANGE1}${BULLET}${NC} VLESS             ${BLUE2}7.)${NC} ${ORANGE1}${BULLET}${NC} CHECK SERVICES           "
	echo -e "${VL}${BLUE2}  4.)${NC} ${ORANGE1}${BULLET}${NC} TROJAN            ${BLUE2}x.)${NC} ${ORANGE1}${BULLET}${NC} EXIT                     "
	echo -e "${BL}${HL}${BR}"
	echo ""

	read -p " Pilih Menu [1-7 atau x] : " main_opt
	case "$main_opt" in
	1) main_ssh ;;
	2) main_vmess ;;
	3) main_vless ;;
	4) main_trojan ;;
	5) main_features ;;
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
