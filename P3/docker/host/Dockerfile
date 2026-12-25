FROM alpine:3.22

# ARP probes generate a source MAC before assigning a lab IPv4 address.
RUN apk add --no-cache iproute2 iputils-arping
COPY scripts/host.sh /opt/p3/host.sh
CMD ["/bin/sh"]
