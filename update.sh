#!/bin/bash
# Deploy driver for the standalone Osprey Siacoin (BLAKE2b) algo module.
#
# /opt/algorithm/algorithm_update clones the repo named by the web UI's gitlink
# field and then runs THIS file from the clone root with:
#     $1 = path to the clone
#     $2 = version string (the repo's latest git tag, >= 5 chars)
#
# There is no SSH to this device, so everything goes to a log under the web root:
#     curl http://<device>/siacoin/update.log

WEB=/var/www/html/siacoin
sudo mkdir -p "$WEB"
sudo chmod 777 "$WEB"
LOG=$WEB/update.log

exec >>"$LOG" 2>&1
set -x

echo "=== siacoin update $(date -u +%Y-%m-%dT%H:%M:%SZ) path=$1 version=$2 ==="

if [ -z "$1" ]; then
    echo "FATAL: no clone path"
    exit 0
fi

if [ ${#2} -lt 5 ]; then
    echo "FATAL: version '$2' shorter than 5 chars -- refusing, same as vendor update.sh"
    exit 0
fi

ls -lR "$1" | head -60

# Stop competing FPGA miners so nothing holds /dev/uio8 or reprograms the VU35P.
for svc in tari_os tari_aft astrix ironfish wala hoohash cryptix verus pyrin \
           nexell odo_os tari_anonymous ironfish_tari_os vecno_os \
           alephium_trm alephium_wf radiant blake2b noid; do
    sudo systemctl stop "$svc".service 2>/dev/null
done
sudo systemctl disable tari_os.service 2>/dev/null

MODULES=$(ls "$1"/modules 2>/dev/null | grep -v '^services$')
echo "modules in this clone: $MODULES"
for m in $MODULES; do
    sudo systemctl stop "$m".service 2>/dev/null
done

# Release JTAG cores held by xvc_server before installing.
sudo systemctl stop xvc_server_1 2>/dev/null
sudo systemctl stop xvc_server_2 2>/dev/null
sudo systemctl stop xvc_server_3 2>/dev/null

# Unlink busy binaries before copying so cp cannot silently fail with ETXTBSY.
for m in $MODULES; do
    sudo rm -f /opt/"$m"/"$m" 2>/dev/null
done
sudo cp -R "$1"/modules/* /opt/

for m in $MODULES; do
    if ! cmp -s "$1"/modules/"$m"/"$m" /opt/"$m"/"$m"; then
        echo "FATAL: /opt/$m/$m does not match the clone -- install failed"
        ls -l "$1"/modules/"$m"/"$m" /opt/"$m"/"$m"
    fi
done
sudo cp -r "$1"/modules/services/* /etc/systemd/system/
for m in $MODULES; do
    sudo chmod 777 /opt/"$m"/* 2>/dev/null
    sudo chmod +x /opt/"$m"/"$m" /opt/"$m"/loadall"$m" \
                  /opt/"$m"/run.sh /opt/"$m"/start"$m".sh 2>/dev/null
done

sudo cp -R "$1"/web/html/* /var/www/html/
sudo chown -R www-data:www-data /var/www/html/
sudo chmod 777 "$WEB"

sudo rm -rf /opt/services 2>/dev/null

for m in $MODULES; do
    sudo rm -f /opt/"$m"/bits/e335c_v3.bit /opt/"$m"/bits/e335c_v3.bit.md5sum 2>/dev/null
done

if [ ${#2} -ge 5 ]; then
    sudo mkdir -p /opt/algorithm
    echo "$2" | sudo tee /opt/algorithm/algorithm_version.txt
fi

sudo systemctl daemon-reload
sudo systemctl restart webserver.service
sleep 3

for m in $MODULES; do
    echo "=== installed: $m ==="
    ls -l /opt/"$m"/ /opt/"$m"/bits/
    md5sum /opt/"$m"/bits/e335_v3.bit
    cat /opt/"$m"/bits/e335_v3.bit.md5sum
    file /opt/"$m"/"$m" 2>/dev/null
    grep -c "$m" /var/www/html/libraries.json
    systemctl cat "$m".service 2>&1 | head -12
done

echo "=== siacoin update done $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
exit 0
