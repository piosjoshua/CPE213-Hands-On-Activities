
#!/bin/bash

set -e

N=${1:-}

if [[ ! "$N" =~ ^[1-9][0-9]*$ ]]; then
    echo "Usage: ./scale.sh N"
    exit 1
fi

START=$(date +%s)

echo "Launching $N instances..."

# Launch instances
for ((i=1; i<=N; i++)); do
    incus launch images:ubuntu/24.04 "node$i" \
        -c limits.cpu=1 \
        -c limits.memory=256MiB
done

echo
echo "Waiting for IPv4 addresses..."
echo

printf "%-15s %-20s\n" "INSTANCE" "IPv4 ADDRESS"
printf "%-15s %-20s\n" "--------" "------------"

# Wait for each instance to receive an IPv4 address
for ((i=1; i<=N; i++)); do

    IP=""

    for ((attempt=1; attempt<=60; attempt++)); do

        IP=$(incus query "/1.0/instances/node$i/state" |
            jq -r '.network.eth0.addresses[]? |
            select(.family == "inet" and .scope == "global") |
            .address' | head -n 1)

        if [ -n "$IP" ]; then
            break
        fi

        sleep 2

    done

    if [ -z "$IP" ]; then
        echo "Timeout: node$i has no IPv4 address."
        exit 1
    fi

    printf "%-15s %-20s\n" "node$i" "$IP"

done

END=$(date +%s)

echo
echo "Total instances launched: $N"
echo "Total deployment time: $((END-START)) seconds"
