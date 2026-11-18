#!/bin/bash

directory=$(pwd);
initial_scan_name="initial_scan.txt"
full_port_scan_name="full_port_scan.txt"
open_port_scan_name="full_tcp_scan.txt"
udp_scan_name="udp_scan.txt"

description="
\e[36m\e[1mUsage: bash triple_scan.sh [IP_ADDRESS]\e[0m
\e[31m\e[1mDon't \e[0m\e[31mrun it with SUDO\e[0m

The Triple NMAP Scan follows a \e[1mseries of three/four\e[0m phases:

  1. \e[1mSimple, initial TCP scan\e[0m with port enumeration + service version.
     \e[1m\e[3mGet your hands working while the scanner continues its job.\e[0m
     \e[3m\e[37mnmap -sV [IP_ADDRESS] > $initial_scan_name\e[0m
  2. \e[1mFull TCP port scan\e[0m, all 65535 of them.
     \e[3m\e[37mnmap -p- -Pn [IP-ADDRESS] > $full_port_scan_name\e[0m
  3. \e[1mOpen ports\e[0m again, with service version + script scan.
     \e[3m\e[37mnmap -sV -sC -O -p[PORT_LIST] -Pn [IP_ADDRESS] > $open_port_scan_name\e[0m
  4. (OPTIONAL) \e[1mUDP port scan\e[0m, which may take waaay longer.
     \e[3m\e[37mnmap -sV -sU [IP_ADDRESS] > $udp_scan_name\e[0m"

# Only accept one parameter: the IP address or the help parameter
if [[ $# != 1 ]]; then
   echo "[!] Usage: sudo bash triple_scan.sh [IP_ADDRESS]";
   exit 1
fi

# When they want help
if [[ $1 == "--help" || $1 == "-h" ]]; then
   echo -e "$description"
   exit 0
fi

# Exit if the provided IP has an invalid format (four digits, separated by three points)
if [[ ! $1 =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$  ]]; then
   echo -e "\n[\e[31m!\e[37m] ERROR: Invalid IP format (\e[1mwhat the hell is a $1???\e[0m)"
   exit 1;
fi

# Exit if one of the digits is invalid (less than 0, or more than 255)
for i in $(echo $1 | tr '.' '\n'); do
   if [[ $i -lt 0 || $i -gt 255 ]]; then
      echo -e "\n[\e[31m!\e[37m] ERROR: Invalid IPs format (\e[1mwhat the hell is a $1???\e[0m)"
      exit 1;
   fi
done

echo -e "
[UwU] Starting \e[1mAdvanced NMAP Scan\e[0m for IP address \e[1m$1\e[0m..."
sleep 1


: '
# Creates main directory if non-existent
if [[ ! -d $directory ]]; then
   echo -e "
[-] $directory not found, \e[1mcreating it\e[10..."
   mkdir $directory
   sleep 1
fi
'


# Creates general directory for this specific IP scan
currentScanDirectory="$directory/$1"

if [[ -d $currentScanDirectory ]]; then
   echo -e "
[!] Directory $currentScanDirectory \e[1malready exists\e[0m, trying adding a number...";
   sleep 1
   i=1;
   
   while [[ -d "${currentScanDirectory}_$i" ]]; do   	
      echo -e "[!] Directory ${currentScanDirectory}_\e[1m$i seems to exist, too\e[0m... Trying one more!";
      sleep 1
      ((i++));
   done
   
   currentScanDirectory="${currentScanDirectory}_$i"
fi

echo -e "
[-] Creating directory for $1 scan on the $(date '+%Y-%M-%e, at %H:%M:%S')"
echo -e "    At: \e[1m$currentScanDirectory\e[0m"
mkdir "$currentScanDirectory"
sleep 1


# Phase 1: simple scan
echo -e "
[1] \e[1mPHASE 1\e[0m: Starting the initial scan..."
$(sudo nmap -sV -sC $1 > "$currentScanDirectory/$initial_scan_name")
echo -e "[\e[92m+\e[0m] \e[92mInitial scan completed\e[0m. Saved to $currentScanDirectory/\e[1m$initial_scan_name\e[0m."
echo -e "[-] You might want to start exploring those ports while the next scans take place..."
open_ports=$(cat "$currentScanDirectory/$initial_scan_name" | grep '[0-9][0-9]*/tcp' | cut -d'/' -f1 | tr '\n' ' ')
echo -e "[-] Initially found ports are: \e[1m$open_ports\e[0m"
sleep 1


# Phase 2: full port range scan
echo -e "
[2] \e[1mPHASE 2\e[0m: Full port range scan starting, it \e[3mmight\e[0m take a while."
echo -e "[-]          Please, enumerate what you already have in the meanwhile..."
$(sudo nmap -p- -Pn $1 > "$currentScanDirectory/$full_port_scan_name")
echo -e "[\e[92m+\e[0m] \e[92mFull port scan completed\e[0m. Saved to $currentScanDirectory/\e[1m$full_port_scan_name\e[0m."

# Phase 2.1: filtering port numbers
open_ports=$(cat "$currentScanDirectory/$full_port_scan_name" | grep '[0-9][0-9]*/tcp' | cut -d'/' -f1 | tr '\n' ' ')
echo -e "[-] It seems open ports are: \e[1m$open_ports\e[0m"



# Phase 3: exhaustive scan on open ports
echo -e "
[3] \e[1mPHASE 3\e[0m: Open ports scan starting, let's see what those have..."
$(sudo nmap -sV -sC -O -p"$(echo $open_ports | tr ' ' ',')" -Pn $1 > "$currentScanDirectory/$open_port_scan_name")
echo -e "[\e[92m+\e[0m] \e[92mOpen port scan completed\e[0m. Saved to $currentScanDirectory/\e[1m$open_port_scan_name\e[0m."
sleep 1

# Do we want to do the UDP scan?
echo -e "
[-] \e[1mAll TCP Scans have been successfully executed\e[0m."
rm $currentScanDirectory/$initial_scan_name
rm $currentScanDirectory/$full_port_scan_name
answer=""

while [[ "${answer^^}" != "Y" && "${answer^^}" != "YES" && "${answer^^}" != "N" && "${answer^^}" != "NO" ]]; do
	echo -e "
\e[1m[?] Do you want to execute a basic UDP scan?\e[0m"
	read -t 10 -p "[>] (Yes [Y] or No [N]): " answer
	
	if [[ -z "$answer" ]]; then
		echo -e "

[\e[31m?\e[37m]\e[1m I got bored, so I'll assume that's a 'No'![\e[0m"
		sleep 1
		echo -e "[UwU] Bye bye! Remember: the directory is \e[1m$currentScanDirectory\e[0m !"
	exit 0;

	elif [[ "${answer^^}" != "Y" && "${answer^^}" != "YES" && "${answer^^}" != "N" && "${answer^^}" != "NO" ]]; then
		echo -e "
[\e[31m!\e[37m]\e[1m A simple Y/YES or N/NO, please...[\e[0m"
		sleep 1
	
	fi
done

if [[ "${answer^^}" == "N" ||  "${answer^^}" == "NO" ]]; then
	echo -e "[-] Understood, bye bye!"
	echo -e "[UwU] Remember: the directory is \e[1m$currentScanDirectory\e[0m !"
	exit 0;
fi

# Phase 4: UDPsimple scan
echo -e "
[4] \e[1mPHASE 4\e[0m: Starting UDP simple scan. This one \e[1mWILL\e[0m take some time..."
$(sudo nmap -sV -sU --top-ports 200 $1 > "$currentScanDirectory/$udp_scan_name")
echo -e "[\e[92m+\e[0m] \e[92mUDP scan completed\e[0m. Saved to $currentScanDirectory/\e[1m$udp_scan_name\e[0m."
sleep 1
echo -e "[-] We're finished, bye bye!"
echo -e "[UwU] Remember: the directory is \e[1m$currentScanDirectory\e[0m !"
sleep 1
